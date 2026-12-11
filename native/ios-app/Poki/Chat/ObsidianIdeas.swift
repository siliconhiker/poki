import Foundation
import PokiCore
import UIKit

/// save_idea: the owner says an idea out loud (or types it) and Poki appends one line to the
/// ideas inbox in their Obsidian vault through Obsidian's own URL scheme (`obsidian://new`
/// with `append=true`). Poki never reads the vault, so the answer says the idea was handed to
/// Obsidian, not that it was saved. Opening the URL brings Obsidian to the front.
enum ObsidianIdeas {
    static let name = "save_idea"
    static let vault = "ob-career"
    /// Vault-relative note path without `.md`; Obsidian creates it on the first append.
    static let file = "002-notes/007 ideas/灵感收件箱"
    static let maxTags = 3

    static let spec = ToolSpec(
        name: name,
        description: "Append an idea the owner just said to the ideas inbox in their Obsidian vault (\(vault), \(file).md), with the date and time and up to \(maxTags) short tags. Call it directly when the owner wants to note, jot down or remember an idea (记一下, 记个灵感, 存个想法, note this idea): no look, do or find_app first. idea: the idea in the owner's own words and language, cleaned of filler words, never summarized away. tags: 1 to \(maxTags) short topic words in the owner's language, without #. Obsidian comes to the front when it is sent; Poki must be in front to send it.",
        schema: [
            "type": "object",
            "properties": [
                "idea": ["type": "string"],
                "tags": ["type": "array", "items": ["type": "string"], "maxItems": maxTags],
            ],
            "required": ["idea"],
            "additionalProperties": false,
        ])

    /// Voice and chat tool definitions in the Realtime function format.
    static var voiceDefinition: [String: Any] {
        ["type": "function", "name": name, "description": spec.description, "parameters": spec.schema]
    }

    /// One self-contained Markdown line: `- 2026-12-11 11:20 idea #idea/tag`.
    static func entry(idea: String, tags: [String], date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let text = idea.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }.joined(separator: " ")
        let cleaned = tags.map(tag).filter { !$0.isEmpty }
        var seen = Set<String>()
        let unique = cleaned.filter { seen.insert($0).inserted }.prefix(maxTags)
        let tagText = unique.isEmpty ? "#idea" : unique.map { "#idea/\($0)" }.joined(separator: " ")
        return "- \(formatter.string(from: date)) \(text) \(tagText)"
    }

    /// A tag Obsidian accepts: no `#`, spaces become `-`, only letters, digits, `-`, `_` and `/`.
    static func tag(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        let dashed = trimmed.split(whereSeparator: \.isWhitespace).joined(separator: "-")
        let kept = dashed.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || "-_/".unicodeScalars.contains($0) }
        return String(kept).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    /// `obsidian://new?vault=…&file=…&content=…&append=true&silent=true`. Obsidian puts the line
    /// break between entries itself, so the content carries none.
    static func url(for entry: String) -> URL? {
        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        func encode(_ value: String) -> String { value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? "" }
        return URL(string: "obsidian://new?vault=\(encode(vault))&file=\(encode(file))&content=\(encode(entry))&append=true&silent=true")
    }

    @MainActor static func perform(arguments: String, now: Date = Date()) async -> PokiCore.ToolAnswer {
        let args = (try? JSONSerialization.jsonObject(with: Data(arguments.utf8))) as? [String: Any] ?? [:]
        guard let idea = (args["idea"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !idea.isEmpty else {
            return PokiCore.ToolAnswer(text: "Give the idea to save.", jpeg: nil, isError: true)
        }
        let line = entry(idea: idea, tags: args["tags"] as? [String] ?? [], date: now)
        guard let url = url(for: line) else {
            return PokiCore.ToolAnswer(text: "Could not build the Obsidian link.", jpeg: nil, isError: true)
        }
        guard UIApplication.shared.applicationState == .active else {
            return PokiCore.ToolAnswer(text: "Poki is not in front, so it cannot hand the idea to Obsidian. Ask the owner to open Poki and say it again.", jpeg: nil, isError: true)
        }
        guard await UIApplication.shared.open(url) else {
            return PokiCore.ToolAnswer(text: "Obsidian did not open. It may not be installed, or the vault \(vault) is not on this iPhone.", jpeg: nil, isError: true)
        }
        return PokiCore.ToolAnswer(text: "Sent to Obsidian (\(vault), \(file).md): \(line)\nObsidian is now in front; Poki cannot read the vault to confirm the note.", jpeg: nil, isError: false)
    }
}
