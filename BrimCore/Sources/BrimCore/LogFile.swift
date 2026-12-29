import Foundation

public struct LogFile: Sendable {
    public let url: URL
    public init(url: URL) { self.url = url }

    /// A missing file is an empty log. A read failure throws, so the caller never saves over data
    /// it could not see. Damaged content is moved aside, not deleted.
    public func load() throws -> LogData {
        guard FileManager.default.fileExists(atPath: url.path) else { return LogData() }
        let bytes = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(LogData.self, from: bytes)
        } catch {
            let aside = url.deletingLastPathComponent()
                .appending(path: "log-damaged-\(Int(Date().timeIntervalSince1970)).json")
            try FileManager.default.moveItem(at: url, to: aside)
            return LogData()
        }
    }

    public func save(_ data: LogData) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var options: Data.WritingOptions = [.atomic]
        #if os(iOS)
        options.insert(.completeFileProtectionUntilFirstUserAuthentication)
        #endif
        try JSONEncoder().encode(data).write(to: url, options: options)
    }
}
