import Foundation
import Combine

struct HomebrewPackage: Identifiable, Hashable, Sendable {
    enum Kind: String, Hashable, Sendable { case formula, cask }

    let name: String
    let kind: Kind
    let installedVersion: String
    let availableVersion: String

    var id: String { "\(kind.rawValue):\(name)" }
}

enum HomebrewTrustScope: String, CaseIterable, Identifiable, Hashable {
    case formula = "Formula"
    case cask = "Cask"
    case command = "Command"
    case tap = "Whole tap"

    var id: String { rawValue }
    var requiredParts: Int { self == .tap ? 2 : 3 }

    func arguments(for target: String) -> [String] {
        switch self {
        case .formula: ["trust", "--formula", target]
        case .cask: ["trust", "--cask", target]
        case .command: ["trust", "--command", target]
        case .tap: ["trust", target]
        }
    }

    func accepts(_ rawTarget: String) -> Bool {
        let target = rawTarget.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = target.split(separator: "/")
        guard parts.count == requiredParts else { return false }
        return parts.allSatisfy { part in
            !part.isEmpty && part.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._+@-".contains($0)) }
        }
    }
}

@MainActor
final class HomebrewUpdaterModel: ObservableObject {
    @Published private(set) var packages: [HomebrewPackage] = []
    @Published private(set) var selectedIDs = Set<String>()
    @Published private(set) var isBusy = false
    @Published private(set) var status = "Check for updates when you’re ready."
    @Published private(set) var output = ""
    @Published private(set) var brewPath: String?
    @Published private(set) var repairableTap: String?
    @Published private(set) var trustWarning = false

    init() {
        brewPath = Self.findBrew()?.path
    }

    var selectedPackages: [HomebrewPackage] {
        packages.filter { selectedIDs.contains($0.id) }
    }

    func toggle(_ package: HomebrewPackage) {
        if selectedIDs.contains(package.id) { selectedIDs.remove(package.id) }
        else { selectedIDs.insert(package.id) }
    }

    func selectAll() {
        selectedIDs = Set(packages.map(\.id))
    }

    func clearSelection() {
        selectedIDs.removeAll()
    }

    func checkForUpdates() {
        guard !isBusy else { return }
        guard let brew = Self.findBrew() else {
            brewPath = nil
            status = "Homebrew was not found. Install it from brew.sh, then check again."
            return
        }

        brewPath = brew.path
        isBusy = true
        status = "Refreshing Homebrew metadata and checking for outdated packages…"
        output = ""
        repairableTap = nil
        trustWarning = false

        Task {
            let result = await Task.detached(priority: .utility) {
                Self.fetchOutdatedPackages(using: brew)
            }.value

            packages = result.packages
            selectedIDs.removeAll()
            output = result.output
            repairableTap = result.repairableTap
            trustWarning = result.trustWarning
            if let error = result.error {
                status = error
            } else if result.packages.isEmpty {
                status = result.trustWarning
                    ? "Homebrew skipped an untrusted tap. Review Tap Trust before assuming the list is complete."
                    : "Everything is up to date."
            } else {
                let skipped = result.trustWarning ? " Homebrew also skipped an untrusted tap; review Tap Trust." : ""
                status = "Found \(result.packages.count) available update\(result.packages.count == 1 ? "" : "s"). Select what you want to upgrade.\(skipped)"
            }
            isBusy = false
        }
    }

    func upgradeSelected() {
        guard !isBusy, !selectedPackages.isEmpty, let brew = Self.findBrew() else { return }
        let packagesToUpgrade = selectedPackages
        isBusy = true
        status = "Upgrading \(packagesToUpgrade.count) selected package\(packagesToUpgrade.count == 1 ? "" : "s")…"
        output = ""

        Task {
            let result = await Task.detached(priority: .utility) {
                Self.upgrade(packagesToUpgrade, using: brew)
            }.value

            output = result.output
            if result.succeeded {
                packages.removeAll { packagesToUpgrade.contains($0) }
                selectedIDs.removeAll()
                status = "Selected Homebrew updates finished. Check again to refresh the list."
            } else {
                status = "Homebrew stopped with an error. Review the command output below."
            }
            isBusy = false
        }
    }

    func reviewTrustStatus() {
        runOneOff(arguments: ["untrust"], statusText: "Reviewing untrusted Homebrew taps and items…") { result in
            self.status = result.status == 0 ? "Homebrew trust status loaded below." : "Could not read Homebrew trust status. Review the command output."
            self.output = result.output
        }
    }

    func trust(_ rawTarget: String, scope: HomebrewTrustScope) {
        let target = rawTarget.trimmingCharacters(in: .whitespacesAndNewlines)
        guard scope.accepts(target) else { return }
        runOneOff(arguments: scope.arguments(for: target), statusText: "Applying the requested Homebrew trust decision…") { result in
            self.output = result.output
            self.status = result.status == 0
                ? "Homebrew trust updated for \(target). Review the output below."
                : "Homebrew could not apply this trust decision. Review the command output below."
        }
    }

    func removeUnavailableTap() {
        guard let tap = repairableTap else { return }
        runOneOff(arguments: ["untap", tap], statusText: "Removing the unavailable local tap…") { result in
            self.output = result.output
            if result.status == 0 {
                self.repairableTap = nil
                self.status = "Removed local tap \(tap). Check again to retry the Homebrew update."
            } else {
                self.status = "Homebrew could not remove \(tap). Review the command output below."
            }
        }
    }

    private func runOneOff(arguments: [String], statusText: String, completion: @escaping ((status: Int32, output: String)) -> Void) {
        guard !isBusy, let brew = Self.findBrew() else { return }
        isBusy = true
        status = statusText
        output = ""
        Task {
            let result = await Task.detached(priority: .utility) {
                Self.run(brew, arguments: arguments, environment: [
                    "HOMEBREW_NO_AUTO_UPDATE": "1",
                    "HOMEBREW_NO_ANALYTICS": "1"
                ])
            }.value
            completion(result)
            isBusy = false
        }
    }

    private static func findBrew() -> URL? {
        let fixedPaths = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"]
        let environmentPaths = (ProcessInfo.processInfo.environment["PATH"] ?? "")
            .split(separator: ":")
            .map { "\($0)/brew" }
        for path in fixedPaths + environmentPaths {
            if FileManager.default.isExecutableFile(atPath: path) { return URL(fileURLWithPath: path) }
        }
        return nil
    }

    nonisolated private static func fetchOutdatedPackages(using brew: URL) -> (packages: [HomebrewPackage], output: String, error: String?, repairableTap: String?, trustWarning: Bool) {
        let update = run(brew, arguments: ["update"], environment: ["HOMEBREW_NO_ANALYTICS": "1"])
        let missingTap = unavailableTap(in: update.output)
        let untrusted = containsTrustWarning(update.output)
        guard update.status == 0 else {
            let status = missingTap.map { "Homebrew could not find tap \($0). Remove it only if you no longer use it." }
                ?? (untrusted ? "Homebrew blocked an untrusted tap. Review it and trust only the package or tap you need." : "Homebrew metadata refresh failed. Check your network connection or Homebrew installation.")
            return ([], clipped(update.output), status, missingTap, untrusted)
        }

        let outdated = run(brew, arguments: ["outdated", "--json=v2"], environment: [
            "HOMEBREW_NO_AUTO_UPDATE": "1",
            "HOMEBREW_NO_ANALYTICS": "1"
        ])
        guard outdated.status == 0 else {
            let combinedOutput = update.output + "\n" + outdated.output
            let unavailable = unavailableTap(in: combinedOutput)
            let foundTrustWarning = containsTrustWarning(combinedOutput)
            let status = unavailable.map { "Homebrew could not find tap \($0). Remove it only if you no longer use it." }
                ?? (foundTrustWarning ? "Homebrew blocked an untrusted tap. Review it and trust only the package or tap you need." : "Homebrew could not check for updates. Review the command output below.")
            return ([], clipped(combinedOutput), status, unavailable, foundTrustWarning)
        }

        let jsonText: String
        let diagnostics: String
        if let start = outdated.output.firstIndex(of: "{"), let end = outdated.output.lastIndex(of: "}"), start <= end {
            jsonText = String(outdated.output[start...end])
            diagnostics = String(outdated.output[..<start]) + String(outdated.output[outdated.output.index(after: end)...])
        } else {
            jsonText = outdated.output
            diagnostics = ""
        }
        guard let data = jsonText.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return ([], clipped(outdated.output), "Homebrew returned an unreadable update list.", nil, untrusted || containsTrustWarning(outdated.output))
        }

        var packages: [HomebrewPackage] = []
        packages.append(contentsOf: parse(json["formulae"] as? [[String: Any]] ?? [], kind: .formula))
        packages.append(contentsOf: parse(json["casks"] as? [[String: Any]] ?? [], kind: .cask))
        let output = [update.output, diagnostics]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: "\n")
        return (packages.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }, clipped(output), nil, nil, untrusted || containsTrustWarning(outdated.output))
    }

    nonisolated private static func parse(_ values: [[String: Any]], kind: HomebrewPackage.Kind) -> [HomebrewPackage] {
        values.compactMap { item in
            guard let name = item["name"] as? String, item["pinned"] as? Bool != true else { return nil }
            let versions = item["installed_versions"] as? [String]
                ?? item["installed"] as? [String]
                ?? []
            let installed = versions.isEmpty ? "Installed" : versions.joined(separator: ", ")
            let available = item["current_version"] as? String
                ?? item["latest"] as? String
                ?? "Update available"
            return HomebrewPackage(name: name, kind: kind, installedVersion: installed, availableVersion: available)
        }
    }

    nonisolated private static func upgrade(_ packages: [HomebrewPackage], using brew: URL) -> (succeeded: Bool, output: String) {
        let environment = [
            "HOMEBREW_NO_AUTO_UPDATE": "1",
            "HOMEBREW_NO_ANALYTICS": "1",
            "HOMEBREW_NO_INSTALL_CLEANUP": "1"
        ]
        var output: [String] = []

        for kind in [HomebrewPackage.Kind.formula, .cask] {
            let names = packages.filter { $0.kind == kind }.map(\.name)
            guard !names.isEmpty else { continue }
            var arguments = ["upgrade", kind == .formula ? "--formula" : "--cask"]
            if kind == .cask { arguments.append("--no-quit") }
            arguments.append(contentsOf: names)
            let result = run(brew, arguments: arguments, environment: environment)
            output.append("$ brew \(arguments.joined(separator: " "))\n\(result.output)")
            guard result.status == 0 else { return (false, clipped(output.joined(separator: "\n\n"))) }
        }
        return (true, clipped(output.joined(separator: "\n\n")))
    }

    nonisolated private static func run(_ executable: URL, arguments: [String], environment: [String: String]) -> (status: Int32, output: String) {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        process.standardOutput = pipe
        process.standardError = pipe
        process.standardInput = FileHandle.nullDevice
        var childEnvironment = ProcessInfo.processInfo.environment
        environment.forEach { childEnvironment[$0.key] = $0.value }
        childEnvironment["HOMEBREW_NO_COLOR"] = "1"
        process.environment = childEnvironment

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return (process.terminationStatus, String(decoding: data, as: UTF8.self))
        } catch {
            return (-1, error.localizedDescription)
        }
    }

    nonisolated private static func clipped(_ value: String) -> String {
        let maximumCharacters = 12_000
        guard value.count > maximumCharacters else { return value }
        return String(value.suffix(maximumCharacters))
    }

    nonisolated private static func unavailableTap(in output: String) -> String? {
        for line in output.components(separatedBy: .newlines) where line.contains("does not exist!") {
            guard let start = line.range(of: "Error: "),
                  let end = line[start.upperBound...].range(of: " does not exist!") else { continue }
            let candidate = String(line[start.upperBound..<end.lowerBound])
            let components = candidate.split(separator: "/")
            guard components.count == 2,
                  components.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) } }) else { continue }
            return candidate
        }
        return nil
    }

    nonisolated private static func containsTrustWarning(_ output: String) -> Bool {
        let text = output.lowercased()
        return text.contains("not trusted") || text.contains("untrusted tap") || text.contains("untrusted formula") || text.contains("untrusted cask")
    }
}
