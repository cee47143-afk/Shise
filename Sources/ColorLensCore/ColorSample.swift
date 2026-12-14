import Foundation

public struct ColorSample: Codable, Hashable, Identifiable, Sendable {
  public let id: UUID
  public let color: ColorValue
  public let sampledAt: Date
  public let sourceApplication: String?

  public init(
    id: UUID = UUID(),
    color: ColorValue,
    sampledAt: Date = Date(),
    sourceApplication: String? = nil
  ) {
    self.id = id
    self.color = color.srgb8
    self.sampledAt = sampledAt
    self.sourceApplication = sourceApplication
  }

  public var description: ColorDescription {
    ColorNamer.describe(color)
  }
}

extension ColorSample {
  public func prepending(to history: [ColorSample]) -> [ColorSample] {
    var seen = Set<ColorValue>()
    return Array(([self] + history).filter { seen.insert($0.color.srgb8).inserted }.prefix(12))
  }
}

public enum CopyFormat: String, CaseIterable {
  case hex = "HEX", name = "中文名", rgb = "RGB", none = "不复制"
  public func value(for color: ColorValue) -> String? {
    switch self {
    case .hex: return color.hex
    case .name: return ColorNamer.describe(color).conversationalName
    case .rgb: return color.rgbText
    case .none: return nil
    }
  }
}

extension ColorValue {
  public func comparison(with previous: ColorValue) -> String {
    if hex == previous.hex { return "与上次色值相同" }
    let delta = srgb8.lab.lightness - previous.srgb8.lab.lightness
    let direction = abs(delta) < 2 ? "明度接近" : (delta > 0 ? "这次更亮" : "这次更暗")
    let before = ColorNamer.describe(previous).basicName
    let now = ColorNamer.describe(self).basicName
    return (before == now ? "同属" + now : before + " → " + now) + " · " + direction
  }
}
