import SwiftUI
import AppKit

struct HomebrewUpdaterView: View {
    @StateObject private var updater = HomebrewUpdaterModel()
    @State private var query = ""
    @State private var confirmUpgrade = false
    @State private var confirmTrust = false
    @State private var confirmUntap = false
    @State private var showTrustManager = false
    @State private var trustScope = HomebrewTrustScope.formula
    @State private var trustTarget = ""

    private var canTrustTarget: Bool { trustScope.accepts(trustTarget) }

    private var visiblePackages: [HomebrewPackage] {
        updater.packages.filter {
            query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
                || $0.kind.rawValue.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            HStack(spacing: 14) {
                overviewCard
                actionCard
            }
            if let tap = updater.repairableTap { unavailableTapCard(tap) }
            trustControls
            if showTrustManager { trustManager }
            if !updater.packages.isEmpty {
                packageList
            } else if !updater.isBusy {
                emptyState
            }
            if !updater.output.isEmpty { commandOutput }
            Spacer(minLength: 0)
            footer
        }
        .padding(.horizontal, 25).padding(.top, 20).padding(.bottom, 24)
        .confirmationDialog("Upgrade selected Homebrew packages?", isPresented: $confirmUpgrade, titleVisibility: .visible) {
            Button("Upgrade \(updater.selectedPackages.count) selected packages") { updater.upgradeSelected() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Homebrew may also update dependencies. Downloads or source builds can use significant battery. Connect your Mac to power before continuing.")
        }
        .confirmationDialog("Trust this Homebrew source?", isPresented: $confirmTrust, titleVisibility: .visible) {
            Button("Trust \(trustScope.rawValue.lowercased())") { updater.trust(trustTarget, scope: trustScope) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(trustScope == .tap
                 ? "Trusting the whole tap lets all current and future formulae, casks, and commands from \(trustTarget) run Ruby code with your user permissions. Trust only if you control or fully trust this tap’s maintainer."
                 : "This grants Homebrew permission to load the selected \(trustScope.rawValue.lowercased()) from \(trustTarget). Its package definition can run code with your user permissions. Verify the source before trusting it.")
        }
        .confirmationDialog("Remove this unavailable tap?", isPresented: $confirmUntap, titleVisibility: .visible) {
            if let tap = updater.repairableTap {
                Button("Remove \(tap)", role: .destructive) { updater.removeUnavailableTap() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the tap’s local repository from Homebrew. It does not uninstall packages already installed from it. Check whether you still need those packages first.")
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            GradientIcon(symbol: AppSection.homebrew.symbol, colors: Theme.homebrew, size: 38)
            VStack(alignment: .leading, spacing: 5) {
                Text("Homebrew").font(.system(size: 26, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text("Review and update your Homebrew packages.").font(.system(size: 12)).foregroundStyle(Theme.muted)
            }
        }
    }

    private var overviewCard: some View {
        GlassCard(padding: 17) {
            VStack(alignment: .leading, spacing: 10) {
                Label("On-demand updates", systemImage: "leaf.fill")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.homebrew[0])
                Text(updater.status).font(.system(size: 11, weight: .medium)).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                if let path = updater.brewPath {
                    Text(path).font(.system(size: 9, design: .monospaced)).foregroundStyle(Theme.muted).lineLimit(1)
                }
                if updater.isBusy { ProgressView().controlSize(.small).tint(Theme.homebrew[0]) }
            }
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
    }

    private var actionCard: some View {
        GlassCard(padding: 17) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Manual control").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                Text("Nothing checks or upgrades in the background. A check refreshes Homebrew metadata only after you ask.")
                    .font(.system(size: 9)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button(action: updater.checkForUpdates) {
                        Label(updater.isBusy ? "Working…" : "Check for Updates", systemImage: "arrow.clockwise")
                            .font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(height: 30)
                            .background(LinearGradient(colors: Theme.homebrew, startPoint: .leading, endPoint: .trailing), in: Capsule())
                    }
                    .buttonStyle(.plain).disabled(updater.isBusy || updater.brewPath == nil)
                    if !updater.packages.isEmpty {
                        Button("Select all") { updater.selectAll() }.font(.system(size: 9, weight: .medium)).buttonStyle(.plain).foregroundStyle(Theme.homebrew[0]).disabled(updater.isBusy)
                        Button("Clear") { updater.clearSelection() }.font(.system(size: 9, weight: .medium)).buttonStyle(.plain).foregroundStyle(Theme.muted).disabled(updater.isBusy)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
    }

    private func unavailableTapCard(_ tap: String) -> some View {
        GlassCard(padding: 13) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.performance[0])
                VStack(alignment: .leading, spacing: 3) {
                    Text("Homebrew tap is unavailable: \(tap)").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                    Text("This is a missing repository error, separate from Homebrew tap trust. Remove the local tap only if you no longer use it.")
                        .font(.system(size: 9)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Button("Remove broken tap") { confirmUntap = true }
                    .font(.system(size: 9, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).frame(height: 28).background(.white.opacity(0.08), in: Capsule())
                    .buttonStyle(.plain).disabled(updater.isBusy)
            }
        }
    }

    private var trustControls: some View {
        GlassCard(padding: 12) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.shield.fill").foregroundStyle(Theme.protection[0])
                VStack(alignment: .leading, spacing: 3) {
                    Text("Homebrew tap trust").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                    Text(updater.trustWarning ? "Homebrew skipped an untrusted tap during the last check." : "Review trust and grant it only to a source or package you recognize.")
                        .font(.system(size: 9)).foregroundStyle(updater.trustWarning ? Theme.performance[0] : Theme.muted)
                }
                Spacer()
                Button(showTrustManager ? "Hide" : "Manage trust") { showTrustManager.toggle() }
                    .font(.system(size: 9, weight: .semibold)).foregroundStyle(Theme.protection[0]).buttonStyle(.plain)
            }
        }
    }

    private var trustManager: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("TRUST A HOMEBREW SOURCE").font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1).foregroundStyle(.white.opacity(0.42))
                    Spacer()
                    Button("Review untrusted sources") { updater.reviewTrustStatus() }
                        .font(.system(size: 9, weight: .semibold)).foregroundStyle(Theme.protection[0]).buttonStyle(.plain).disabled(updater.isBusy)
                }
                Text("Prefer trusting one formula, cask, or command. Whole-tap trust covers all current and future packages and commands from that tap.")
                    .font(.system(size: 9)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Picker("Scope", selection: $trustScope) {
                        ForEach(HomebrewTrustScope.allCases) { scope in Text(scope.rawValue).tag(scope) }
                    }
                    .labelsHidden().frame(width: 125).disabled(updater.isBusy)
                    TextField(trustScope == .tap ? "user/repository" : "user/repository/package", text: $trustTarget)
                        .textFieldStyle(.plain).font(.system(size: 10, design: .monospaced)).frame(height: 30)
                        .padding(.horizontal, 10).background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                    Button("Review & Trust") { confirmTrust = true }
                        .font(.system(size: 9, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 11).frame(height: 30)
                        .background(LinearGradient(colors: Theme.protection, startPoint: .leading, endPoint: .trailing), in: Capsule())
                        .buttonStyle(.plain).disabled(updater.isBusy || !canTrustTarget)
                }
                if canTrustTarget {
                    Text("Command preview: brew \(trustScope.arguments(for: trustTarget.trimmingCharacters(in: .whitespacesAndNewlines)).dropFirst().joined(separator: " "))")
                        .font(.system(size: 8, design: .monospaced)).foregroundStyle(Theme.muted).textSelection(.enabled)
                }
                if trustScope == .tap {
                    Text("Whole-tap trust is broad. If only one package is needed, choose Formula, Cask, or Command instead.")
                        .font(.system(size: 8, weight: .medium)).foregroundStyle(Theme.performance[0])
                }
            }
        }
    }

    private var packageList: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("AVAILABLE UPDATES").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.2).foregroundStyle(.white.opacity(0.45))
                    Spacer()
                    Text("\(updater.selectedPackages.count) selected").font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                    TextField("Filter", text: $query).textFieldStyle(.plain).font(.system(size: 9)).frame(width: 100)
                        .padding(.horizontal, 9).frame(height: 26).background(.white.opacity(0.05), in: Capsule())
                    Button { confirmUpgrade = true } label: {
                        Label("Upgrade", systemImage: "arrow.up.circle.fill")
                            .font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(height: 30)
                            .background(LinearGradient(colors: Theme.homebrew, startPoint: .leading, endPoint: .trailing), in: Capsule())
                    }
                    .buttonStyle(.plain).disabled(updater.isBusy || updater.selectedPackages.isEmpty)
                }
                HStack { Text("PACKAGE"); Spacer(); Text("INSTALLED").frame(width: 150, alignment: .leading); Text("AVAILABLE").frame(width: 130, alignment: .leading) }
                    .font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1).foregroundStyle(.white.opacity(0.34)).padding(.horizontal, 10)
                ScrollView {
                    LazyVStack(spacing: 5) {
                        ForEach(visiblePackages) { packageRow($0) }
                        if visiblePackages.isEmpty {
                            Text("No packages match this filter.").font(.system(size: 10)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity).padding(22)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func packageRow(_ package: HomebrewPackage) -> some View {
        Button { updater.toggle(package) } label: {
            HStack(spacing: 10) {
                Image(systemName: updater.selectedIDs.contains(package.id) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(updater.selectedIDs.contains(package.id) ? Theme.homebrew[0] : .white.opacity(0.3))
                VStack(alignment: .leading, spacing: 2) {
                    Text(package.name).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                    Text(package.kind == .formula ? "Formula" : "Cask").font(.system(size: 8)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(package.installedVersion).font(.system(size: 9, design: .monospaced)).foregroundStyle(Theme.muted).frame(width: 150, alignment: .leading).lineLimit(1)
                Text(package.availableVersion).font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(Theme.homebrew[0]).frame(width: 130, alignment: .leading).lineLimit(1)
            }
            .padding(.horizontal, 10).frame(height: 42)
            .background(updater.selectedIDs.contains(package.id) ? Theme.homebrew[1].opacity(0.13) : .white.opacity(0.025), in: RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain).disabled(updater.isBusy)
    }

    private var emptyState: some View {
        GlassCard(padding: 24) {
            VStack(spacing: 9) {
                Image(systemName: updater.brewPath == nil ? "shippingbox" : "checkmark.seal.fill")
                    .font(.system(size: 26)).foregroundStyle(Theme.homebrew[0])
                Text(updater.brewPath == nil ? "Homebrew is not installed" : "Ready to check for updates")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                Text(updater.brewPath == nil ? "Install Homebrew from its official website to manage packages here." : "MacCleanAI will list outdated formulae and casks after you request a check.")
                    .font(.system(size: 10)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                if updater.brewPath == nil {
                    Button("Open brew.sh") { if let url = URL(string: "https://brew.sh") { NSWorkspace.shared.open(url) } }
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.homebrew[0]).buttonStyle(.plain)
                }
            }.frame(maxWidth: .infinity).padding(.vertical, 18)
        }
    }

    private var commandOutput: some View {
        GlassCard(padding: 12) {
            VStack(alignment: .leading, spacing: 7) {
                Text("HOMEBREW OUTPUT").font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1).foregroundStyle(Theme.muted)
                ScrollView { Text(updater.output).font(.system(size: 8, design: .monospaced)).foregroundStyle(.white.opacity(0.75)).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled) }
                    .frame(maxHeight: 110)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(systemName: "battery.100percent").foregroundStyle(Theme.homebrew[0])
            Text("Homebrew commands run only after you request them. Checks need a network connection; upgrades may download or compile packages and can use extra battery.")
                .font(.system(size: 9)).foregroundStyle(Theme.muted)
        }
        .padding(12).background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview { HomebrewUpdaterView().frame(width: 1100, height: 760).background(CosmicBackground()) }
