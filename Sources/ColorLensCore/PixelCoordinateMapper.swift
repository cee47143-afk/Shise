import Foundation

public struct PixelCoordinate: Equatable, Sendable {
  public let x: Int
  public let y: Int

  public init(x: Int, y: Int) {
    self.x = x
    self.y = y
  }
}

public enum PixelCoordinateMapper {
  /// Converts an AppKit-style local point (origin at bottom-left) into a
  /// pixel-buffer coordinate (origin at top-left).
  public static func map(
    localX: Double,
    localY: Double,
    pointWidth: Double,
    pointHeight: Double,
    pixelWidth: Int,
    pixelHeight: Int
  ) -> PixelCoordinate? {
    guard pointWidth > 0, pointHeight > 0,
      pixelWidth > 0, pixelHeight > 0,
      localX >= 0, localX < pointWidth,
      localY >= 0, localY < pointHeight
    else {
      return nil
    }

    let scaleX = Double(pixelWidth) / pointWidth
    let scaleY = Double(pixelHeight) / pointHeight
    let pixelX = min(pixelWidth - 1, max(0, Int(floor(localX * scaleX))))
    let topOriginY = (pointHeight - localY) * scaleY
    let pixelY = min(pixelHeight - 1, max(0, Int(floor(topOriginY))))
    return PixelCoordinate(x: pixelX, y: pixelY)
  }
}
