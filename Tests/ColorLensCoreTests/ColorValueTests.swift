import Testing

@testable import ColorLensCore

@Test("HEX parsing and formatting")
func hexParsingAndFormatting() {
  #expect(ColorValue(hex: "#1677FF")?.hex == "#1677FF")
  #expect(ColorValue(hex: "abc")?.hex == "#AABBCC")
  #expect(ColorValue(hex: "#not-a-color") == nil)
}

@Test("RGB and HSL formatting")
func rgbAndHSLFormatting() throws {
  let red = try #require(ColorValue(hex: "#FF0000"))
  #expect(red.rgbText == "rgb(255, 0, 0)")
  #expect(red.hslText == "hsl(0°, 100%, 50%)")
}

@Test("Known colors use everyday Chinese names")
func knownColorDescriptionsUseEverydayNames() throws {
  let black = try #require(ColorValue(hex: "#000000"))
  let blue = try #require(ColorValue(hex: "#1677FF"))
  let mutedBlue = try #require(ColorValue(hex: "#6E8090"))
  let coffeeBrown = try #require(ColorValue(hex: "#6F4E37"))
  let olive = try #require(ColorValue(hex: "#808000"))
  let cyan = try #require(ColorValue(hex: "#00B8B8"))
  let yellowGreen = try #require(ColorValue(hex: "#9ACD32"))
  let warmRed = try #require(ColorValue(hex: "#FF4500"))
  let trueOrange = try #require(ColorValue(hex: "#F58220"))
  let greenLeaningLightBlue = try #require(ColorValue(hex: "#99D4FF"))

  #expect(ColorNamer.describe(black).conversationalName == "黑色")
  #expect(ColorNamer.describe(blue).conversationalName == "鲜艳的蓝色")
  #expect(ColorNamer.describe(mutedBlue).conversationalName.contains("偏灰"))
  #expect(ColorNamer.describe(coffeeBrown).conversationalName.contains("棕色"))
  #expect(ColorNamer.describe(olive).conversationalName == "深绿色")
  #expect(ColorNamer.describe(olive).tone.contains("偏黄"))
  #expect(ColorNamer.describe(cyan).conversationalName == "鲜艳的绿色")
  #expect(ColorNamer.describe(cyan).basicName == "绿色")
  #expect(ColorNamer.describe(cyan).tone.contains("偏蓝"))
  #expect(!ColorNamer.describe(cyan).conversationalName.contains("青"))
  #expect(ColorNamer.describe(yellowGreen).conversationalName == "绿色")
  #expect(ColorNamer.describe(yellowGreen).basicName == "绿色")
  #expect(ColorNamer.describe(yellowGreen).tone.contains("偏黄"))
  #expect(ColorNamer.describe(warmRed).conversationalName == "鲜艳的红色")
  #expect(ColorNamer.describe(warmRed).basicName == "红色")
  #expect(ColorNamer.describe(warmRed).tone.contains("偏橙"))
  #expect(ColorNamer.describe(trueOrange).conversationalName == "鲜艳的橙色")
  #expect(ColorNamer.describe(trueOrange).basicName == "橙色")
  #expect(ColorNamer.describe(trueOrange).tone.contains("偏红"))
  #expect(ColorNamer.describe(greenLeaningLightBlue).conversationalName == "浅蓝色")
  #expect(ColorNamer.describe(greenLeaningLightBlue).basicName == "蓝色")
  #expect(ColorNamer.describe(greenLeaningLightBlue).tone.contains("偏绿"))
}

@Test("Color-weak boundaries keep an explicit everyday primary color")
func colorWeakFriendlyBoundaries() throws {
  let cases = [
    (hex: "#FFFF00", basic: "黄色", phrase: "黄色"),
    (hex: "#DFFF00", basic: "黄色", phrase: "黄色"),
    (hex: "#9ACD32", basic: "绿色", phrase: "绿色"),
    (hex: "#00FF00", basic: "绿色", phrase: "绿色"),
    (hex: "#00FFFF", basic: "绿色", phrase: "绿色"),
    (hex: "#1677FF", basic: "蓝色", phrase: "蓝色"),
    (hex: "#FF4500", basic: "红色", phrase: "红色"),
    (hex: "#F58220", basic: "橙色", phrase: "橙色"),
  ]

  for item in cases {
    let color = try #require(ColorValue(hex: item.hex))
    let description = ColorNamer.describe(color)
    #expect(description.basicName == item.basic)
    #expect(description.conversationalName.contains(item.phrase))
    #expect(!description.conversationalName.contains("青"))
  }
}

@Test("Hue bias stays in features instead of creating conflicting names")
func hueBiasStaysInFeatures() throws {
  let cases = [
    (hex: "#99D4FF", expectedName: "浅蓝色", expectedBias: "偏绿"),
    (hex: "#00B8B8", expectedName: "鲜艳的绿色", expectedBias: "偏蓝"),
    (hex: "#9ACD32", expectedName: "绿色", expectedBias: "偏黄"),
    (hex: "#FF4500", expectedName: "鲜艳的红色", expectedBias: "偏橙"),
  ]

  for item in cases {
    let color = try #require(ColorValue(hex: item.hex))
    let description = ColorNamer.describe(color)
    #expect(description.conversationalName == item.expectedName)
    #expect(!description.conversationalName.contains(item.expectedBias))
    #expect(description.tone.contains(item.expectedBias))
  }
}

@Test("Nearest palette names remain recognizable")
func nearestNamesStayRecognizable() throws {
  let colorsAndExpectedNames = [
    ("#FFFFFF", "白色"),
    ("#E60012", "正红色"),
    ("#159447", "绿色"),
    ("#14213D", "藏蓝色"),
  ]

  for (hex, expectedName) in colorsAndExpectedNames {
    let color = try #require(ColorValue(hex: hex))
    #expect(ColorNamer.describe(color).nearestCommonName == expectedName)
  }
}

@Test("Relative luminance orders black, gray, and white")
func luminanceOrdersBlackGrayAndWhite() throws {
  let black = try #require(ColorValue(hex: "#000000"))
  let gray = try #require(ColorValue(hex: "#808080"))
  let white = try #require(ColorValue(hex: "#FFFFFF"))

  #expect(black.relativeLuminance < gray.relativeLuminance)
  #expect(gray.relativeLuminance < white.relativeLuminance)
}

@Test("Retina pixel mapping flips the vertical axis and respects display scale")
func retinaPixelMapping() throws {
  let center = try #require(
    PixelCoordinateMapper.map(
      localX: 500,
      localY: 400,
      pointWidth: 1000,
      pointHeight: 800,
      pixelWidth: 2000,
      pixelHeight: 1600
    ))
  #expect(center == PixelCoordinate(x: 1000, y: 800))

  let topLeft = try #require(
    PixelCoordinateMapper.map(
      localX: 0,
      localY: 799.9,
      pointWidth: 1000,
      pointHeight: 800,
      pixelWidth: 2000,
      pixelHeight: 1600
    ))
  #expect(topLeft == PixelCoordinate(x: 0, y: 0))

  let bottomRight = try #require(
    PixelCoordinateMapper.map(
      localX: 999.9,
      localY: 0,
      pointWidth: 1000,
      pointHeight: 800,
      pixelWidth: 2000,
      pixelHeight: 1600
    ))
  #expect(bottomRight == PixelCoordinate(x: 1999, y: 1599))

  #expect(
    PixelCoordinateMapper.map(
      localX: 1000,
      localY: 0,
      pointWidth: 1000,
      pointHeight: 800,
      pixelWidth: 2000,
      pixelHeight: 1600
    ) == nil)
}

@Test("Finder and Safari reported samples stay sky blue in the picker and clipboard")
func reportedIconColors() throws {
  for hex in ["22A7F3", "1CBDFB"] {
    let color = try #require(ColorValue(hex: hex))
    let d = ColorNamer.describe(color)
    #expect(d.basicName == "蓝色")
    #expect(d.nearestCommonName == "天蓝色")
    #expect(d.conversationalName == "鲜艳的蓝色")
    #expect(CopyFormat.name.value(for: color) == d.conversationalName)
    for r in -2...2 { for g in -2...2 { for b in -2...2 {
      let neighbor = ColorValue(red: Double(color.red8+r)/255, green: Double(color.green8+g)/255, blue: Double(color.blue8+b)/255)
      #expect(ColorNamer.describe(neighbor).basicName == "蓝色")
    }}}
  }
}

@Test("Lake blue through the sky-blue gradient remains blue without moving turquoise")
func blueGradient() throws {
  for hex in ["30C5D2", "00D5FF", "00BFFF", "87CEEB", "1677FF"] {
    let color = try #require(ColorValue(hex: hex))
    #expect(ColorNamer.describe(color).basicName == "蓝色")
  }
  for hex in ["20B2AA", "00B8B8", "159447", "00FFFF", "00F4FF"] {
    let color = try #require(ColorValue(hex: hex))
    let d = ColorNamer.describe(color)
    #expect(d.basicName == "绿色")
    #expect(!["天蓝色","湖蓝色"].contains(d.nearestCommonName))
  }
}
