import Foundation

public enum PickupMode: String, CaseIterable, Sendable {
  case live = "实时取色"
  case click = "单击取色"

  // Versions through 1.7.1 wrote systemOnly only after an explicit choice
  // or a successful live sample. Missing is deliberately distinct from false.
  public static func load(from defaults: UserDefaults) -> Self? {
    guard let click = defaults.object(forKey: "systemOnly") as? Bool else { return nil }
    return click ? .click : .live
  }

  public func save(to defaults: UserDefaults) {
    defaults.set(self == .click, forKey: "systemOnly")
  }
}

public enum AccessRoute: Equatable {
  case welcome, system, guide, live

  // Only the live path may query the OS. Verification is a separate,
  // explicit request in the live setup window.
  public static func next(mode: PickupMode?, verify: Bool = false,
                          check: () -> Bool) -> Self {
    switch mode {
    case nil: return .welcome
    case .click: return .system
    case .live: return verify || check() ? .live : .guide
    }
  }
}
