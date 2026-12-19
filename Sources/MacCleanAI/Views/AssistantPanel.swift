import SwiftUI

struct AssistantPanel: View {
    @ObservedObject var viewModel: AssistantViewModel
    let scanSummary: String
    var onClose: () -> Void
    @State private var draft = ""

    private let suggestedQuestions = [
        "What is taking up storage?",
        "Which items should I review?",
        "What is Xcode Derived Data?"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            availabilityNotice
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        if viewModel.messages.isEmpty {
                            welcome
                            ForEach(suggestedQuestions, id: \.self) { question in
                                Button { send(question) } label: {
                                    HStack {
                                        Image(systemName: "sparkle").foregroundStyle(Theme.assistant[0])
                                        Text(question).font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.82))
                                        Spacer()
                                        Image(systemName: "arrow.up.left").font(.system(size: 8, weight: .semibold)).foregroundStyle(Theme.muted)
                                    }
                                    .padding(10)
                                    .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 9))
                                }.buttonStyle(.plain)
                            }
                        } else {
                            ForEach(viewModel.messages) { message in
                                messageBubble(message)
                                    .id(message.id)
                            }
                            if viewModel.isGenerating {
                                HStack(spacing: 8) {
                                    ProgressView().controlSize(.small).tint(Theme.assistant[0])
                                    Text("Thinking on this Mac…").font(.system(size: 10)).foregroundStyle(Theme.muted)
                                }.padding(.vertical, 5)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .onChange(of: viewModel.messages.count) { _, _ in
                    guard let lastID = viewModel.messages.last?.id else { return }
                    withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(lastID, anchor: .bottom) }
                }
            }
            composer
        }
        .padding(18)
        .frame(minWidth: 350, maxWidth: 350, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .overlay(alignment: .leading) { Rectangle().fill(.white.opacity(0.1)).frame(width: 1) }
        .task { viewModel.refreshAvailability() }
    }

    private var header: some View {
        HStack(spacing: 10) {
            GradientIcon(symbol: "sparkles", colors: Theme.assistant)
            VStack(alignment: .leading, spacing: 2) {
                Text("Ask MacCleanAI").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text("Private Mac care assistant").font(.system(size: 9)).foregroundStyle(Theme.muted)
            }
            Spacer()
            Button { viewModel.refreshAvailability() } label: {
                Image(systemName: "arrow.clockwise").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted).frame(width: 26, height: 26).background(.white.opacity(0.05), in: Circle())
            }.buttonStyle(.plain).help("Check on-device model availability again")
            Button(action: onClose) { Image(systemName: "xmark").font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted).frame(width: 26, height: 26).background(.white.opacity(0.05), in: Circle()) }.buttonStyle(.plain)
        }
    }

    private var availabilityNotice: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Circle().fill(viewModel.availability == .ready ? Theme.protection[0] : Theme.performance[0]).frame(width: 6, height: 6)
                Text(viewModel.availabilityTitle).font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
            }
            Text("Apple’s on-device AI requires macOS 26 or later and a Mac that supports Apple Intelligence. Language, region, settings, and model readiness can affect availability. Local Mac tips work without the model.")
                .font(.system(size: 9)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            if viewModel.availability != .ready && viewModel.availability != .checking {
                Text(viewModel.availabilityDetail).font(.system(size: 9, weight: .medium)).foregroundStyle(Theme.assistant[0]).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.07), lineWidth: 1))
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Your Mac, in plain language.").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text("Ask about the latest scan, cleanup categories, or how a maintenance suggestion works. MacCleanAI won’t remove anything for you.")
                .font(.system(size: 10)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
        }.padding(.vertical, 4)
    }

    private var composer: some View {
        HStack(spacing: 8) {
            TextField("Ask about your Mac…", text: $draft)
                .textFieldStyle(.plain)
                .font(.system(size: 10))
                .foregroundStyle(.white)
                .onSubmit { sendDraft() }
            Button(action: sendDraft) {
                Image(systemName: "arrow.up.circle.fill").font(.system(size: 20)).foregroundStyle(Theme.assistant[0])
            }
            .buttonStyle(.plain)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isGenerating)
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(.white.opacity(0.06), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 1))
    }

    private func messageBubble(_ message: AssistantMessage) -> some View {
        HStack {
            if message.role == .user { Spacer(minLength: 34) }
            Text(message.text)
                .font(.system(size: 10))
                .foregroundStyle(message.role == .user ? .white : .white.opacity(0.82))
                .lineSpacing(3)
                .textSelection(.enabled)
                .padding(10)
                .background(message.role == .user ? Theme.assistant[1].opacity(0.24) : .white.opacity(0.055), in: RoundedRectangle(cornerRadius: 11))
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(.white.opacity(0.07), lineWidth: 1))
            if message.role == .assistant { Spacer(minLength: 22) }
        }
    }

    private func sendDraft() {
        send(draft)
    }

    private func send(_ text: String) {
        viewModel.send(text, scanSummary: scanSummary)
        draft = ""
    }
}

#Preview {
    AssistantPanel(viewModel: AssistantViewModel(), scanSummary: "", onClose: {})
        .frame(height: 720)
        .background(CosmicBackground())
}
