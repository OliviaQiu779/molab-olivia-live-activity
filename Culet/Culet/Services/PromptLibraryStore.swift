import Foundation
import Observation

@MainActor @Observable
final class PromptLibraryStore {
    private var document = PromptLibraryDocument()
    private(set) var loadFailed = false
    var errorMessage: String?
    private let file: PromptLibraryFile

    init(file: PromptLibraryFile = .current) {
        self.file = file
        reload()
    }

    func reload() {
        do {
            document = try file.load()
            loadFailed = false
            errorMessage = nil
        } catch {
            loadFailed = true
            errorMessage = "Your prompt library couldn’t be loaded. Try again before making changes."
        }
    }

    func deck(for scene: Situation, personalOnly: Bool = false) -> [ConversationPrompt] {
        document.deck(for: scene, personalOnly: personalOnly)
    }

    var hasPersonalPrompts: Bool {
        !loadFailed && document.scenes.values.contains { changes in
            changes.prompts.contains { $0.source == .yours && !changes.deletedIDs.contains($0.id) }
        }
    }

    @discardableResult
    func save(text: String, kind: PromptKind, in scene: Situation, replacing: ConversationPrompt? = nil) -> Bool {
        transact { try $0.save(text: text, kind: kind, in: scene, replacing: replacing) }
    }

    @discardableResult
    func add(_ prompts: [ConversationPrompt], in scene: Situation) -> Bool {
        transact { document in
            for prompt in prompts {
                try document.save(text: prompt.text, kind: prompt.kind, in: scene, source: .ai, hint: prompt.hint)
            }
        }
    }

    @discardableResult
    func delete(_ prompt: ConversationPrompt, in scene: Situation) -> Bool {
        transact { $0.delete(prompt, in: scene) }
    }

    private func transact(_ change: (inout PromptLibraryDocument) throws -> Void) -> Bool {
        guard !loadFailed else {
            errorMessage = "Your prompt library couldn’t be loaded. Try again before making changes."
            return false
        }
        do {
            var next = document
            try change(&next)
            try file.save(next)
            document = next
            errorMessage = nil
            return true
        } catch {
            errorMessage = (error as? LibraryError)?.localizedDescription
                ?? "Your changes couldn’t be saved. Your text is still here. Please try again."
            return false
        }
    }
}
