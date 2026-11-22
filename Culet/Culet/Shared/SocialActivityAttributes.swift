import ActivityKit
import Foundation

struct SocialActivityAttributes: ActivityAttributes {
    typealias ContentState = PromptProgress

    let sessionID: String
    var sceneID: String? = nil
    let title: String
    var colorIndex: Int? = nil
    let symbol: String
    let startedAt: Date
    let endsAt: Date
    let discreet: Bool
    var rotation: Int? = nil
    var usesLibraryDeck: Bool? = nil

    var resolvedSceneID: String {
        sceneID ?? SituationLibrary.all.first(where: { $0.title == title })?.id ?? "custom-\(sessionID)"
    }
    var deck: [ConversationPrompt] {
        if usesLibraryDeck == true { return SessionPromptDeck.load(sessionID: sessionID) ?? [] }
        return PromptLibrary.deck(sceneID: resolvedSceneID, title: title)
    }
    func prompt(for state: ContentState) -> ConversationPrompt? {
        if let prompt = state.displayedPrompt { return prompt }
        let prompts = deck
        if prompts.indices.contains(state.promptIndex), prompts[state.promptIndex].kind == state.kind {
            return prompts[state.promptIndex]
        }
        return prompts.first { $0.kind == state.kind }
    }
}
