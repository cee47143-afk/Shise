import Foundation

public struct HSLColor: Codable, Hashable, Sendable {
  public let hue: Double
  public let saturation: Double
  public let lightness: Double

  public init(hue: Double, saturation: Double, lightness: Double) {
    self.hue = hue
    self.saturation = saturation
    self.lightness = lightness
  }
}

public struct LabColor: Hashable, Sendable {
  public let lightness: Double
  public let a: Double
  public let b: Double

  public func distance(to other: LabColor) -> Double {
    let deltaL = lightness - other.lightness
    let deltaA = a - other.a
    let deltaB = b - other.b
    return sqrt(deltaL * deltaL + deltaA * deltaA + deltaB * deltaB)
  }
}

public struct ColorValue: Codable, Hashable, Sendable {
  public let red: Double
  public let green: Double
  public let blue: Double
  public let alpha: Double

  public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
    self.red = red.clamped(to: 0...1)
    self.green = green.clamped(to: 0...1)
    self.blue = blue.clamped(to: 0...1)
    self.alpha = alpha.clamped(to: 0...1)
  }

  public init?(hex: String) {
    var normalized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    if normalized.hasPrefix("#") {
      normalized.removeFirst()
    }

    if normalized.count == 3 {
      normalized = normalized.map { "\($0)\($0)" }.joined()
    }

    guard normalized.count == 6, normalized.allSatisfy({ $0.isHexDigit }),
      let value = UInt32(normalized, radix: 16)
    else {
      return nil
    }

    self.init(
      red: Double((value >> 16) & 0xFF) / 255,
      green: Double((value >> 8) & 0xFF) / 255,
      blue: Double(value & 0xFF) / 255
    )
  }

  public var red8: Int { Int((red * 255).rounded()) }
  public var green8: Int { Int((green * 255).rounded()) }
  public var blue8: Int { Int((blue * 255).rounded()) }

  public var hex: String {
    String(format: "#%02X%02X%02X", red8, green8, blue8)
  }

  public var rgbText: String {
    "rgb(\(red8), \(green8), \(blue8))"
  }

  public var hsl: HSLColor {
    let maximum = max(red, green, blue)
    let minimum = min(red, green, blue)
    let delta = maximum - minimum
    let lightness = (maximum + minimum) / 2

    guard delta > 0 else {
      return HSLColor(hue: 0, saturation: 0, lightness: lightness)
    }

    let saturation = delta / (1 - abs(2 * lightness - 1))
    let rawHue: Double

    if maximum == red {
      rawHue = 60 * ((green - blue) / delta).truncatingRemainder(dividingBy: 6)
    } else if maximum == green {
      rawHue = 60 * (((blue - red) / delta) + 2)
    } else {
      rawHue = 60 * (((red - green) / delta) + 4)
    }

    return HSLColor(
      hue: rawHue < 0 ? rawHue + 360 : rawHue,
      saturation: saturation,
      lightness: lightness
    )
  }

  public var hslText: String {
    let value = hsl
    return
      "hsl(\(Int(value.hue.rounded()))°, \(Int((value.saturation * 100).rounded()))%, \(Int((value.lightness * 100).rounded()))%)"
  }

  public var relativeLuminance: Double {
    func linearize(_ component: Double) -> Double {
      component <= 0.04045
        ? component / 12.92
        : pow((component + 0.055) / 1.055, 2.4)
    }

    return 0.2126 * linearize(red)
      + 0.7152 * linearize(green)
      + 0.0722 * linearize(blue)
  }

  public var lab: LabColor {
    func linearize(_ component: Double) -> Double {
      component <= 0.04045
        ? component / 12.92
        : pow((component + 0.055) / 1.055, 2.4)
    }

    let linearRed = linearize(red)
    let linearGreen = linearize(green)
    let linearBlue = linearize(blue)

    let x = (0.4124564 * linearRed + 0.3575761 * linearGreen + 0.1804375 * linearBlue) / 0.95047
    let y = (0.2126729 * linearRed + 0.7151522 * linearGreen + 0.0721750 * linearBlue)
    let z = (0.0193339 * linearRed + 0.1191920 * linearGreen + 0.9503041 * linearBlue) / 1.08883

    func pivot(_ value: Double) -> Double {
      let threshold = 216.0 / 24_389.0
      return value > threshold
        ? pow(value, 1.0 / 3.0)
        : (24_389.0 / 27.0 * value + 16) / 116
    }

    let fx = pivot(x)
    let fy = pivot(y)
    let fz = pivot(z)

    return LabColor(
      lightness: 116 * fy - 16,
      a: 500 * (fx - fy),
      b: 200 * (fy - fz)
    )
  }
}

extension Double {
  fileprivate func clamped(to range: ClosedRange<Double>) -> Double {
    min(max(self, range.lowerBound), range.upperBound)
  }
}

extension ColorValue {
  public var srgb8: ColorValue {
    ColorValue(red: Double(red8) / 255, green: Double(green8) / 255, blue: Double(blue8) / 255)
  }
}
