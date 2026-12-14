import ColorLensCore
import Foundation

final class HistoryStore {
  private let defaults: UserDefaults
  private let key = "color-history-v1"
  private let maximumCount: Int

  init(defaults: UserDefaults = .standard, maximumCount: Int = 12) {
    self.defaults = defaults
    self.maximumCount = maximumCount
  }

  func load() -> [ColorSample] {
    guard let data = defaults.data(forKey: key),
      let samples = try? JSONDecoder().decode([ColorSample].self, from: data)
    else {
      return []
    }
    var seen = Set<ColorValue>()
    return Array(samples.filter { seen.insert($0.color.srgb8).inserted }.prefix(maximumCount))
      .map { ColorSample(id: $0.id, color: $0.color, sampledAt: $0.sampledAt, sourceApplication: $0.sourceApplication) }
  }

  func save(_ samples: [ColorSample]) {
    guard let data = try? JSONEncoder().encode(Array(samples.prefix(maximumCount))) else {
      return
    }
    defaults.set(data, forKey: key)
  }
}
