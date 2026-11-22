import Foundation

@main
struct LibraryChecks {
    @MainActor
    static func main() throws {
        let scene = SituationLibrary.all.first { $0.id == "network" }!
        let other = SituationLibrary.all.first { $0.id == "date" }!
        let base = PromptLibrary.deck(for: scene)
        let folder = FileManager.default.temporaryDirectory.appending(path: "culet-library-check-\(UUID())")
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = PromptLibraryFile(url: folder.appending(path: "library.json"))
        let store = PromptLibraryStore(file: file)
        precondition(!store.loadFailed && store.deck(for: scene) == base)

        precondition(!store.hasPersonalPrompts)
        precondition(store.deck(for: scene, personalOnly: true).isEmpty)

        let ownText = "What would you make if you had an entirely free weekend?"
        precondition(store.save(text: "  \(ownText)  ", kind: .explore, in: scene))
        let own = store.deck(for: scene).first { $0.text == ownText }!
        precondition(own.source == .yours && own.kind == .explore)
        precondition(!own.hint.isEmpty && own.hint.count <= 70)
        precondition(store.deck(for: other) == PromptLibrary.deck(for: other), "Each scene has an independent library")

        precondition(store.hasPersonalPrompts)
        precondition(store.deck(for: scene, personalOnly: true) == [own])
        precondition(store.deck(for: other, personalOnly: true).isEmpty)

        let restored = PromptLibraryStore(file: file)
        precondition(restored.deck(for: scene) == store.deck(for: scene))
        precondition(restored.save(text: "What keeps you curious?", kind: .open, in: scene, replacing: own))
        let edited = restored.deck(for: scene).first { $0.id == own.id }!
        precondition(edited.text == "What keeps you curious?" && edited.kind == .open)
        precondition(!restored.save(text: "  WHAT KEEPS YOU CURIOUS? ", kind: .open, in: scene))
        precondition(!restored.save(text: " ", kind: .open, in: scene))
        precondition(!restored.save(text: String(repeating: "x", count: 241), kind: .open, in: scene))

        let original = base[0]
        precondition(restored.save(text: "What do you hope to take away today?", kind: .explore, in: scene, replacing: original))
        precondition(restored.deck(for: scene).filter { $0.id == original.id }.count == 1)
        precondition(restored.delete(original, in: scene))
        precondition(!PromptLibraryStore(file: file).deck(for: scene).contains { $0.id == original.id }, "Deleted built-ins must not return after relaunch")
        precondition(PromptLibrary.deck(for: scene) == base, "Keep the compiled catalog intact")

        let generated = ConversationPrompt(id: "candidate", kind: .wrapUp, text: "Can we catch up at the next event?", hint: "Suggest another event.", source: .ai)
        let before = restored.deck(for: scene)
        precondition(!restored.add([generated, generated], in: scene))
        precondition(restored.deck(for: scene) == before, "Failed result selection must be atomic")
        precondition(restored.add([generated], in: scene))
        precondition(PromptLibraryStore(file: file).deck(for: scene).contains { $0.source == .ai && $0.text == generated.text })

        precondition(restored.deck(for: scene, personalOnly: true).allSatisfy { $0.source == .yours })
        precondition(!restored.deck(for: scene, personalOnly: true).contains { $0.text == generated.text })

        let frozen = restored.deck(for: scene)
        var state = PromptProgress(promptIndex: 0, kind: .open)
        state.displayedPrompt = frozen[0]
        for prompt in frozen { precondition(restored.delete(prompt, in: scene)) }
        precondition(!restored.hasPersonalPrompts)
        precondition(restored.deck(for: scene, personalOnly: true).isEmpty)
        precondition(restored.deck(for: scene).isEmpty, "An empty user library must not silently restore deleted prompts")
        precondition(frozen[0] == state.displayedPrompt, "Editing the library must not mutate a running session snapshot")
        let restoredState = try JSONDecoder().decode(PromptProgress.self, from: JSONEncoder().encode(state))
        precondition(restoredState == state)

        var document = PromptLibraryDocument()
        while document.deck(for: scene).count < 120 {
            try document.save(text: "Question \(document.deck(for: scene).count)?", kind: .open, in: scene)
        }
        do {
            try document.save(text: "One too many?", kind: .open, in: scene)
            preconditionFailure("Library cap must bound activity progress size")
        } catch LibraryError.libraryFull { }
        let largeDeck = document.deck(for: scene)
        var maximumState = PromptProgress(promptIndex: 0, kind: .open, seenIndices: Array(largeDeck.indices))
        maximumState.displayedPrompt = ConversationPrompt(id: String(repeating: "a", count: 90), kind: .open,
            text: String(repeating: "界", count: 240), hint: String(repeating: "界", count: 70), source: .yours)
        let payload = try JSONEncoder().encode(maximumState)
        precondition(payload.count < 4096, "The current prompt and bounded history must fit the activity payload")

        // Corrupt storage must never be silently overwritten with a fresh library.
        let broken = PromptLibraryFile(url: folder.appending(path: "broken.json"))
        try Data("invalid-json".utf8).write(to: broken.url)
        let damaged = PromptLibraryStore(file: broken)
        precondition(damaged.loadFailed)
        precondition(!damaged.save(text: "Keep the existing file", kind: .open, in: scene))
        let retained = try Data(contentsOf: broken.url)
        precondition(retained == Data("invalid-json".utf8))
        print("Passed: per-scene JSON persistence, add/edit/delete, stage tags, duplicate and length validation, atomic AI selection, empty library, frozen snapshot, corruption protection, activity payload budget.")
    }
}
