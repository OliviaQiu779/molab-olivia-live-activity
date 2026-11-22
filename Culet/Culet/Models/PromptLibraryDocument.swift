import Foundation

enum PromptContent {
    static let maximumLength = 240
    static func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func key(_ text: String) -> String {
        clean(text).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
    static func hint(for text: String) -> String {
        // A short excerpt preserves the author's subject without inventing a new question.
        let words = clean(text).split(whereSeparator: \.isWhitespace)
        return String(words.prefix(7).joined(separator: " ").prefix(67)) + (words.count > 7 ? "…" : "")
    }
}

struct PromptLibraryDocument: Codable {
    struct SceneChanges: Codable {
        var prompts: [ConversationPrompt] = []
        var deletedIDs: Set<String> = []
    }
    var scenes: [String: SceneChanges] = [:]

    func deck(for situation: Situation, personalOnly: Bool = false) -> [ConversationPrompt] {
        let base = PromptLibrary.deck(for: situation)
        guard let changes = scenes[situation.id] else { return personalOnly ? [] : base }
        let replacements = Dictionary(changes.prompts.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let baseIDs = Set(base.map(\.id))
        let result = base.map { replacements[$0.id] ?? $0 } + changes.prompts.filter { !baseIDs.contains($0.id) }
        // Stable stage ordering, with a single continuous list in the UI.
        return PromptKind.allCases.flatMap { stage in
            result.filter { $0.kind == stage && !changes.deletedIDs.contains($0.id) && (!personalOnly || $0.source == .yours) }
        }
    }

    @discardableResult
    mutating func save(text: String, kind: PromptKind, in scene: Situation,
                       replacing existing: ConversationPrompt? = nil, source: PromptSource = .yours,
                       hint: String? = nil) throws -> ConversationPrompt {
        let text = PromptContent.clean(text)
        guard !text.isEmpty, text.count <= PromptContent.maximumLength else { throw LibraryError.invalidPrompt }
        let current = deck(for: scene)
        guard current.count < 120 || existing != nil else { throw LibraryError.libraryFull }
        guard !current.contains(where: { $0.id != existing?.id && PromptContent.key($0.text) == PromptContent.key(text) }) else {
            throw LibraryError.duplicatePrompt
        }
        let prompt = ConversationPrompt(id: existing?.id ?? "\(scene.id)-user-\(UUID().uuidString)",
                                        kind: kind, text: text,
                                        hint: hint.map { String(PromptContent.clean($0).prefix(70)) }
                                            .flatMap { $0.isEmpty ? nil : $0 } ?? PromptContent.hint(for: text),
                                        source: source)
        var changes = scenes[scene.id] ?? SceneChanges()
        changes.prompts.removeAll { $0.id == prompt.id }
        changes.prompts.append(prompt)
        changes.deletedIDs.remove(prompt.id)
        scenes[scene.id] = changes
        return prompt
    }

    mutating func delete(_ prompt: ConversationPrompt, in scene: Situation) {
        var changes = scenes[scene.id] ?? SceneChanges()
        changes.prompts.removeAll { $0.id == prompt.id }
        changes.deletedIDs.insert(prompt.id)
        scenes[scene.id] = changes
    }
}

enum LibraryError: LocalizedError {
    case invalidPrompt, duplicatePrompt, libraryFull, emptyDeck
    var errorDescription: String? {
        switch self {
        case .invalidPrompt: "Write a prompt between 1 and 240 characters."
        case .duplicatePrompt: "This prompt is already in this occasion’s library."
        case .libraryFull: "This occasion has 120 prompts. Remove one before adding more."
        case .emptyDeck: "Add a prompt to this occasion before starting a session."
        }
    }
}

struct PromptLibraryFile {
    let url: URL
    static let current = PromptLibraryFile(url: URL.applicationSupportDirectory.appending(path: "prompt-library.json"))

    func load() throws -> PromptLibraryDocument {
        guard FileManager.default.fileExists(atPath: url.path) else { return PromptLibraryDocument() }
        return try JSONDecoder().decode(PromptLibraryDocument.self, from: Data(contentsOf: url))
    }

    func save(_ document: PromptLibraryDocument) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(document).write(to: url, options: .atomic)
    }
}
