import Foundation
import Testing
@testable import FanqieCore

struct EventLoggerTests {
    @Test func appendsStructuredPlainTextEvents() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let logger = try EventLogger(directoryURL: directory)
        let date = Date(timeIntervalSince1970: 0)

        try logger.log(
            "timer_started",
            fields: ["source": "keyboard", "note": "line 1\nline 2"],
            at: date
        )

        let contents = try String(contentsOf: logger.fileURL, encoding: .utf8)
        #expect(contents.contains("event=\"timer_started\""))
        #expect(contents.contains("source=\"keyboard\""))
        #expect(contents.contains("note=\"line 1\\nline 2\""))
        #expect(contents.filter { $0 == "\n" }.count == 1)
    }
}
