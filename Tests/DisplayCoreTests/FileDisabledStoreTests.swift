import Foundation
import Testing
@testable import DisplayCore

@Suite struct FileDisabledStoreTests {
    func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("disabled.json")
    }

    @Test func missingFileLoadsEmpty() {
        #expect(FileDisabledStore(url: tempURL()).load().isEmpty)
    }

    @Test func savedDisplaysSurviveANewInstance() {
        let url = tempURL()
        FileDisabledStore(url: url).save([extOff])
        #expect(FileDisabledStore(url: url).load() == [extOff])
    }

    @Test func corruptFileLoadsEmpty() throws {
        let url = tempURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        #expect(FileDisabledStore(url: url).load().isEmpty)
    }
}
