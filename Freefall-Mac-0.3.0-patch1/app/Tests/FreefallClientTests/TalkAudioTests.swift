import Foundation
import Testing
@testable import FreefallClient

@Test func tokensProtectAgainstOutOfOrderErrorsAndStaleTranscripts() throws {
    let buffer = TalkAudio(maxBytes: 16)
    buffer.begin(keeping: true)
    buffer.keep(Data([1, 2]))
    let a = try #require(buffer.end())
    buffer.begin(keeping: true)
    buffer.keep(Data([3, 4]))
    #expect(buffer.take(a) == nil)
    let b = try #require(buffer.end())
    #expect(buffer.take(nil) == nil)
    #expect(buffer.take(a) == nil)
    buffer.discard(a)
    #expect(buffer.take(b)?.0 == Data([3, 4]))
    #expect(buffer.take(b) == nil)
    buffer.discard()
    #expect(!buffer.isCurrent(b))
}

@Test func overflowAndBusyDropTheRecording() throws {
    let buffer = TalkAudio(maxBytes: 2)
    buffer.begin(keeping: true)
    buffer.keep(Data([1, 2]))
    buffer.keep(Data([3]))
    #expect(buffer.take(buffer.end()) == nil)
    buffer.begin(keeping: true)
    buffer.keep(Data([4, 5]))
    let b = try #require(buffer.end())
    buffer.discard(b)
    #expect(buffer.take(b) == nil)
}
