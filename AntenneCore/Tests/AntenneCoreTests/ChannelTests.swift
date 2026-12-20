import Foundation
import Testing
@testable import AntenneCore

struct ChannelTests {
    @Test func recognisesEventOnlyChannels() {
        func eventOnly(_ name: String) -> Bool {
            Channel(name: name, url: URL(string: "http://a.example/1.ts")!).isEventOnly
        }
        #expect(eventOnly("FR| DISNEY+ EVENTS 03 [EVENT ONLY]"))
        #expect(eventOnly("UK: Sky Sports PPV 4 (Events Only)"))
        #expect(eventOnly("US| NFL 12 event-only"))
        #expect(!eventOnly("FR| TF1 HD"))
        #expect(!eventOnly("✦●✦ DISNEY+ EVENTS ✦●✦"))
        #expect(!eventOnly("Prevention Only TV"))
    }
}
