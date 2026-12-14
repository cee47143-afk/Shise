import Testing
import Foundation
@testable import ColorLensCore

@Test("First use and click mode never query screen access, even on retry")
func noCaptureBeforeConsent() {
  for retry in [false, true] {
    var calls = 0
    let check = { calls += 1; return true }
    #expect(AccessRoute.next(mode: nil, verify: retry, check: check) == .welcome)
    #expect(AccessRoute.next(mode: .click, verify: retry, check: check) == .system)
    #expect(calls == 0)
  }
}

@Test("Live access preflight and explicit retry are separate")
func permissions() {
  #expect(AccessRoute.next(mode: .live, check: { false }) == .guide)
  #expect(AccessRoute.next(mode: .live, check: { true }) == .live)
  #expect(AccessRoute.next(mode: .live, verify: true, check: { false }) == .live)
}

@Test("Remember old and new choices across launches without touching history")
func persistedModes() throws {
  let suite = "ColorLens.tests." + UUID().uuidString
  let defaults = try #require(UserDefaults(suiteName: suite))
  defer { defaults.removePersistentDomain(forName: suite) }
  defaults.set("keep", forKey: "color-history-v1")
  #expect(PickupMode.load(from: defaults) == nil)
  defaults.set(true, forKey: "systemOnly")
  #expect(PickupMode.load(from: defaults) == .click)
  defaults.set(false, forKey: "systemOnly")
  #expect(PickupMode.load(from: defaults) == .live)
  for mode in [PickupMode.click, .live, .click] {
    mode.save(to: defaults)
    let reopened = try #require(UserDefaults(suiteName: suite))
    #expect(PickupMode.load(from: reopened) == mode)
    #expect(reopened.string(forKey: "color-history-v1") == "keep")
  }
}
