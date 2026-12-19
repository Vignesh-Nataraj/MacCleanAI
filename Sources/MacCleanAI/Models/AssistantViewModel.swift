import Foundation
import FoundationModels
import Combine

struct AssistantMessage: Identifiable {
    enum Role { case user, assistant }
    let id = UUID()
    let role: Role
    let text: String
}

@MainActor
final class AssistantViewModel: ObservableObject {
    enum Availability: Equatable {
        case checking
        case ready
        case requiresNewerMacOS
        case deviceNotEligible
        case appleIntelligenceDisabled
        case modelNotReady
        case unavailable
    }

    @Published private(set) var availability: Availability = .checking
    @Published private(set) var messages: [AssistantMessage] = []
    @Published private(set) var isGenerating = false

    private var session: Any?

    var availabilityTitle: String {
        switch availability {
        case .checking: "Checking on-device AI…"
        case .ready: "Apple on-device model is ready"
        case .requiresNewerMacOS: "On-device AI needs macOS 26 or later"
        case .deviceNotEligible: "This Mac doesn’t support Apple Intelligence"
        case .appleIntelligenceDisabled: "Apple Intelligence is turned off"
        case .modelNotReady: "Apple’s model is not ready yet"
        case .unavailable: "On-device AI is unavailable right now"
        }
    }

    var availabilityDetail: String {
        switch availability {
        case .checking: "Checking whether Apple’s model is ready on this Mac."
        case .ready: "Replies are generated on this Mac. No AI subscription is required."
        case .requiresNewerMacOS: "Update macOS and use a Mac that supports Apple Intelligence. Local Mac tips remain available here."
        case .deviceNotEligible: "Apple’s on-device model isn’t available on this Mac. Local Mac tips remain available here."
        case .appleIntelligenceDisabled: "Turn on Apple Intelligence in System Settings to use the model. Local Mac tips remain available here."
        case .modelNotReady: "The model may still be downloading or preparing. Try again later; local Mac tips remain available."
        case .unavailable: "The model can’t respond at the moment. Local Mac tips remain available here."
        }
    }

    func refreshAvailability() {
        guard #available(macOS 26.0, *) else {
            availability = .requiresNewerMacOS
            return
        }
        updateAvailabilityForCurrentOS()
    }

    func send(_ prompt: String, scanSummary: String) {
        let question = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isGenerating else { return }
        if availability == .checking { refreshAvailability() }
        messages.append(AssistantMessage(role: .user, text: question))
        isGenerating = true

        if #available(macOS 26.0, *), availability == .ready {
            Task { await generateOnDevice(question, scanSummary: scanSummary) }
        } else {
            messages.append(AssistantMessage(role: .assistant, text: LocalMacAdvisor.reply(to: question, scanSummary: scanSummary)))
            isGenerating = false
        }
    }

    private func updateAvailabilityForCurrentOS() {
        if #available(macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                availability = .ready
            case .unavailable(.deviceNotEligible):
                availability = .deviceNotEligible
            case .unavailable(.appleIntelligenceNotEnabled):
                availability = .appleIntelligenceDisabled
            case .unavailable(.modelNotReady):
                availability = .modelNotReady
            case .unavailable:
                availability = .unavailable
            @unknown default:
                availability = .unavailable
            }
        } else {
            availability = .requiresNewerMacOS
        }
    }

    @available(macOS 26.0, *)
    private func generateOnDevice(_ question: String, scanSummary: String) async {
        let instructions = """
        You are MacCleanAI’s local Mac care assistant. Give concise, calm, practical explanations based only on the user’s question and the scan summary provided. Do not claim to inspect anything outside that summary, do not invent scan findings, and do not claim to change or clean files. Never recommend deleting system files, unknown files, or an entire cache folder. Explain that cleanup suggestions require the person to review and confirm them in MacCleanAI. If you are unsure, say so and suggest opening the relevant review screen.
        """
        let activeSession = (session as? LanguageModelSession) ?? LanguageModelSession(instructions: instructions)
        session = activeSession
        let prompt = """
        Current local scan summary (categories and aggregate sizes only):
        \(scanSummary)

        User question:
        \(question)
        """
        do {
            let response = try await activeSession.respond(to: prompt)
            messages.append(AssistantMessage(role: .assistant, text: response.content))
        } catch {
            updateAvailabilityForCurrentOS()
            messages.append(AssistantMessage(role: .assistant, text: LocalMacAdvisor.reply(to: question, scanSummary: scanSummary)))
        }
        isGenerating = false
    }
}

private enum LocalMacAdvisor {
    static func reply(to question: String, scanSummary: String) -> String {
        let text = question.lowercased()
        if text.contains("safe") || text.contains("delete") || text.contains("remove") {
            return "I can’t confirm that an item is safe from its name alone. Review its category and path in Cleanup first. MacCleanAI only moves items you select to Trash, and you can restore them from there. Apple’s on-device model is unavailable right now, so this answer uses built-in guidance."
        }
        if text.contains("space") || text.contains("storage") || text.contains("disk") || text.contains("large") {
            return scanSummary.isEmpty
                ? "I don’t have scan results yet. Run Smart Care to check common cache, log, crash report, and Trash locations. Apple’s on-device model is unavailable right now, so this answer uses built-in guidance."
                : "Here’s the latest local scan summary:\n\(scanSummary)\n\nOpen Cleanup to review individual items. Nothing is removed until you confirm. Apple’s on-device model is unavailable right now, so this answer uses built-in guidance."
        }
        if text.contains("cache") || text.contains("xcode") || text.contains("derived data") {
            return "Caches and Xcode Derived Data are temporary working files that apps can usually rebuild, though rebuilding may take time. Review the exact items and sizes in Cleanup before moving anything to Trash. Apple’s on-device model is unavailable right now, so this answer uses built-in guidance."
        }
        return "I can still help with basic cleanup guidance, but Apple’s on-device model isn’t available on this Mac right now. Try asking about storage, cache files, or what to review, or open Cleanup to inspect the scan results."
    }
}
