import XCTest
@testable import FritzTVKit

final class AudioProgressTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000)

    func testNoAudioBeforeFirstBuffer() {
        var progress = AudioProgress(startedAt: start)
        progress.update(time: 0, playedBuffers: 0, now: start + 5)
        XCTAssertFalse(progress.hasAudio)
        XCTAssertEqual(progress.stalledSeconds(now: start + 5), 5)
    }

    /// libVLC meldet bei DVB-Radio die Zeit 0, obwohl Ton läuft.
    func testPlayedBuffersCountWhileTimeStaysZero() {
        var progress = AudioProgress(startedAt: start)
        for second in 1...60 {
            progress.update(time: 0, playedBuffers: second * 45, now: start + Double(second))
        }
        XCTAssertTrue(progress.hasAudio)
        XCTAssertEqual(progress.stalledSeconds(now: start + 60), 0)
    }

    func testStallIsMeasuredFromLastPlayedBuffer() {
        var progress = AudioProgress(startedAt: start)
        progress.update(time: 0, playedBuffers: 100, now: start + 4)
        progress.update(time: 0, playedBuffers: 100, now: start + 13)
        XCTAssertEqual(progress.stalledSeconds(now: start + 13), 9)
    }

    func testRunningTimeAloneCountsAsProgress() {
        var progress = AudioProgress(startedAt: start)
        progress.update(time: 500, playedBuffers: 0, now: start + 3)
        XCTAssertTrue(progress.hasAudio)
        XCTAssertEqual(progress.stalledSeconds(now: start + 4), 1)
    }
}
