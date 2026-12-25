import Foundation

/// Tags as people type them: "work, #Ideas home".
public enum Tags {
    public static let maxLength = 24
    public static let maxCount = 8

    /// Splits a tag list on commas and spaces and keeps the valid tags,
    /// in the order given, without duplicates.
    public static func parse(_ text: String) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for raw in text.split(whereSeparator: { $0 == "," || $0.isWhitespace }) {
            guard let tag = normalize(raw), seen.insert(tag).inserted else { continue }
            result.append(tag)
            if result.count == maxCount { break }
        }
        return result
    }

    /// Lowercases a single tag and drops leading "#" signs. Returns nil when
    /// the tag is empty, too long, or has characters other than ASCII
    /// letters, digits and inner hyphens.
    public static func normalize<S: StringProtocol>(_ raw: S) -> String? {
        var tag = raw.trimmingCharacters(in: .whitespaces).lowercased()
        while tag.hasPrefix("#") {
            tag.removeFirst()
        }
        guard !tag.isEmpty, tag.count <= maxLength,
              tag.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }),
              tag.first != "-", tag.last != "-"
        else { return nil }
        return tag
    }
}
