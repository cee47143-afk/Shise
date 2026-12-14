import Testing
@testable import ColorLensCore

@Test("History keeps newest source and twelve unique colors")
func distinctHistory() {
  let samples = (0...14).map { ColorSample(color: ColorValue(red: Double($0)/16, green: 0, blue: 0)) }
  let latest = ColorSample(color: samples[3].color, sourceApplication: "Preview")
  let result = latest.prepending(to: samples + samples)
  #expect(result.first == latest)
  #expect(result.count == 12)
  #expect(Set(result.map(\.color)).count == 12)
}

@Test("Copy selections preserve clipboard when disabled")
func formats() throws {
  let red = try #require(ColorValue(hex: "#f00"))
  #expect(CopyFormat.none.value(for: red) == nil)
  #expect(CopyFormat.hex.value(for: red) == "#FF0000")
  #expect(CopyFormat.name.value(for: red) == "鲜艳的红色")
  #expect(CopyFormat.rgb.value(for: red) == "rgb(255, 0, 0)")
}

@Test("Comparisons keep direction and distinguish same family")
func compare() throws {
  let a = try #require(ColorValue(hex: "#f00"))
  let b = try #require(ColorValue(hex: "#0f0"))
  let c = try #require(ColorValue(hex: "#800000"))
  #expect(b.comparison(with: a) == "红色 → 绿色 · 这次更亮")
  #expect(c.comparison(with: a) == "同属红色 · 这次更暗")
  #expect(a.comparison(with: a) == "与上次色值相同")
}

@Test("Sky blue and light blue stay blue")
func sky() throws {
  for hex in ["78C8E8","ADD8E6","87CEEB"] {
    let c = try #require(ColorValue(hex: hex))
    #expect(ColorNamer.describe(c).basicName == "蓝色")
  }
  #expect(ColorValue(hex: "+12345") == nil)
}
