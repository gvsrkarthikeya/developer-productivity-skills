import Foundation

public enum SettingsError: Error, Equatable {
    case missingAPIKey
    case invalidPort(Int)
}

public struct Settings: Decodable, Sendable {
    public var host: String
    public var port: Int
    public var apiKey: String
    public var dataFile: String?

    enum CodingKeys: String, CodingKey {
        case host
        case port
        case apiKey = "api_key"
        case dataFile = "data_file"
    }

    public init(host: String = "127.0.0.1", port: Int = 8087, apiKey: String, dataFile: String? = nil) {
        self.host = host
        self.port = port
        self.apiKey = apiKey
        self.dataFile = dataFile
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        host = try values.decodeIfPresent(String.self, forKey: .host) ?? "127.0.0.1"
        port = try values.decodeIfPresent(Int.self, forKey: .port) ?? 8087
        apiKey = try values.decodeIfPresent(String.self, forKey: .apiKey) ?? ""
        dataFile = try values.decodeIfPresent(String.self, forKey: .dataFile)
        guard !apiKey.isEmpty else { throw SettingsError.missingAPIKey }
        guard (1...65535).contains(port) else { throw SettingsError.invalidPort(port) }
    }

    public static func load(path: String) throws -> Settings {
        try JSONDecoder().decode(Settings.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
    }
}
