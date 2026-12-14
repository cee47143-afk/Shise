import Foundation

public struct ColorDescription: Codable, Hashable, Sendable {
  public let conversationalName: String
  public let nearestCommonName: String
  public let basicName: String
  public let tone: String

  public init(
    conversationalName: String,
    nearestCommonName: String,
    basicName: String,
    tone: String
  ) {
    self.conversationalName = conversationalName
    self.nearestCommonName = nearestCommonName
    self.basicName = basicName
    self.tone = tone
  }
}

public enum ColorNamer {
  enum Family: String, CaseIterable {
    case black = "黑色", gray = "灰色", white = "白色"
    case red = "红色", orange = "橙色", yellow = "黄色", green = "绿色"
    case blue = "蓝色", purple = "紫色", pink = "粉色", brown = "棕色"
  }

  struct Swatch {
    let name: String
    let color: ColorValue
    let lab: LabColor

    init(_ name: String, _ hex: String) {
      guard let c = ColorValue(hex: hex) else { preconditionFailure("Invalid reference: " + hex) }
      self.name = name
      color = c
      lab = c.lab
    }
  }

  // A reference has one explicit parent family. Its spelling never determines
  // the classification. Cache conversion to Lab outside the live sampling loop.
  static let palette: [Family: [Swatch]] = [
    .black: [.init("黑色","000000"), .init("炭黑色","181818")],
    .white: [.init("白色","FFFFFF"), .init("米白色","F5F1E8"), .init("象牙白","FFFFF0"),
             .init("冷白色","F0F8FF"), .init("暖白色","FFF1F0"), .init("灰白色","EEEEEE")],
    .gray: [.init("炭灰色","292929"), .init("深灰色","404040"), .init("石板灰","606060"),
            .init("灰色","808080"), .init("银灰色","A9A9A9"), .init("浅灰色","D3D3D3"),
            .init("淡灰色","E6E6E6")],
    .red: [.init("正红色","E60012"), .init("正红色","FF0000"), .init("深红色","8B0000"),
           .init("酒红色","800020"), .init("砖红色","B55239"), .init("珊瑚红","FF6F61"),
           .init("玫红色","E91E63"), .init("偏橙的红色","FF4500"), .init("暗红色","43080C"),
           .init("绯红色","DC143C"), .init("灰红色","996666")],
    .orange: [.init("橙色","F58220"), .init("橙色","FFA500"), .init("红橙色","FF6600"),
              .init("浅橙色","FFB347"), .init("杏橙色","FFDAB9"), .init("淡橙色","FFE6D5"),
              .init("深橙色","D96500")],
    .yellow: [.init("金黄色","FFD700"), .init("金黄色","FFC107"), .init("黄色","FFEB3B"),
              .init("黄色","FFFF00"), .init("柠檬黄","FFF44F"), .init("米黄色","F5E6A8"),
              .init("淡黄色","F5F5DC"), .init("深黄色","BB9900"), .init("偏绿的黄色","DFFF00")],
    .green: [.init("橄榄绿","808000"), .init("黄绿色","9ACD32"), .init("草绿色","66BB55"),
             .init("绿色","159447"), .init("亮绿色","00FF00"), .init("深绿色","006400"),
             .init("墨绿色","0B3D2E"), .init("薄荷绿","98E2C6"), .init("偏蓝的绿色","20B2AA"),
             .init("蓝绿色","00B8B8"), .init("亮蓝绿色","00FFFF"), .init("深蓝绿色","008080"),
             .init("浅绿色","B2EEA2"), .init("淡绿色","E2FFDF"), .init("灰绿色","77917C"),
             .init("深灰绿色","2F4F4F"), .init("浅蓝绿色","C5F4ED")],
    .blue: [.init("湖蓝色","30C5D2"), .init("天蓝色","78C8E8"), .init("天蓝色","29B6F6"),
            .init("浅蓝色","ADD8E6"), .init("淡蓝色","D6EDFF"), .init("蓝色","1677FF"),
            .init("蓝色","0000FF"), .init("宝蓝色","1E50A2"), .init("深蓝色","003A8C"),
            .init("藏蓝色","14213D"), .init("雾霾蓝","6E8CA0"), .init("海军蓝","000080"),
            .init("深湖蓝色","03657B"), .init("灰蓝色","797CA0"), .init("浅灰蓝色","B2C2D6")],
    .purple: [.init("蓝紫色","6554C0"), .init("紫色","7E3F98"), .init("紫色","800080"),
              .init("深紫色","4B1F6F"), .init("浅紫色","C8A2C8"), .init("粉紫色","D8A0D0"),
              .init("亮紫色","AB36FF"), .init("亮红紫色","FF00FF"), .init("淡紫色","E4D6FF"),
              .init("灰紫色","816E87"), .init("红紫色","A31F7A")],
    .pink: [.init("浅粉色","FFC0CB"), .init("亮粉色","FF69B4"), .init("桃粉色","FF88AE"),
            .init("淡粉色","FFDDE6"), .init("玫粉色","FF1493"), .init("灰粉色","C3909C"),
            .init("珊瑚粉","FFA59C")],
    .brown: [.init("棕色","8B5A2B"), .init("咖啡色","6F4E37"), .init("焦糖色","A66A2C"),
             .init("沙色","C2B280"), .init("卡其色","C3B091"), .init("红棕色","A52A2A"),
             .init("深棕色","442811"), .init("浅棕色","D2A575"), .init("灰棕色","8A7770"),
             .init("黄棕色","956A12"), .init("浅卡其色","DAC9AB")],
  ]

  public static func describe(_ input: ColorValue) -> ColorDescription {
    // System color panels can send fractional components. Describe exactly
    // the 8-bit color the user sees in HEX, across preview, history and copy.
    let c = input.srgb8
    let hsl = c.hsl
    let lab = c.lab
    let hi = max(c.red8, c.green8, c.blue8)
    let lo = min(c.red8, c.green8, c.blue8)
    let spread = hi - lo
    let chroma = hypot(lab.a, lab.b)
    let l = hsl.lightness
    let h = (hsl.hue * 1e8).rounded() / 1e8
    let s = hsl.saturation
    let family: Family
    let spoken: String
    let tone: String
    // HSL saturation alone can reach 100% for almost white or black pixels.
    let neutral = hi <= 20 || lo >= 235 || spread <= 12 || chroma < 5.0
      || (spread <= 20 && (l < 0.12 || l > 0.91))
    if neutral {
      switch l {
      case ..<0.125:
        family = .black
        spoken = l < 0.055 ? "黑色" : "接近黑色"
        tone = "很深"
      case 0.915...:
        family = .white
        spoken = l > 0.975 ? "白色" : "接近白色"
        tone = "很浅"
      default:
        family = .gray
        spoken = l < 0.34 ? "深灰色" : (l >= 0.62 ? "浅灰色" : "灰色")
        tone = l < 0.34 ? "偏深" : (l >= 0.62 ? "偏浅" : "中等明度")
      }
    } else {
      let (category, bias) = classify(h: h, s: s, l: l, peak: hi)
      family = category
      let depth: String
      switch l {
      case ..<0.20: depth = "极深"
      case ..<0.34: depth = "深"
      case 0.86...: depth = "极浅"
      case 0.72...: depth = "浅"
      default: depth = ""
      }
      let muted = s < 0.30 || (spread < 40 && l > 0.18 && l < 0.82)
      let vivid = !muted && s > 0.82 && spread >= 105 && chroma >= 25
      let adjective = muted ? "偏灰的" : (vivid && depth.isEmpty ? "鲜艳的" : "")
      spoken = adjective + depth + family.rawValue
      var parts = [String]()
      if let bias { parts.append("偏" + bias) }
      if !depth.isEmpty { parts.append(depth) }
      if muted { parts.append("柔和") }
      else if vivid && depth.isEmpty { parts.append("鲜艳") }
      else if parts.isEmpty { parts.append("适中") }
      tone = parts.joined(separator: "、")
    }

    let reference = closest(to: lab, in: family)
    return ColorDescription(conversationalName: spoken, nearestCommonName: reference,
                            basicName: family.rawValue, tone: tone)
  }

  // Everyday Chinese naming choices. Keep hue direction independent of
  // saturation. Value and chroma matter for brown, olive and pink.
  private static func classify(h: Double, s: Double, l: Double, peak: Int) -> (Family, String?) {
    let rosy = h >= 319 || h < 12
    let brightPink = (319..<345).contains(h) && l >= 0.53 && peak >= 237
    let softPink = h >= 330 && l >= 0.64 && s >= 0.22
    if rosy && (l >= 0.71 || brightPink || softPink) {
      return (.pink, h >= 319 && h < 331 ? "紫" : "红")
    }
    if (h < 12 || h >= 355) && l < 0.46 && s >= 0.31 && s < 0.64 {
      return (.brown, "红")
    }
    if (14..<48).contains(h) {
      // Saturated oranges remain orange farther into shadow than muted ochres.
      let brownCeiling = min(0.82, 0.40 + (1 - s) * 0.62)
      if l < brownCeiling {
        return (.brown, h < 22 ? "红" : (h >= 40 ? "黄" : nil))
      }
    }
    if (48..<78).contains(h) && l < min(0.40, 0.30 + (h - 48) * 0.012) { return (.green, "黄") }
    switch h {
    case 0..<12, 345...360: return (.red, nil)
    case 12..<18: return (.red, "橙")
    case 18..<38: return (.orange, "红")
    case 38..<45: return (.orange, "黄")
    case 45..<52: return (.yellow, "橙")
    case 52..<65: return (.yellow, nil)
    case 65..<78: return (.yellow, "绿")
    case 78..<105: return (.green, "黄")
    case 105..<155: return (.green, nil)
    case 155..<184: return (.green, "蓝")
    case 184..<210: return (.blue, "绿")
    case 210..<242: return (.blue, nil)
    case 242..<248: return (.blue, "紫")
    case 248..<278: return (.purple, "蓝")
    case 278..<318: return (.purple, nil)
    case 318..<332: return (.purple, "红")
    default: return (.red, "紫")
    }
  }

  private static func closest(to target: LabColor, in family: Family) -> String {
    guard let choices = palette[family] else { return family.rawValue }
    var best = Double.infinity
    var name = family.rawValue
    for swatch in choices {
      let dl = target.lightness - swatch.lab.lightness
      let da = target.a - swatch.lab.a
      let db = target.b - swatch.lab.b
      let distance = 1.8 * dl * dl + da * da + db * db
      if distance < best { best = distance; name = swatch.name }
    }
    return name
  }
}
