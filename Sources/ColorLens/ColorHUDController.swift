import AppKit
import ColorLensCore
import SwiftUI

@MainActor
final class ColorHUDController {
  private var panel: NSPanel?
  private var closeWorkItem: DispatchWorkItem?

  func hide() {
    closeWorkItem?.cancel()
    closeWorkItem = nil
    panel?.orderOut(nil)
    panel = nil
  }

  func show(sample: ColorSample, format: String) {
    closeWorkItem?.cancel()

    let contentView = ColorHUDView(sample: sample, format: format)
    let hostingView = NSHostingView(rootView: contentView)
    hostingView.frame = NSRect(x: 0, y: 0, width: 286, height: 92)

    self.panel?.orderOut(nil)
    let panel = makePanel()
    panel.contentView = hostingView
    panel.setContentSize(hostingView.frame.size)
    place(panel: panel, near: NSEvent.mouseLocation)
    panel.alphaValue = 0
    panel.orderFrontRegardless()

    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.14
      panel.animator().alphaValue = 1
    }

    self.panel = panel

    let workItem = DispatchWorkItem { [weak self, weak panel] in
      guard let self, let panel else { return }
      NSAnimationContext.runAnimationGroup(
        { context in
          context.duration = 0.18
          panel.animator().alphaValue = 0
        },
        completionHandler: {
          panel.orderOut(nil)
          if self.panel === panel { self.panel = nil }
        })
    }
    closeWorkItem = workItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.4, execute: workItem)
  }

  private func makePanel() -> NSPanel {
    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 286, height: 92),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = true
    panel.level = .floating
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    panel.hidesOnDeactivate = false
    panel.ignoresMouseEvents = true
    return panel
  }

  private func place(panel: NSPanel, near mouseLocation: NSPoint) {
    let screen =
      NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
      ?? NSScreen.main
    guard let visibleFrame = screen?.visibleFrame else { return }

    var origin = NSPoint(x: mouseLocation.x + 20, y: mouseLocation.y - 110)
    origin.x = min(
      max(origin.x, visibleFrame.minX + 12), visibleFrame.maxX - panel.frame.width - 12)
    origin.y = min(
      max(origin.y, visibleFrame.minY + 12), visibleFrame.maxY - panel.frame.height - 12)
    panel.setFrameOrigin(origin)
  }
}

private struct ColorHUDView: View {
  let sample: ColorSample
  let format: String

  var body: some View {
    HStack(spacing: 14) {
      RoundedRectangle(cornerRadius: 13, style: .continuous)
        .fill(sample.color.swiftUIColor)
        .overlay {
          RoundedRectangle(cornerRadius: 13, style: .continuous)
            .strokeBorder(.white.opacity(0.24), lineWidth: 1)
        }
        .frame(width: 58, height: 58)

      VStack(alignment: .leading, spacing: 4) {
        Text(sample.description.conversationalName)
          .font(.system(size: 19, weight: .bold))
          .lineLimit(1).minimumScaleFactor(0.72)
        Text(sample.color.hex)
          .font(.system(size: 15, weight: .medium, design: .monospaced))
        Label(format, systemImage: format == "复制失败" ? "exclamationmark.triangle" : "checkmark.circle")
          .font(.system(size: 11, weight: .medium))
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .padding(16)
    .frame(width: 286, height: 92)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .strokeBorder(.white.opacity(0.18), lineWidth: 1)
    }
  }
}
