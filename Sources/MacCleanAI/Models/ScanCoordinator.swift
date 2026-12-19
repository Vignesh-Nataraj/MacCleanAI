import Foundation
import SwiftUI

struct ScanFinding: Identifiable, Hashable, Sendable {
    var id: String { path }
    let title: String
    let category: String
    let path: String
    let bytes: Int64

    var reviewLabel: String {
        switch category {
        case "Xcode Derived Data": "Rebuildable"
        case "App Logs", "Crash Reports": "Keep for review"
        case "Trash": "Already in Trash"
        default: "Review first"
        }
    }

    var reviewNote: String {
        switch category {
        case "Xcode Derived Data": "Xcode can recreate build files; the next build may take longer."
        case "App Logs": "Logs can help troubleshoot app problems. Remove only if you do not need them."
        case "Crash Reports": "Diagnostic reports may help an app developer investigate a crash."
        case "Trash": "These items are already in Trash. Empty it in Finder when you are sure."
        default: "Cache data is often recreated, but clearing it can reset temporary app state."
        }
    }
}

@MainActor
final class ScanCoordinator: ObservableObject {
    enum State: Equatable { case idle, scanning, results }
    @Published var state: State = .idle
    @Published var progress = 0.0
    @Published var findings: [ScanFinding] = []
    @Published var selectedPaths: Set<String> = []
    @Published var currentPath = "~/Library/Caches"
    @Published var cleanedBytes: Int64 = 0
    private var scanTask: Task<[ScanFinding], Never>?

    var totalBytes: Int64 { findings.reduce(0) { $0 + $1.bytes } }
    var reviewableFindings: [ScanFinding] { findings.filter { $0.category != "Trash" } }
    var reviewableBytes: Int64 { reviewableFindings.reduce(0) { $0 + $1.bytes } }
    var selectedBytes: Int64 { findings.filter { selectedPaths.contains($0.path) }.reduce(0) { $0 + $1.bytes } }

    func toggle(_ finding: ScanFinding) {
        guard finding.category != "Trash" else { return }
        if selectedPaths.contains(finding.path) { selectedPaths.remove(finding.path) }
        else { selectedPaths.insert(finding.path) }
    }

    var selectableFindings: [ScanFinding] { findings.filter { $0.category != "Trash" } }

    var allSelectableFindingsSelected: Bool {
        !selectableFindings.isEmpty && selectableFindings.allSatisfy { selectedPaths.contains($0.path) }
    }

    func toggleAllSelectableFindings() {
        if allSelectableFindingsSelected {
            selectedPaths.removeAll()
        } else {
            selectedPaths = Set(selectableFindings.map(\.path))
        }
    }

    func startScan() {
        guard state != .scanning else { scanTask?.cancel(); state = findings.isEmpty ? .idle : .results; return }
        state = .scanning
        progress = 0
        findings = []
        selectedPaths = []
        let worker = Task.detached(priority: .utility) {
            Self.collectFindings { withUnsafeCurrentTask { $0?.isCancelled ?? false } }
        }
        scanTask = worker
        Task {
            let found = await worker.value
            guard state == .scanning else { return }
            findings = found.sorted { $0.bytes > $1.bytes }
            // Keep destructive actions opt-in. Users choose items after reviewing their paths and notes.
            selectedPaths = []
            progress = 1
            state = .results
        }
        Task {
            let locations = ["~/Library/Caches", "~/Library/Logs", "~/Library/Developer/Xcode/DerivedData", "~/Library/Application Support/CrashReporter", "~/.Trash"]
            for step in 1...12 {
                try? await Task.sleep(for: .milliseconds(350))
                guard state == .scanning else { return }
                progress = min(0.92, Double(step) / 14)
                currentPath = locations[(step / 3) % locations.count]
            }
        }
    }

    func cleanSelected() {
        let selected = findings.filter { selectedPaths.contains($0.path) }
        guard !selected.isEmpty else { return }
        Task {
            let result = await Task.detached(priority: .utility) { Self.moveToTrash(selected) }.value
            cleanedBytes += result.bytes
            findings.removeAll { result.paths.contains($0.path) }
            selectedPaths.subtract(result.paths)
            state = .results
        }
    }

    nonisolated private static func moveToTrash(_ findings: [ScanFinding]) -> (bytes: Int64, paths: Set<String>) {
        var bytes: Int64 = 0
        var moved = Set<String>()
        for finding in findings {
            let url = URL(fileURLWithPath: finding.path)
            do {
                try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                bytes += finding.bytes
                moved.insert(finding.path)
            } catch { continue }
        }
        return (bytes, moved)
    }

    nonisolated private static func collectFindings(isCancelled: () -> Bool) -> [ScanFinding] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let roots: [(String, URL)] = [
            ("User Caches", home.appending(path: "Library/Caches")),
            ("App Logs", home.appending(path: "Library/Logs")),
            ("Xcode Derived Data", home.appending(path: "Library/Developer/Xcode/DerivedData")),
            ("Crash Reports", home.appending(path: "Library/Application Support/CrashReporter")),
            ("Trash", home.appending(path: ".Trash"))
        ]
        var found: [ScanFinding] = []
        for (category, root) in roots {
            guard !isCancelled() else { return found }
            guard let children = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey], options: [.skipsHiddenFiles]) else { continue }
            for child in children {
                if isCancelled() { return found }
                let bytes = directorySize(child, isCancelled: isCancelled)
                guard bytes > 0 else { continue }
                found.append(ScanFinding(title: child.lastPathComponent, category: category, path: child.path, bytes: bytes))
            }
        }
        return found
    }

    nonisolated private static func directorySize(_ url: URL, isCancelled: () -> Bool = { false }) -> Int64 {
        guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey]) else { return 0 }
        if values.isDirectory != true { return Int64(values.fileSize ?? 0) }
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return 0 }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            if isCancelled() { return total }
            guard let info = try? file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]), info.isRegularFile == true else { continue }
            total += Int64(info.fileSize ?? 0)
        }
        return total
    }
}

func formattedBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}
