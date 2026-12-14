import AppKit
import ColorLensCore
import SwiftUI

extension ColorValue {
  init?(nsColor: NSColor) {
    guard let converted = nsColor.usingColorSpace(.sRGB) else { return nil }
    self.init(
      red: converted.redComponent,
      green: converted.greenComponent,
      blue: converted.blueComponent,
      alpha: converted.alphaComponent
    )
  }

  var swiftUIColor: Color {
    Color(red: red, green: green, blue: blue, opacity: alpha)
  }

  var contrastingSwiftUIColor: Color {
    relativeLuminance > 0.42 ? .black : .white
  }
}
