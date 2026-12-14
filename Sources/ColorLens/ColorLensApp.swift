import AppKit
import SwiftUI

let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "开发版"

@main
struct ColorLensApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

  var body: some Scene {
    MenuBarExtra("拾色", systemImage: "eyedropper") {
      MenuContentView(model: appDelegate.model)
    }
    .menuBarExtraStyle(.window)
  }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let model = AppModel()

  func applicationDidFinishLaunching(_ notification: Notification) {
    model.start()
    if model.mode == nil { model.showModes() } else { showStatus() }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    if !model.guideIsVisible {
      if model.mode == nil { model.showModes() } else { showStatus() }
    }
    return true
  }

  private var notice: NSPanel?
  private func showStatus() {
    guard !model.isSampling, let screen = NSScreen.main else { return }
    notice?.orderOut(nil)
    let frame = screen.visibleFrame
    let panel = NSPanel(contentRect: NSRect(x: frame.maxX - 348, y: frame.maxY - 96, width: 330, height: 78),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.ignoresMouseEvents = true
    panel.level = .floating
    panel.hidesOnDeactivate = false
    let available = model.hotKeyIsAvailable
    panel.contentView = NSHostingView(rootView:
      VStack(alignment: .leading, spacing: 6) {
        Label("拾色 \(appVersion) · 已在菜单栏运行", systemImage: "eyedropper").font(.headline)
        Text(available ? "按 ⌥⌘C 取色，按 Esc 取消" : "快捷键被占用，请退出旧版后重启拾色").font(.subheadline)
      }.frame(width: 330, height: 78).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)))
    notice = panel
    panel.orderFrontRegardless()
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self, weak panel] in
      panel?.orderOut(nil)
      if self?.notice === panel { self?.notice = nil }
    }
  }
}
