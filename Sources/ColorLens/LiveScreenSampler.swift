import AppKit
import ColorLensCore
import CoreGraphics
import CoreMedia
import CoreVideo
import Foundation
import ScreenCaptureKit

enum LiveScreenSamplerError: LocalizedError {
  case noDisplays
  case currentApplicationUnavailable

  var errorDescription: String? {
    switch self {
    case .noDisplays:
      return "没有找到可取色的显示器。"
    case .currentApplicationUnavailable:
      return "无法从实时画面中排除拾色自身。"
    }
  }
}

struct LivePixelSample: Equatable, Sendable {
  let centerColor: ColorValue
  let pixels: [ColorValue]
  let dimension: Int
}

@MainActor
final class LiveScreenSampler: NSObject, SCStreamDelegate {
  private struct DisplayCapture {
    let stream: SCStream
    let receiver: DisplayFrameReceiver
  }

  private var captures: [CGDirectDisplayID: DisplayCapture] = [:]

  func start() async throws {
    let content = try await SCShareableContent.excludingDesktopWindows(
      false,
      onScreenWindowsOnly: false
    )
    guard !content.displays.isEmpty else {
      throw LiveScreenSamplerError.noDisplays
    }
    guard
      let ownApplication = content.applications.first(where: {
        $0.processID == ProcessInfo.processInfo.processIdentifier
      })
    else {
      throw LiveScreenSamplerError.currentApplicationUnavailable
    }

    do {
      for display in content.displays {
        let configuration = makeConfiguration(for: display)
        let filter = SCContentFilter(
          display: display,
          excludingApplications: [ownApplication],
          exceptingWindows: []
        )
        let receiver = DisplayFrameReceiver()
        let stream = SCStream(filter: filter, configuration: configuration, delegate: self)
        try stream.addStreamOutput(
          receiver,
          type: .screen,
          sampleHandlerQueue: receiver.captureQueue
        )
        try await stream.startCapture()
        captures[display.displayID] = DisplayCapture(stream: stream, receiver: receiver)
      }
    } catch {
      await stop()
      throw error
    }
  }

  func stop() async {
    let activeCaptures = Array(captures.values)
    captures.removeAll()
    for capture in activeCaptures {
      try? await capture.stream.stopCapture()
    }
  }

  func sample(at globalPoint: NSPoint, radius: Int = 4) -> LivePixelSample? {
    guard
      let screen = NSScreen.screens.first(where: {
        NSMouseInRect(globalPoint, $0.frame, false)
      }),
      let displayID = screen.displayID,
      let capture = captures[displayID]
    else {
      return nil
    }

    let localX = globalPoint.x - screen.frame.minX
    let localY = globalPoint.y - screen.frame.minY
    return capture.receiver.sample(
      localX: localX,
      localY: localY,
      pointWidth: screen.frame.width,
      pointHeight: screen.frame.height,
      radius: radius
    )
  }

  private func makeConfiguration(for display: SCDisplay) -> SCStreamConfiguration {
    let configuration = SCStreamConfiguration()
    configuration.width = CGDisplayPixelsWide(display.displayID)
    configuration.height = CGDisplayPixelsHigh(display.displayID)
    configuration.minimumFrameInterval = CMTime(value: 1, timescale: 30)
    configuration.queueDepth = 2
    configuration.pixelFormat = kCVPixelFormatType_32BGRA
    configuration.showsCursor = false
    configuration.scalesToFit = false
    configuration.colorSpaceName = CGColorSpace.sRGB as CFString
    if #available(macOS 13.0, *) {
      configuration.capturesAudio = false
      configuration.excludesCurrentProcessAudio = true
    }
    return configuration
  }

  var onInterruption: (() -> Void)?
  nonisolated func stream(_ stream: SCStream, didStopWithError error: any Error) {
    Task { @MainActor [weak self] in
      guard let self, self.captures.values.contains(where: { $0.stream === stream }) else { return }
      self.onInterruption?()
    }
  }
}

private final class DisplayFrameReceiver: NSObject, SCStreamOutput {
  let captureQueue = DispatchQueue(
    label: "com.local.ColorLens.screen-frames", qos: .userInteractive)

  private let lock = NSLock()
  private var latestPixelBuffer: CVPixelBuffer?

  func stream(
    _ stream: SCStream,
    didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
    of outputType: SCStreamOutputType
  ) {
    guard outputType == .screen,
      CMSampleBufferIsValid(sampleBuffer),
      let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
      CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_32BGRA
    else {
      return
    }

    lock.lock()
    latestPixelBuffer = pixelBuffer
    lock.unlock()
  }

  func sample(
    localX: Double,
    localY: Double,
    pointWidth: Double,
    pointHeight: Double,
    radius: Int
  ) -> LivePixelSample? {
    lock.lock()
    let pixelBuffer = latestPixelBuffer
    lock.unlock()

    guard let pixelBuffer else { return nil }
    let pixelWidth = CVPixelBufferGetWidth(pixelBuffer)
    let pixelHeight = CVPixelBufferGetHeight(pixelBuffer)
    guard
      let coordinate = PixelCoordinateMapper.map(
        localX: localX,
        localY: localY,
        pointWidth: pointWidth,
        pointHeight: pointHeight,
        pixelWidth: pixelWidth,
        pixelHeight: pixelHeight
      ),
      CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly) == kCVReturnSuccess
    else {
      return nil
    }
    defer {
      CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly)
    }

    guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else { return nil }
    let sampleRadius = max(0, radius)
    let dimension = sampleRadius * 2 + 1
    let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
    let bytes = baseAddress.assumingMemoryBound(to: UInt8.self)

    func color(x: Int, y: Int) -> ColorValue {
      let clampedX = min(pixelWidth - 1, max(0, x))
      let clampedY = min(pixelHeight - 1, max(0, y))
      let offset = clampedY * bytesPerRow + clampedX * 4
      return ColorValue(
        red: Double(bytes[offset + 2]) / 255,
        green: Double(bytes[offset + 1]) / 255,
        blue: Double(bytes[offset]) / 255,
        alpha: Double(bytes[offset + 3]) / 255
      )
    }

    var pixels: [ColorValue] = []
    pixels.reserveCapacity(dimension * dimension)
    for yOffset in -sampleRadius...sampleRadius {
      for xOffset in -sampleRadius...sampleRadius {
        pixels.append(
          color(
            x: coordinate.x + xOffset,
            y: coordinate.y + yOffset
          ))
      }
    }

    return LivePixelSample(
      centerColor: pixels[pixels.count / 2],
      pixels: pixels,
      dimension: dimension
    )
  }
}

extension NSScreen {
  fileprivate var displayID: CGDirectDisplayID? {
    (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
      .map { CGDirectDisplayID($0.uint32Value) }
  }
}
