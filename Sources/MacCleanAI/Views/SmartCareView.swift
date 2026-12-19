import SwiftUI

struct SmartCareView: View {
    @ObservedObject var scanner: ScanCoordinator
    var onAskAI: (String) -> Void
    var onReview: (AppSection) -> Void
    @State private var showCleanConfirmation = false
    @State private var prompt = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    if scanner.state == .idle {
                        idleState
                    } else if scanner.state == .scanning {
                        scanningState
                    } else {
                        resultsState
                    }
                }
                .frame(maxWidth: 830)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 36)
                .padding(.top, 4)
                .padding(.bottom, 20)
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: scanner.state)
            }
            if scanner.state != .results {
                scanFooter
            }
        }
        .confirmationDialog("Move selected items to Trash?", isPresented: $showCleanConfirmation, titleVisibility: .visible) {
            Button("Move \(formattedBytes(scanner.selectedBytes)) to Trash", role: .destructive) { scanner.cleanSelected() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can review the selected items before continuing. Items are moved to Trash so you can restore them if needed.")
        }
    }

    private var idleState: some View {
        VStack(spacing: 1) {
            AnimatedOrbView()
                .frame(height: 315)
                .padding(.top, 0)
                .padding(.bottom, -18)
            Text("Smart Care")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(-0.8).foregroundStyle(.white)
            Text("Review storage findings and Homebrew updates, with every cleanup choice in your hands.")
                .font(.system(size: 13, weight: .regular)).foregroundStyle(Theme.muted)
                .padding(.top, 7)
            HStack(spacing: 9) {
                Image(systemName: "sparkles").foregroundStyle(Theme.assistant[0])
                TextField("Ask AI: e.g. What can I safely remove?", text: $prompt)
                    .textFieldStyle(.plain).font(.system(size: 11)).foregroundStyle(.white)
                    .onSubmit { submitPrompt() }
                Button(action: submitPrompt) { Image(systemName: "arrow.up.circle.fill").font(.system(size: 19)).foregroundStyle(Theme.assistant[0]) }
                    .buttonStyle(.plain)
                    .disabled(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
            .padding(.horizontal, 14).frame(height: 42).background(.white.opacity(0.055), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 1))
            .frame(maxWidth: 405).padding(.top, 21)
            HStack(spacing: 16) {
                miniFact("On-device scan", "lock.fill")
                Circle().fill(.white.opacity(0.25)).frame(width: 3, height: 3)
                miniFact("Review before cleanup", "checkmark.seal.fill")
            }.padding(.top, 15)
        }
    }

    private var scanningState: some View {
        VStack(spacing: 0) {
            AnimatedOrbView(isScanning: true).frame(height: 360).padding(.top, 2)
            Text("Taking a closer look…").font(.system(size: 25, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text("Checking familiar places for clutter and old diagnostics.").font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.top, 7)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(Theme.smartCare[0])
                    Text(scanner.currentPath).font(.system(size: 10, weight: .medium, design: .monospaced)).foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Text("\(Int(scanner.progress * 100))%").font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(.white.opacity(0.75))
                }
                ProgressView(value: scanner.progress).tint(Theme.smartCare[1])
            }
            .padding(14).background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.08), lineWidth: 1))
            .frame(maxWidth: 390).padding(.top, 22)
            HStack(spacing: 8) { Image(systemName: "lock.fill"); Text("Your scan runs locally on this Mac") }
                .font(.system(size: 10)).foregroundStyle(Theme.muted).padding(.top, 15)
        }
    }

    private var resultsState: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 16) {
                ZStack {
                    Circle().fill(Theme.smartCare[1].opacity(0.18)).frame(width: 66, height: 66)
                    Circle().stroke(LinearGradient(colors: Theme.smartCare, startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2).frame(width: 60, height: 60)
                    Image(systemName: "checkmark").font(.system(size: 23, weight: .semibold)).foregroundStyle(Theme.smartCare[0])
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(scanner.reviewableBytes > 0 ? "Your scan is ready to review" : "Your Mac looks tidy")
                        .font(.system(size: 22, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text(scanner.reviewableFindings.isEmpty ? "No cleanup candidates found in the scanned locations." : "Review the paths and notes before choosing anything to move to Trash.")
                        .font(.system(size: 11)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 4)
                Button { scanner.state = .idle } label: { Image(systemName: "arrow.clockwise").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.75)).frame(width: 31, height: 31).background(.white.opacity(0.07), in: Circle()) }.buttonStyle(.plain)
            }
            HStack(spacing: 6) { Image(systemName: "checkmark.shield.fill").foregroundStyle(Theme.protection[0]); Text("Nothing is removed without your review").foregroundStyle(Theme.muted) }
                .font(.system(size: 10, weight: .medium))
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 11) {
                resultCard(.cleanup, metric: formattedBytes(scanner.reviewableBytes), caption: "estimated reviewable size", note: "\(scanner.reviewableFindings.count) items · none selected", percentage: min(1, Double(scanner.reviewableBytes) / 5_000_000_000))
                resultCard(.protection, metric: "Private", caption: "local scan", note: "No upload", percentage: 1)
                resultCard(.performance, metric: "macOS", caption: "resource tools", note: "Activity Monitor", percentage: 0.8)
                resultCard(.applications, metric: "Apps", caption: "installed apps", note: "App bundle only", percentage: 0.7)
                resultCard(.clutter, metric: "Files", caption: "space review", note: "Find large files", percentage: 0.55)
                resultCard(.copilot, metric: "AI tips", caption: "on your Mac", note: "Ask Copilot", percentage: 0.92)
            }
            if scanner.reviewableBytes > 0 {
                HStack(spacing: 8) { Image(systemName: "externaldrive").foregroundStyle(Theme.cleanup[0]); Text("Estimated size of reviewable items").foregroundStyle(Theme.muted); Spacer(); Text(formattedBytes(scanner.reviewableBytes)).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.white) }
                    .padding(.horizontal, 14).padding(.vertical, 12).background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
            }
            if scanner.selectedBytes == 0 && !scanner.reviewableFindings.isEmpty {
                Text("Nothing is selected. Open Cleanup to review items and choose what, if anything, to move.")
                    .font(.system(size: 9)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .center)
            }
            HStack { Spacer(); Button { showCleanConfirmation = true } label: { HStack(spacing: 8) { Image(systemName: "trash"); Text("Move selected to Trash · \(formattedBytes(scanner.selectedBytes))") }.font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.white).padding(.horizontal, 20).frame(height: 42).background(LinearGradient(colors: Theme.smartCare, startPoint: .leading, endPoint: .trailing), in: Capsule()).shadow(color: Theme.smartCare[1].opacity(0.25), radius: 16, y: 5) }.buttonStyle(.plain).disabled(scanner.selectedBytes == 0).opacity(scanner.selectedBytes == 0 ? 0.45 : 1); Spacer() }
            HStack { Spacer(); Text("Sizes are estimates; disk space is reclaimed after Trash is emptied in Finder.").font(.system(size: 9)).foregroundStyle(Theme.muted); Spacer() }
        }
        .padding(.top, 16)
    }

    private func resultCard(_ section: AppSection, metric: String, caption: String, note: String, percentage: Double) -> some View {
        Button { onReview(section) } label: {
            GlassCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack { GradientIcon(symbol: section.symbol, colors: section.colors, size: 28); Spacer(); Image(systemName: "arrow.up.right").font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.35)) }
                    Text(metric).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(caption).font(.system(size: 9, weight: .medium)).foregroundStyle(Theme.muted)
                        Text(note).font(.system(size: 8, weight: .medium)).foregroundStyle(section.colors.first ?? .white)
                    }
                    GeometryReader { geo in ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.07)); Capsule().fill(LinearGradient(colors: section.colors, startPoint: .leading, endPoint: .trailing)).frame(width: max(4, geo.size.width * percentage)) } }.frame(height: 3)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }.buttonStyle(.plain)
    }

    private var scanFooter: some View {
        VStack(spacing: 6) {
            GlowingScanButton(isScanning: scanner.state == .scanning, progress: scanner.progress, action: scanner.startScan)
            Text(scanner.state == .scanning ? "STOP" : "SCAN YOUR MAC")
                .font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.5).foregroundStyle(.white.opacity(0.62))
            Text(scanner.state == .scanning ? "You can stop at any time" : "A safe, read-only scan to start")
                .font(.system(size: 9)).foregroundStyle(Theme.muted)
        }.padding(.top, 5).padding(.bottom, 13)
    }

    private func miniFact(_ text: String, _ icon: String) -> some View {
        HStack(spacing: 5) { Image(systemName: icon).font(.system(size: 9)); Text(text).font(.system(size: 9, weight: .medium)) }.foregroundStyle(Theme.muted)
    }

    private func submitPrompt() {
        let question = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        onAskAI(question)
        prompt = ""
    }
}

#Preview { SmartCareView(scanner: ScanCoordinator(), onAskAI: { _ in }, onReview: { _ in }).frame(width: 900, height: 730).background(CosmicBackground()) }
