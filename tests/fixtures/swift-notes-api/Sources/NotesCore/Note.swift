public struct Note: Codable, Equatable, Sendable {
    public var id: Int
    public var title: String
    public var body: String
    public var tags: [String]
    public var isPinned: Bool
    public var revision: Int

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case body
        case tags
        case isPinned = "pinned"
        case revision
    }

    public init(id: Int, title: String, body: String, tags: [String] = [], isPinned: Bool = false, revision: Int = 1) {
        self.id = id
        self.title = title
        self.body = body
        self.tags = tags
        self.isPinned = isPinned
        self.revision = revision
    }
}
