import SwiftUI

struct MainWindowView: View {
    @State private var selection: AppSection = .smartCare
    @StateObject private var scanner = ScanCoordinator()
    @StateObject private var assistant = AssistantViewModel()
    @State private var showAssistant = false
    @State private var showPrivacyDetails = false

    var body: some View {
        ZStack {
            CosmicBackground()
            HStack(spacing: 0) {
                sidebar
                Rectangle().fill(.white.opacity(0.07)).frame(width: 1)
                VStack(spacing: 0) {
                    toolbar
                    Group {
                        if selection == .smartCare {
                            SmartCareView(scanner: scanner, onAskAI: { prompt in
                                openAssistant(with: prompt)
                            }, onReview: { selection = $0 })
                                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                        } else if selection == .homebrew {
                            HomebrewUpdaterView()
                                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                        } else {
                            SectionDetailView(section: selection, scanner: scanner, onAskAI: { prompt in
                                openAssistant(with: prompt)
                            })
                                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            if showAssistant {
                assistantPanel
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                    .zIndex(2)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selection)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: showAssistant)
        .sheet(isPresented: $showPrivacyDetails) {
            PrivacyDetailsView().frame(minWidth: 520, idealWidth: 560, minHeight: 470)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(LinearGradient(colors: Theme.smartCare, startPoint: .topLeading, endPoint: .bottomTrailing))
                    Image(systemName: "sparkles.rectangle.stack.fill").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                }.frame(width: 34, height: 34).shadow(color: Theme.smartCare[1].opacity(0.35), radius: 12)
                VStack(alignment: .leading, spacing: 1) {
                    Text("MacCleanAI").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text("MAC CARE, REIMAGINED").font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1.2).foregroundStyle(Theme.muted)
                }
            }
            .padding(.leading, 18).padding(.top, 38).padding(.bottom, 22)

            Button { selection = .copilot; showAssistant = true } label: {
                HStack(spacing: 9) {
                    Image(systemName: "sparkles").foregroundStyle(LinearGradient(colors: Theme.assistant, startPoint: .topLeading, endPoint: .bottomTrailing))
                    Text("AI HEALTH").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(0.8).foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Circle().fill(Color(hex: 0x52E4B3)).frame(width: 6, height: 6)
                    Text("Good").font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(.white.opacity(0.045), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.08), lineWidth: 1))
            }.buttonStyle(.plain).padding(.horizontal, 14).padding(.bottom, 22)

            Text("YOUR MAC").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.5).foregroundStyle(.white.opacity(0.34)).padding(.leading, 20).padding(.bottom, 9)
            VStack(spacing: 3) {
                ForEach(AppSection.allCases) { section in
                    Button { selection = section } label: {
                        HStack(spacing: 11) {
                            GradientIcon(symbol: section.symbol, colors: section.colors, size: 25)
                            Text(section.rawValue).font(.system(size: 12, weight: selection == section ? .semibold : .medium, design: .rounded))
                            Spacer(minLength: 0)
                            if section == .cleanup && scanner.totalBytes > 0 {
                                Circle().fill(Theme.cleanup[0]).frame(width: 5, height: 5)
                            }
                        }
                        .foregroundStyle(selection == section ? .white : .white.opacity(0.69))
                        .padding(.horizontal, 10).frame(height: 38)
                        .background {
                            if selection == section { RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.10)).overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.08), lineWidth: 1)) }
                        }
                        .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 10)
            Spacer()
            GlassCard(padding: 12) {
                HStack(spacing: 9) {
                    Image(systemName: "lock.shield.fill").foregroundStyle(Theme.protection[0])
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Private by design").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                        Text("Everything stays on this Mac").font(.system(size: 9)).foregroundStyle(Theme.muted)
                    }
                }
            }.padding(.horizontal, 12).padding(.bottom, 14)
        }
        .frame(width: 230)
        .background(.ultraThinMaterial.opacity(0.42))
    }

    private var toolbar: some View {
        HStack {
            Button { showPrivacyDetails = true } label: {
                HStack(spacing: 7) {
                    Image(systemName: "lock.shield.fill").foregroundStyle(Theme.protection[0])
                    Text("Private by default").font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.82))
                    Text("·").foregroundStyle(Theme.muted)
                    Text("No background network checks").font(.system(size: 10)).foregroundStyle(Theme.muted)
                }
            }.buttonStyle(.plain).help("See when MacCleanAI uses the network")
            Spacer()
            HStack(spacing: 8) {
                UtilityPill(icon: "internaldrive", title: "Macintosh HD", value: availableSpace)
                UtilityPill(icon: "memorychip", title: "Installed RAM", value: installedRAM)
                Button { showAssistant = true } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles").foregroundStyle(LinearGradient(colors: Theme.assistant, startPoint: .leading, endPoint: .trailing))
                        Text("Ask AI").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
                    }.padding(.horizontal, 12).frame(height: 30).background(.white.opacity(0.07), in: Capsule()).overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 1))
                }.buttonStyle(.plain)
            }
        }
        .padding(.leading, 24).padding(.trailing, 24).padding(.top, 18).padding(.bottom, 12)
    }

    private var availableSpace: String {
        let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        guard let bytes = values?.volumeAvailableCapacityForImportantUsage else { return "— free" }
        return "\(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)) free"
    }

    private var installedRAM: String {
        ByteCountFormatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory), countStyle: .memory)
    }

    private var scanSummary: String {
        guard !scanner.findings.isEmpty else { return "No Smart Care scan results are available yet." }
        let totals = Dictionary(grouping: scanner.findings, by: \.category)
            .map { category, findings in
                "\(category): \(formattedBytes(findings.reduce(Int64(0)) { $0 + $1.bytes }))"
            }
            .sorted()
            .joined(separator: "\n")
        return "\(formattedBytes(scanner.totalBytes)) found across \(scanner.findings.count) items.\n\(totals)"
    }

    private var assistantPanel: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            AssistantPanel(viewModel: assistant, scanSummary: scanSummary, onClose: { showAssistant = false })
                .frame(maxHeight: .infinity)
                .frame(width: 350)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
    }

    private func openAssistant(with prompt: String = "") {
        showAssistant = true
        let cleanPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanPrompt.isEmpty else { return }
        assistant.send(cleanPrompt, scanSummary: scanSummary)
    }
}

private struct UtilityPill: View {
    let icon: String; let title: String; let value: String
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon).font(.system(size: 10)).foregroundStyle(.white.opacity(0.58))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 8, weight: .medium)).foregroundStyle(Theme.muted)
                Text(value).font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
            }
        }.padding(.horizontal, 10).frame(height: 30).background(.white.opacity(0.055), in: Capsule()).overlay(Capsule().stroke(.white.opacity(0.08), lineWidth: 1))
    }
}

struct CosmicBackground: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(colors: [Theme.canvasTop, Theme.canvasBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Theme.smartCare[1].opacity(0.14), .clear], center: UnitPoint(x: 0.61, y: 0.4), startRadius: 5, endRadius: proxy.size.width * 0.55)
                RadialGradient(colors: [Theme.smartCare[0].opacity(0.055), .clear], center: UnitPoint(x: 0.9, y: 0.9), startRadius: 0, endRadius: proxy.size.width * 0.42)
            }.ignoresSafeArea()
        }
    }
}

#Preview { MainWindowView() }

private struct PrivacyDetailsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                GradientIcon(symbol: "lock.shield.fill", colors: Theme.protection, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Privacy by default").font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text("MacCleanAI works locally. Network actions are user-initiated.").font(.system(size: 11)).foregroundStyle(Theme.muted)
                }
            }
            privacyRow("Local scan", "Reads only ~/Library/Caches, ~/Library/Logs, ~/Library/Developer/Xcode/DerivedData, ~/Library/Application Support/CrashReporter, and ~/.Trash. Scanning does not contact a server.")
            privacyRow("Homebrew", "Checking for updates refreshes Homebrew metadata over the network only when you press Check for Updates. Upgrades and trust changes run only after you choose them.")
            privacyRow("AI assistance", "Built-in guidance works without a network or subscription. When macOS reports Apple’s Foundation Model ready, MacCleanAI can use it on-device with category totals, not file names or paths. macOS may need to download or prepare its model.")
            privacyRow("App updates and telemetry", "MacCleanAI does not check for its own updates in the background and does not send usage telemetry. Visit the release page when you want to check for an update.")
            Spacer(minLength: 0)
            HStack {
                Text("No Full Disk Access. No privileged helper.").font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.protection[0])
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 15).frame(height: 30).background(.white.opacity(0.1), in: Capsule())
            }
        }
        .padding(22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(CosmicBackground())
    }

    @Environment(\.dismiss) private var dismiss

    private func privacyRow(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
            Text(detail).font(.system(size: 10)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(11).frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.07), lineWidth: 1))
    }
}

#Preview { PrivacyDetailsView() }
