import Testing
@testable import ColorLensCore

@Test("Every catalog swatch agrees with its declared family and returns its own name")
func paletteRoundTrip() {
  for family in ColorNamer.Family.allCases {
    let refs = ColorNamer.palette[family] ?? []
    #expect(!refs.isEmpty)
    for ref in refs {
      let d = ColorNamer.describe(ref.color)
      #expect(d.basicName == family.rawValue && d.nearestCommonName == ref.name,
              "\(ref.color.hex) \(ref.name) -> \(d.basicName), \(d.nearestCommonName)")
    }
  }
}

@Test("Common UI colors independent of palette spelling")
func commonFamilies() throws {
  let groups = [
    "红色": "F44336 FF3B30 E53935 B71C1C 990000 DC2626 E11D48",
    "橙色": "FF9500 FF9800 FB923C F97316 FF7F00",
    "黄色": "FFCC00 FACC15 FDE047 FFEB00 FFE600",
    "绿色": "34C759 16A34A 22C55E 00AA00 006B3C 3CB371 556B2F 009688 32CD32",
    "蓝色": "007AFF 2196F3 0EA5E9 0A84FF 00008B 4169E1 22A7F3 1CBDFB",
    "紫色": "AF52DE 9333EA 7C3AED 8B5CF6 663399 9400D3",
    "粉色": "FF69B4 FFB6C1 FFC0CB FF99CC FF85AB",
    "棕色": "8B4513 D2691E 964B00 795548 A0522D C3B091 654321",
    "黑色": "000000 010203 100100 000010",
    "灰色": "404040 7F8081 999999 D3D3D3 E2E2E2",
    "白色": "FFFFFF FFFFF0 F0F8FF FFFDF9 F5F5F5"
  ]
  for (family, hexes) in groups {
    for hex in hexes.split(separator: " ") {
      let c = try #require(ColorValue(hex: String(hex)))
      let d = ColorNamer.describe(c)
      #expect(d.basicName == family, "\(hex) -> \(d.basicName), expected \(family)")
    }
  }
}

@Test("Every gray level stays achromatic and monotonically ordered")
func grayscale() {
  let order = ["黑色","灰色","白色"]
  var last = 0
  for i in 0...255 {
    let level = Double(i) / 255
    let d = ColorNamer.describe(ColorValue(red: level, green: level, blue: level))
    let index = order.firstIndex(of: d.basicName) ?? -1
    #expect(index >= last)
    #expect(!d.tone.contains("鲜艳"))
    last = index
  }
  #expect(last == 2)
}

@Test("Near-white and near-black pixels never claim vividness")
func extremes() {
  for r in 0...20 { for g in 0...20 { for b in 0...20 {
    for base in [0,235] {
      let c = ColorValue(red: Double(base+r)/255, green: Double(base+g)/255, blue: Double(base+b)/255)
      let d = ColorNamer.describe(c)
      if d.basicName != (base == 0 ? "黑色" : "白色") || d.tone.contains("鲜艳") {
        Issue.record("Unexpected extreme: \(c.hex) \(d)")
        return
      }
    }
  }}}
}

@Test("Single-pixel lines, gradients and hue boundaries are distinguished")
func edges() throws {
  let sky = try #require(ColorValue(hex: "22A7F3"))
  let white = try #require(ColorValue(hex: "FFFFFF"))
  let near = try #require(ColorValue(hex: "23A8F4"))
  var pixels = Array(repeating: sky, count: 81)
  pixels[0] = white
  pixels[39] = near
  pixels[41] = near
  #expect(SamplingHint.detect(pixels: pixels, dimension: 9) == nil)
  pixels[39] = white
  pixels[41] = white
  #expect(SamplingHint.detect(pixels: pixels, dimension: 9) == .edge)
  #expect(pixels[40] == sky)
  let side = try #require(ColorValue(hex: "00EEFF"))
  let center = try #require(ColorValue(hex: "00EFFF"))
  var border = Array(repeating: side, count: 9)
  border[4] = center
  #expect(SamplingHint.detect(pixels: border, dimension: 3) == .transition)
  #expect(SamplingHint.detect(pixels: [], dimension: 0) == nil)
  #expect(SamplingHint.detect(pixels: border, dimension: Int.max) == nil)
}

@Test("Fractional system colors and alpha do not split identical HEX values")
func equivalentHex() throws {
  let a = ColorValue(red: 0, green: 238.49/255, blue: 1, alpha: 0.99)
  let b = try #require(ColorValue(hex: "00EEFF"))
  #expect(a.hex == b.hex)
  #expect(ColorNamer.describe(a) == ColorNamer.describe(b))
  #expect(ColorSample(color: a).prepending(to: [ColorSample(color: b)]).count == 1)
}

@Test("Small RGB variations around familiar interface colors stay in family")
func neighbors() throws {
  for (hex, expected) in [("FF3B30","红色"),("FF9500","橙色"),("FFD700","黄色"),
                          ("34C759","绿色"),("007AFF","蓝色"),("AF52DE","紫色"),
                          ("FF69B4","粉色"),("8B4513","棕色"),("808080","灰色")] {
    let c = try #require(ColorValue(hex: hex))
    for x in -2...2 { for y in -2...2 { for z in -2...2 {
      let v = ColorValue(red: Double(c.red8+x)/255, green: Double(c.green8+y)/255, blue: Double(c.blue8+z)/255)
      if ColorNamer.describe(v).basicName != expected {
        Issue.record("Unexpected neighbor of \(hex): \(v.hex)")
        return
      }
    }}}
  }
}
