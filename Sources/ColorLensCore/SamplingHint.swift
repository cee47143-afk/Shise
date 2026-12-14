import Foundation

public enum SamplingHint: String {
  case edge = "附近多色，取中心格"
  case transition = "邻近像素主色不同"

  /// Inspect only immediate neighbors. Never smooth thin lines, text, or the
  /// center pixel. A single diagonal outlier does not constitute an edge.
  public static func detect(pixels: [ColorValue], dimension n: Int) -> SamplingHint? {
    guard n >= 3, n % 2 == 1, n <= pixels.count / n, n * n == pixels.count else { return nil }
    let mid = pixels.count / 2
    let center = pixels[mid]
    let reference = center.lab
    var contrast = 0
    var different = 0
    let family = ColorNamer.describe(center).basicName
    for offset in [-n-1, -n, -n+1, -1, 1, n-1, n, n+1] {
      let c = pixels[mid + offset]
      if c == center { continue }
      let distance = reference.distance(to: c.lab)
      if distance >= 18 { contrast += 1 }
      if contrast >= 2 { return .edge }
      if different < 2 && ColorNamer.describe(c).basicName != family { different += 1 }
    }
    return different >= 2 ? .transition : nil
  }
}
