import SwiftUI
import AppKit

struct SectionDetailView: View {
    let section: AppSection
    @ObservedObject var scanner: ScanCoordinator
    var onAskAI: (String) -> Void
    @State private var selectedFilter = "All items"
    @State private var selectedApp: String?
    @State private var query = ""
    @State private var confirmCleanup = false
    @State private var confirmUninstall = false
    @State private var uninstallMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 11) { GradientIcon(symbol: section.symbol, colors: section.colors, size: 38); Text(section.rawValue).font(.system(size: 26, weight: .bold, design: .rounded)).foregroundStyle(.white) }
                Text(subtitle).font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.leading, 49)
            }
            HStack(spacing: 14) {
                masterPane
                detailPane
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 25).padding(.top, 20).padding(.bottom, 24)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selectedFilter)
        .confirmationDialog("Move selected cleanup items to Trash?", isPresented: $confirmCleanup, titleVisibility: .visible) {
            Button("Move \(formattedBytes(scanner.selectedBytes)) to Trash", role: .destructive) { scanner.cleanSelected() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Review the item paths and sizes before continuing. You can restore items from Trash.") }
        .confirmationDialog("Move \(selectedApp ?? "app") to Trash?", isPresented: $confirmUninstall, titleVisibility: .visible) {
            Button("Move app bundle to Trash", role: .destructive) { uninstallSelectedApp() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Only the selected app bundle will be moved. Related support files are not removed in this version.") }
        .alert("Could not move app", isPresented: Binding(get: { uninstallMessage != nil }, set: { if !$0 { uninstallMessage = nil } })) {
            Button("OK", role: .cancel) { uninstallMessage = nil }
        } message: { Text(uninstallMessage ?? "") }
    }

    private var subtitle: String {
        switch section {
        case .cleanup: "Find and review temporary files taking up space."
        case .protection: "Keep your personal data and Mac health in view."
        case .performance: "Small maintenance tasks that help your Mac feel responsive."
        case .applications: "See installed apps and remove the ones you no longer use."
        case .homebrew: "Review Homebrew updates and choose what to upgrade."
        case .clutter: "Find space-hungry files and take back control of storage."
        case .copilot: "A private assistant for understanding and caring for your Mac."
        case .smartCare: ""
        }
    }

    private var masterPane: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Text("CATEGORIES").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.3).foregroundStyle(.white.opacity(0.42)); Spacer(); Image(systemName: "slider.horizontal.3").font(.system(size: 11)).foregroundStyle(Theme.muted) }
            if section == .applications {
                categoryRow("All applications", amount: "\(installedApps.count) apps", icon: "square.grid.2x2.fill", selected: selectedFilter == "All applications") { selectedFilter = "All applications" }
                categoryRow("Recently added", amount: "Installed apps", icon: "clock.fill", selected: selectedFilter == "Recently added") { selectedFilter = "Recently added" }
            } else if section == .clutter {
                categoryRow("Large files", amount: "Over 100 MB", icon: "doc.zipper", selected: selectedFilter == "Large files") { selectedFilter = "Large files" }
                categoryRow("Downloads", amount: "Your Downloads", icon: "arrow.down.circle.fill", selected: selectedFilter == "Downloads") { selectedFilter = "Downloads" }
                categoryRow("Old files", amount: "Not opened recently", icon: "calendar", selected: selectedFilter == "Old files") { selectedFilter = "Old files" }
            } else {
                let groups = Dictionary(grouping: scanner.findings, by: \.category)
                let keys = groups.keys.sorted()
                if keys.isEmpty {
                    categoryRow("Scan results", amount: scanner.state == .scanning ? "Scanning…" : "Run Smart Care", icon: "sparkles", selected: true) { scanner.startScan() }
                } else {
                    ForEach(keys, id: \.self) { key in
                        let items = groups[key] ?? []
                        let bytes = items.reduce(Int64(0)) { $0 + $1.bytes }
                        categoryRow(key, amount: formattedBytes(bytes), icon: iconFor(key), selected: selectedFilter == key || selectedFilter == "All items") { selectedFilter = key }
                        GeometryReader { geo in ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.06)); Capsule().fill(LinearGradient(colors: section.colors, startPoint: .leading, endPoint: .trailing)).frame(width: min(geo.size.width, geo.size.width * min(1, Double(bytes) / Double(max(scanner.totalBytes, 1))))) } }.frame(height: 3).padding(.leading, 30).padding(.top, -7)
                    }
                }
                if section == .cleanup || section == .protection { Button { scanner.startScan() } label: { Label("Scan again", systemImage: "arrow.clockwise").font(.system(size: 10, weight: .semibold)).foregroundStyle(section.colors.first ?? .white).padding(.top, 7) }.buttonStyle(.plain) }
            }
            Spacer(minLength: 6)
            GlassCard(padding: 13) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack { Image(systemName: "externaldrive.fill").foregroundStyle(Theme.performance[0]); Text("Macintosh HD").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white); Spacer() }
                    StorageBarView(segments: storageSegments)
                }
            }
        }
        .padding(15).frame(minWidth: 228, maxWidth: 228, maxHeight: .infinity, alignment: .topLeading)
        .background(.white.opacity(0.028), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.07), lineWidth: 1))
    }

    private var detailPane: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text(section == .applications ? "Applications" : (selectedFilter == "All items" ? "Items to review" : selectedFilter)).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Spacer()
                HStack(spacing: 7) { Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted); TextField("Search items", text: $query).textFieldStyle(.plain).font(.system(size: 10)).frame(width: 100) }
                    .padding(.horizontal, 10).frame(height: 29).background(.white.opacity(0.05), in: Capsule())
                    .overlay(alignment: .trailing) {
                        if !query.isEmpty {
                            Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted) }
                                .buttonStyle(.plain).padding(.trailing, 8)
                        }
                    }
                Button { onAskAI(query.isEmpty ? "What can I safely remove?" : "Help me find and review items matching: \(query)") } label: { HStack(spacing: 5) { Image(systemName: "sparkles"); Text("Ask AI") }.font(.system(size: 10, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 10).frame(height: 29).background(LinearGradient(colors: Theme.assistant, startPoint: .leading, endPoint: .trailing), in: Capsule()) }.buttonStyle(.plain)
            }
            if section == .cleanup && !scanner.findings.isEmpty {
                HStack(spacing: 8) {
                    Text("Review each item before selecting it. Nothing is selected automatically.")
                        .font(.system(size: 9)).foregroundStyle(Theme.muted)
                    Spacer()
                    Button(allVisibleFindingsSelected ? "Deselect all" : "Select all") {
                        if allVisibleFindingsSelected {
                            scanner.deselect(visibleSelectableFindings)
                        } else {
                            scanner.select(visibleSelectableFindings)
                        }
                    }
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(section.colors.first ?? .white)
                    .buttonStyle(.plain)
                    .disabled(visibleSelectableFindings.isEmpty)
                    .help("Select or deselect the items currently shown")
                }
            }
            HStack { Text(section == .applications ? "APP" : "NAME"); Spacer(); Text("STATUS").frame(width: 95, alignment: .leading); Text("SIZE").frame(width: 70, alignment: .trailing) }
                .font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1).foregroundStyle(.white.opacity(0.35)).padding(.horizontal, 12)
            ScrollView {
                LazyVStack(spacing: 5) {
                    if section == .applications { appRows }
                    else { findingRows }
                    if section == .performance { performanceRows }
                    if section == .copilot { copilotContent }
                    if section == .clutter { clutterRows }
                    if section == .protection { protectionRows }
                }
            }
            HStack(spacing: 9) {
                Image(systemName: "info.circle.fill").foregroundStyle(section.colors.first ?? .white)
                Text(footerText).font(.system(size: 10)).foregroundStyle(Theme.muted)
                Spacer()
                if section == .cleanup && !scanner.findings.isEmpty {
                    Text("\(formattedBytes(scanner.selectedBytes)) selected").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                    Button { confirmCleanup = true } label: { Text("Move to Trash").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 12).frame(height: 30).background(LinearGradient(colors: section.colors, startPoint: .leading, endPoint: .trailing), in: Capsule()) }.buttonStyle(.plain).disabled(scanner.selectedBytes == 0)
                }
                if section == .applications, selectedApp != nil {
                    Button { confirmUninstall = true } label: { Text("Uninstall").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 12).frame(height: 30).background(LinearGradient(colors: section.colors, startPoint: .leading, endPoint: .trailing), in: Capsule()) }.buttonStyle(.plain)
                }
            }.padding(12).background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.white.opacity(0.028), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.07), lineWidth: 1))
    }

    @ViewBuilder private var appRows: some View {
        ForEach(installedApps.filter { matches($0) }, id: \.self) { name in
            HStack(spacing: 11) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: appURL(for: name)?.path ?? "/Applications/\(name).app")).resizable().frame(width: 32, height: 32).clipShape(RoundedRectangle(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 3) { Text(name).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white); Text("/Applications/\(name).app").font(.system(size: 8, design: .monospaced)).foregroundStyle(Theme.muted).lineLimit(1) }
                Spacer()
                Text(selectedApp == name ? "Selected" : "Installed").font(.system(size: 9, weight: .medium)).foregroundStyle(selectedApp == name ? Theme.applications[0] : Theme.muted).frame(width: 95, alignment: .leading)
                Text("Review").font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.76)).frame(width: 70, alignment: .trailing)
                Button { selectedApp = selectedApp == name ? nil : name } label: { Image(systemName: selectedApp == name ? "checkmark.circle.fill" : "circle").foregroundStyle(selectedApp == name ? Theme.applications[0] : .white.opacity(0.28)) }.buttonStyle(.plain)
            }
            .padding(.horizontal, 10).frame(height: 52).background(selectedApp == name ? Theme.applications[1].opacity(0.12) : .white.opacity(0.025), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selectedApp == name ? Theme.applications[1].opacity(0.35) : .clear, lineWidth: 1))
        }
    }

    @ViewBuilder private var findingRows: some View {
        let visible = visibleFindings
        if visible.isEmpty {
            GlassCard(padding: 22) {
                VStack(spacing: 10) {
                    Image(systemName: "sparkle.magnifyingglass").font(.system(size: 27)).foregroundStyle(section.colors.first ?? .white)
                    Text(scanner.state == .scanning ? "Scanning your Mac…" : (query.isEmpty ? "Nothing to show yet" : "No matching items")).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                    Text(query.isEmpty ? "Run Smart Care to check common cache, log, crash report, and Trash locations." : "Try another name, category, or path, or clear your search.").font(.system(size: 10)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    if !query.isEmpty { Button("Clear search") { query = "" }.font(.system(size: 10, weight: .semibold)).foregroundStyle(section.colors.first ?? .white).buttonStyle(.plain) }
                    else if scanner.state != .scanning { Button("Start a scan", action: scanner.startScan).font(.system(size: 10, weight: .semibold)).foregroundStyle(section.colors.first ?? .white).buttonStyle(.plain) }
                }.frame(maxWidth: .infinity).padding(.vertical, 20)
            }
        } else {
            ForEach(visible) { finding in
                HStack(spacing: 11) {
                    GradientIcon(symbol: iconFor(finding.category), colors: section.colors, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(finding.title).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                        Text(finding.path.replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~"))
                            .font(.system(size: 8, design: .monospaced)).foregroundStyle(Theme.muted).lineLimit(1)
                        Text(finding.reviewNote).font(.system(size: 8)).foregroundStyle(Theme.muted.opacity(0.9)).lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Text(finding.reviewLabel).font(.system(size: 8, weight: .medium)).foregroundStyle(finding.category == "Trash" || finding.category == "App Logs" || finding.category == "Crash Reports" ? Theme.performance[0] : Theme.protection[0]).frame(width: 95, alignment: .leading)
                    Text(formattedBytes(finding.bytes)).font(.system(size: 9, weight: .semibold, design: .rounded)).foregroundStyle(.white.opacity(0.85)).frame(width: 70, alignment: .trailing)
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: finding.path)])
                    } label: {
                        Image(systemName: "folder").font(.system(size: 10)).foregroundStyle(.white.opacity(0.72))
                            .frame(width: 23, height: 23).background(.white.opacity(0.05), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Reveal this scanned item in Finder")
                    .accessibilityLabel("Reveal \(finding.title) in Finder")
                    Button { onAskAI("Is this item safe to remove: \(finding.title) in category \(finding.category)?") } label: { Image(systemName: "sparkles").font(.system(size: 10)).foregroundStyle(Theme.assistant[0]).frame(width: 23, height: 23).background(.white.opacity(0.05), in: Circle()) }.buttonStyle(.plain)
                    Button { scanner.toggle(finding) } label: { Image(systemName: finding.category == "Trash" ? "minus.circle" : (scanner.selectedPaths.contains(finding.path) ? "checkmark.circle.fill" : "circle")).foregroundStyle(scanner.selectedPaths.contains(finding.path) ? (section.colors.first ?? .white) : .white.opacity(0.25)) }.buttonStyle(.plain).disabled(finding.category == "Trash")
                }.padding(.horizontal, 10).frame(height: 59).background(.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var performanceRows: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 11) {
                    GradientIcon(symbol: "waveform.path.ecg", colors: section.colors)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Check performance with macOS").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                        Text("macOS manages memory automatically. Forcing apps to release memory can make them reload data; it does not guarantee a speed improvement.")
                            .font(.system(size: 9)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Button {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
                } label: {
                    Label("Open Activity Monitor", systemImage: "arrow.up.forward.app")
                        .font(.system(size: 9, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 11).frame(height: 29)
                        .background(.white.opacity(0.07), in: Capsule())
                }.buttonStyle(.plain)
            }
        }
    }

    private var copilotContent: some View {
        GlassCard(padding: 18) { VStack(alignment: .leading, spacing: 14) { HStack { GradientIcon(symbol: "sparkles", colors: Theme.assistant, size: 42); VStack(alignment: .leading) { Text("Your Mac, in plain language.").font(.system(size: 14, weight: .bold)).foregroundStyle(.white); Text("Private guidance, right on your desktop.").font(.system(size: 10)).foregroundStyle(Theme.muted) } }; ForEach(["What is safe to delete?", "Why is my Mac running slowly?", "Where did my disk space go?"].filter { matches($0) }, id: \.self) { prompt in Button { onAskAI(prompt) } label: { HStack { Image(systemName: "arrow.up.right").font(.system(size: 9)); Text(prompt).font(.system(size: 10)); Spacer(); Image(systemName: "chevron.right").font(.system(size: 8)) }.foregroundStyle(.white.opacity(0.8)).padding(10).background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 9)) }.buttonStyle(.plain) } } }
    }

    private var clutterRows: some View {
        ForEach(Array([("Downloads", "Review large downloads you no longer need", "arrow.down.to.line"), ("Large files", "Find files over 100 MB", "doc.zipper"), ("Old files", "Review files untouched for 6 months", "clock.arrow.circlepath")].filter { matches("\($0.0) \($0.1)") }.enumerated()), id: \.offset) { _, item in
            GlassCard(padding: 14) { HStack(spacing: 12) { GradientIcon(symbol: item.2, colors: section.colors); VStack(alignment: .leading, spacing: 4) { Text(item.0).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white); Text(item.1).font(.system(size: 9)).foregroundStyle(Theme.muted) }; Spacer(); Button { onAskAI("How can I review my \(item.0.lowercased()) safely?") } label: { Label("Review", systemImage: "sparkles").font(.system(size: 9, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 10).frame(height: 27).background(.white.opacity(0.07), in: Capsule()) }.buttonStyle(.plain) } }
        }
    }

    private var protectionRows: some View {
        ForEach(Array([("Privacy scan", "Review app access to camera, microphone and files", "hand.raised.fill", "Ready"), ("Crash reports", "Old diagnostics that can be reviewed for cleanup", "ladybug.fill", "Local only"), ("Sensitive data", "This app does not upload your scan results", "lock.fill", "Protected")].filter { matches("\($0.0) \($0.1)") }.enumerated()), id: \.offset) { _, item in
            GlassCard(padding: 14) { HStack(spacing: 12) { GradientIcon(symbol: item.2, colors: section.colors); VStack(alignment: .leading, spacing: 4) { Text(item.0).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white); Text(item.1).font(.system(size: 9)).foregroundStyle(Theme.muted) }; Spacer(); Text(item.3).font(.system(size: 9, weight: .medium)).foregroundStyle(Theme.protection[0]) } }
        }
    }

    private var installedApps: [String] {
        let roots = [URL(fileURLWithPath: "/Applications"), FileManager.default.homeDirectoryForCurrentUser.appending(path: "Applications")]
        return Array(Set(roots.flatMap { (try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil))?.filter { $0.pathExtension == "app" }.map { $0.deletingPathExtension().lastPathComponent } ?? [] })).sorted()
    }

    private var storageSegments: [(String, Double, Color)] {
        let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
        guard let total = values?.volumeTotalCapacity, total > 0,
              let free = values?.volumeAvailableCapacityForImportantUsage else {
            return []
        }
        let freeRatio = min(1, max(0, Double(free) / Double(total)))
        return [("Used", 1 - freeRatio, section.colors.first ?? .purple), ("Free", freeRatio, .white.opacity(0.18))]
    }

    private func appURL(for name: String) -> URL? {
        let roots = [URL(fileURLWithPath: "/Applications"), FileManager.default.homeDirectoryForCurrentUser.appending(path: "Applications")]
        return roots.compactMap { try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil) }.flatMap { $0 }.first { $0.lastPathComponent == "\(name).app" }
    }

    private func uninstallSelectedApp() {
        guard let selectedApp, let url = appURL(for: selectedApp) else { return }
        let appName = selectedApp
        Task.detached(priority: .userInitiated) {
            do {
                try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                await MainActor.run { self.selectedApp = nil }
            } catch {
                await MainActor.run { self.uninstallMessage = "MacCleanAI could not move \(appName) to Trash. The app may be protected or currently in use." }
            }
        }
    }

    private var footerText: String {
        switch section {
        case .cleanup: "Sizes are estimates. Space is reclaimed after you empty Trash in Finder."
        case .protection: "Privacy checks stay on your Mac."
        case .performance: "Review each action before you run it."
        case .applications: "Select an app to review its related files."
        case .homebrew: "Homebrew runs only when you request a check or upgrade."
        case .clutter: "Files are only changed after your review."
        case .copilot: "Apple’s on-device model is used when this Mac supports it; local guidance remains available otherwise."
        case .smartCare: ""
        }
    }

    private var visibleFindings: [ScanFinding] {
        scanner.findings.filter {
            (selectedFilter == "All items" || $0.category == selectedFilter)
                && matches("\($0.title) \($0.category) \($0.path)")
        }
    }

    private var visibleSelectableFindings: [ScanFinding] {
        visibleFindings.filter { $0.category != "Trash" }
    }

    private var allVisibleFindingsSelected: Bool {
        !visibleSelectableFindings.isEmpty
            && visibleSelectableFindings.allSatisfy { scanner.selectedPaths.contains($0.path) }
    }

    private func matches(_ value: String) -> Bool {
        query.isEmpty || value.localizedCaseInsensitiveContains(query.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func categoryRow(_ title: String, amount: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) { Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundStyle(section.colors.first ?? .white).frame(width: 20); VStack(alignment: .leading, spacing: 2) { Text(title).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white); Text(amount).font(.system(size: 8)).foregroundStyle(Theme.muted) }; Spacer(); Image(systemName: "chevron.right").font(.system(size: 8, weight: .bold)).foregroundStyle(Theme.muted.opacity(0.75)) }.padding(.horizontal, 9).frame(height: 46).background(selected ? .white.opacity(0.075) : .clear, in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain)
    }

    private func iconFor(_ category: String) -> String {
        switch category { case "User Caches": "shippingbox.fill"; case "App Logs": "doc.text.fill"; case "Xcode Derived Data": "hammer.fill"; case "Crash Reports": "ladybug.fill"; case "Trash": "trash.fill"; default: "folder.fill" }
    }
}

#Preview { SectionDetailView(section: .cleanup, scanner: ScanCoordinator(), onAskAI: { _ in }).frame(width: 1000, height: 730).background(CosmicBackground()) }
