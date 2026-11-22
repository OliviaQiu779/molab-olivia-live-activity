import Foundation

/// Intent execution uses the app container. The widget receives only the current
/// prompt in ContentState; the complete, immutable session deck stays on disk.
enum SessionPromptDeck {
    private static func file(_ sessionID: String) -> URL? {
        guard UUID(uuidString: sessionID) != nil else { return nil }
        return URL.applicationSupportDirectory.appending(path: "SessionPrompts", directoryHint: .isDirectory)
            .appending(path: "\(sessionID).json")
    }

    static func save(_ deck: [ConversationPrompt], sessionID: String) throws {
        guard let url = file(sessionID) else { throw CocoaError(.fileWriteInvalidFileName) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(deck).write(to: url, options: .atomic)
    }

    static func load(sessionID: String) -> [ConversationPrompt]? {
        guard let url = file(sessionID), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([ConversationPrompt].self, from: data)
    }

    static func remove(sessionID: String) {
        if let url = file(sessionID) { try? FileManager.default.removeItem(at: url) }
    }
}
