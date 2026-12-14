import AppKit
import ColorLensCore
import SwiftUI

@MainActor
final class LivePickerPreviewModel: ObservableObject {
  @Published var sample: LivePixelSample?
}

@MainActor
final class LiveColorPickerController {
  private let sampler = LiveScreenSampler()
  private let previewModel = LivePickerPreviewModel()
  private var capturePanels: [PickerCapturePanel] = []
  private var previewPanel: NSPanel?
  private var updateTimer: Timer?
  private var onSelect: ((ColorValue) -> Void)?
  private var onCancel: (() -> Void)?
  private var hasFinished = false

  func start(
    onSelect: @escaping (ColorValue) -> Void,
    onCancel: @escaping () -> Void
  ) async throws {
    self.onSelect = onSelect
    self.onCancel = onCancel
    sampler.onInterruption = { [weak self] in self?.cancel() }
    try await sampler.start()
    guard !hasFinished else { await sampler.stop(); return }
    showPickerInterface()
  }

  func cancelFromHotKey() {
    cancel()
  }

  private func showPickerInterface() {
    let pointer = NSEvent.mouseLocation

    for screen in NSScreen.screens {
      let view = PickerCaptureView(frame: NSRect(origin: .zero, size: screen.frame.size))
      view.onMove = { [weak self] point in
        self?.refreshPreview(at: point)
      }

      let panel = PickerCapturePanel(
        contentRect: screen.frame,
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
      )
      panel.onSelect = { [weak self] point in
        self?.selectColor(at: point)
      }
      panel.onCancel = { [weak self] in
        self?.cancel()
      }
      panel.contentView = view
      panel.backgroundColor = .clear
      panel.isOpaque = false
      panel.hasShadow = false
      panel.level = .screenSaver
      panel.collectionBehavior = [
        .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
      ]
      panel.hidesOnDeactivate = false
      panel.ignoresMouseEvents = false
      panel.acceptsMouseMovedEvents = true
      panel.setFrame(screen.frame, display: false)
      panel.orderFrontRegardless()
      capturePanels.append(panel)
    }

    let previewPanel = makePreviewPanel()
    self.previewPanel = previewPanel
    placePreviewPanel(previewPanel, near: pointer)
    previewPanel.orderFrontRegardless()

    NSApp.activate(ignoringOtherApps: true)
    if let activePanel = capturePanels.first(where: { NSMouseInRect(pointer, $0.frame, false) }),
      let contentView = activePanel.contentView
    {
      activePanel.makeKeyAndOrderFront(nil)
      activePanel.makeFirstResponder(contentView)
    }

    let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
      Task { @MainActor in
        self?.refreshPreview(at: NSEvent.mouseLocation)
      }
    }
    RunLoop.main.add(timer, forMode: .common)
    updateTimer = timer
    refreshPreview(at: pointer)
  }

  private func makePreviewPanel() -> NSPanel {
    let size = NSSize(width: 284, height: 118)
    let view = NSHostingView(rootView: LivePickerPreviewView(model: previewModel))
    view.frame = NSRect(origin: .zero, size: size)

    let panel = NSPanel(
      contentRect: NSRect(origin: .zero, size: size),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.contentView = view
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = true
    panel.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
    panel.collectionBehavior = [
      .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
    ]
    panel.hidesOnDeactivate = false
    panel.ignoresMouseEvents = true
    return panel
  }

  private func refreshPreview(at pointer: NSPoint) {
    if let previewPanel {
      placePreviewPanel(previewPanel, near: pointer)
    }
    let sample = sampler.sample(at: pointer)
    guard sample != previewModel.sample else {
      return
    }
    previewModel.sample = sample
  }

  private func placePreviewPanel(_ panel: NSPanel, near pointer: NSPoint) {
    guard
      let screen = NSScreen.screens.first(where: {
        NSMouseInRect(pointer, $0.frame, false)
      }) ?? NSScreen.main
    else {
      return
    }

    let bounds = screen.frame.insetBy(dx: 8, dy: 8)
    var origin = NSPoint(x: pointer.x + 18, y: pointer.y - panel.frame.height + 14)

    if origin.x + panel.frame.width > bounds.maxX {
      origin.x = pointer.x - panel.frame.width - 18
    }
    if origin.y < bounds.minY {
      origin.y = pointer.y + 14
    }
    origin.x = min(max(origin.x, bounds.minX), bounds.maxX - panel.frame.width)
    origin.y = min(max(origin.y, bounds.minY), bounds.maxY - panel.frame.height)
    panel.setFrameOrigin(origin)
  }

  private func selectColor(at point: NSPoint) {
    guard !hasFinished else { return }
    guard
      let color = sampler.sample(at: point)?.centerColor
    else {
      previewModel.sample = nil
      return
    }
    hasFinished = true
    hidePickerInterface()
    let sampler = self.sampler
    Task {
      await sampler.stop()
    }
    onSelect?(color)
  }

  private func cancel() {
    guard !hasFinished else { return }
    hasFinished = true
    let wasVisible = previewPanel != nil
    hidePickerInterface()
    if wasVisible {
      let sampler = self.sampler
      Task { await sampler.stop() }
    }
    onCancel?()
  }

  private func hidePickerInterface() {
    updateTimer?.invalidate()
    updateTimer = nil
    for panel in capturePanels {
      panel.orderOut(nil)
    }
    capturePanels.removeAll()
    previewPanel?.orderOut(nil)
    previewPanel = nil
    NSApp.deactivate()
  }
}

private final class PickerCapturePanel: NSPanel {
  var onSelect: ((NSPoint) -> Void)?
  var onCancel: (() -> Void)?

  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  override func sendEvent(_ event: NSEvent) {
    switch event.type {
    case .leftMouseDown:
      onSelect?(NSEvent.mouseLocation)
    case .rightMouseDown:
      onCancel?()
    case .keyDown where [36, 49, 76].contains(event.keyCode) && !event.isARepeat:
      onSelect?(NSEvent.mouseLocation)
    case .keyDown where event.keyCode == 53:
      onCancel?()
    default:
      super.sendEvent(event)
    }
  }

  override func cancelOperation(_ sender: Any?) {
    onCancel?()
  }
}

private final class PickerCaptureView: NSView {
  var onMove: ((NSPoint) -> Void)?

  override var acceptsFirstResponder: Bool { true }

  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    true
  }

  override func mouseMoved(with event: NSEvent) {
    onMove?(NSEvent.mouseLocation)
  }

  override func resetCursorRects() {
    addCursorRect(bounds, cursor: .crosshair)
  }
}

private struct LivePickerPreviewView: View {
  @ObservedObject var model: LivePickerPreviewModel

  var body: some View {
    VStack(spacing: 5) {
      if let sample = model.sample {
        sampleContent(sample)
      } else {
        loadingContent
      }

      HStack {
        Label("中心格", systemImage: "scope")
        Spacer()
        if let sample = model.sample,
           let hint = SamplingHint.detect(pixels: sample.pixels, dimension: sample.dimension) {
          Label(hint.rawValue, systemImage: "exclamationmark.triangle")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.primary)
            .lineLimit(1)
        } else {
          Text("单击或空格确认 · Esc 取消")
        }
      }
      .font(.system(size: 11, weight: .medium))
      .foregroundStyle(.secondary)
    }
    .padding(8)
    .frame(width: 284, height: 118)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 13, style: .continuous)
        .strokeBorder(.primary.opacity(0.10), lineWidth: 1)
    }
  }

  private func sampleContent(_ sample: LivePixelSample) -> some View {
    let color = sample.centerColor
    let description = ColorNamer.describe(color)

    return HStack(spacing: 9) {
      PixelMagnifierView(sample: sample)
        .frame(width: 70, height: 70)

      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 5) {
          Circle()
            .fill(color.swiftUIColor)
            .overlay {
              Circle().strokeBorder(.primary.opacity(0.16), lineWidth: 1)
            }
            .frame(width: 10, height: 10)
          Text(description.conversationalName)
            .font(.system(size: 19, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }

        Text("主色 \(description.basicName) · \(description.tone)")
          .lineLimit(1)
          .minimumScaleFactor(0.85)
          .font(.system(size: 12, weight: .semibold))
        Text("接近\(description.nearestCommonName)")
          .font(.system(size: 12))
          .foregroundStyle(.secondary)
          .lineLimit(1)
        Text(color.hex)
          .font(.system(size: 11, weight: .medium, design: .monospaced))
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(height: 76)
  }

  private var loadingContent: some View {
    HStack(spacing: 9) {
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .fill(.primary.opacity(0.06))
        .overlay {
          Image(systemName: "scope")
            .font(.system(size: 18, weight: .light))
            .foregroundStyle(.secondary)
        }
        .frame(width: 70, height: 70)

      ProgressView()
        .controlSize(.small)
      Text("正在读取鼠标位置的颜色…")
        .font(.system(size: 11, weight: .medium))
      Spacer(minLength: 0)
    }
    .frame(height: 76)
  }
}

private struct PixelMagnifierView: View {
  let sample: LivePixelSample

  var body: some View {
    Canvas { context, size in
      guard sample.dimension > 0,
        sample.pixels.count == sample.dimension * sample.dimension
      else {
        return
      }

      let cellWidth = size.width / CGFloat(sample.dimension)
      let cellHeight = size.height / CGFloat(sample.dimension)

      for row in 0..<sample.dimension {
        for column in 0..<sample.dimension {
          let index = row * sample.dimension + column
          let rect = CGRect(
            x: CGFloat(column) * cellWidth,
            y: CGFloat(row) * cellHeight,
            width: cellWidth,
            height: cellHeight
          )
          context.fill(Path(rect), with: .color(sample.pixels[index].swiftUIColor))
          context.stroke(
            Path(rect),
            with: .color(.black.opacity(0.10)),
            lineWidth: 0.5
          )
        }
      }

      let center = sample.dimension / 2
      let targetRect = CGRect(
        x: CGFloat(center) * cellWidth,
        y: CGFloat(center) * cellHeight,
        width: cellWidth,
        height: cellHeight
      )
      context.stroke(
        Path(targetRect.insetBy(dx: -1, dy: -1)),
        with: .color(.black.opacity(0.72)),
        lineWidth: 4
      )
      context.stroke(
        Path(targetRect.insetBy(dx: 0.5, dy: 0.5)),
        with: .color(.white),
        lineWidth: 2
      )

      let markerSize: CGFloat = 2.5
      let markerRect = CGRect(
        x: targetRect.midX - markerSize / 2,
        y: targetRect.midY - markerSize / 2,
        width: markerSize,
        height: markerSize
      )
      context.fill(
        Path(ellipseIn: markerRect),
        with: .color(sample.centerColor.contrastingSwiftUIColor)
      )
    }
    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .strokeBorder(.primary.opacity(0.22), lineWidth: 1)
    }
    .shadow(color: .black.opacity(0.13), radius: 3, y: 1)
  }
}
