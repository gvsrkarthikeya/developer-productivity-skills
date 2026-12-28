import Foundation

/// Short one-line previews of a note's text for lists and search results.
public enum Excerpt {
    /// Joins the non-blank lines with single spaces and cuts the result to at
    /// most `limit` characters, at the last space when there is one, adding "…".
    public static func make(_ text: String, limit: Int = 80) -> String {
        guard limit > 0 else { return "" }
        let flat = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard flat.count > limit else { return flat }
        let cut = flat.prefix(limit)
        if let space = cut.lastIndex(of: " "), space > cut.startIndex {
            return cut[..<space] + "…"
        }
        return cut + "…"
    }
}
