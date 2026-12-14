import SwiftUI
import AppKit
import Carbon.HIToolbox
import ColorLensCore
import Foundation

@MainActor
final class AppModel: ObservableObject {
  @Published private(set) var history: [ColorSample]
  @Published private(set) var isSampling = false
  @Published private(set) var hotKeyIsAvailable = true
  @Published var copiedValue: String?
  @Published private(set) var failedCopy: String?

  var latest: ColorSample? { history.first }

  private var guide: NSWindow?
  @Published private(set) var mode = PickupMode.load(from: .standard)
  @Published var saveSource = UserDefaults.standard.bool(forKey: "saveSource") {
    didSet { UserDefaults.standard.set(saveSource, forKey: "saveSource") }
  }

  private let historyStore = HistoryStore()
  private let hudController = ColorHUDController()
  private var sampler: NSColorSampler?
  private var livePicker: LiveColorPickerController?
  private var pendingStart: Task<Void, Never>?
  private var hotKey: GlobalHotKey?
  private var pendingSourceApplication: String?
  private var copyFeedbackWorkItem: DispatchWorkItem?

  init() {
    history = historyStore.load()
  }

  func start() {
    do {
      hotKey = try GlobalHotKey(
        keyCode: UInt32(kVK_ANSI_C),
        modifiers: UInt32(cmdKey | optionKey)
      ) { [weak self] in
        self?.beginSampling()
      }
    } catch {
      hotKeyIsAvailable = false
    }
  }

  func beginSampling() { startSampling(verifyLive: false) }

  func verifyCapture() {
    startSampling(verifyLive: true)
  }

  private func startSampling(verifyLive: Bool) {
    guard !isSampling else {
      if let pendingStart {
        pendingStart.cancel()
        self.pendingStart = nil
        cancelSampling()
      } else {
        livePicker?.cancelFromHotKey()
      }
      return
    }

    pendingSourceApplication = saveSource ? currentSourceApplicationName() : nil
    guide?.orderOut(nil)
    guide?.contentView = nil
    hudController.hide()
    let route = AccessRoute.next(mode: mode, verify: verifyLive) {
      CGPreflightScreenCaptureAccess()
    }
    switch route {
    case .welcome:
      showModes()
      return
    case .system:
      NSApp.keyWindow?.orderOut(nil)
      beginSystemSampling()
      return
    case .guide:
      showGuide()
      return
    case .live: break
    }
    isSampling = true

    // A menu-bar popover must disappear before sampling, otherwise the app
    // can accidentally sample its own UI instead of the page underneath.
    NSApp.keyWindow?.orderOut(nil)

    pendingStart = Task { @MainActor [weak self] in
        try? await Task.sleep(nanoseconds: 160_000_000)
        guard !Task.isCancelled, let self else { return }
        self.pendingStart = nil
        let picker = LiveColorPickerController()
        self.livePicker = picker
        do {
          try await picker.start(
            onSelect: { [weak self] color in
              self?.finishLiveSampling(with: color)
            },
            onCancel: { [weak self] in
              self?.cancelSampling()
            }
          )
        } catch {
          guard self.livePicker === picker else { return }
          self.livePicker = nil
          self.isSampling = false
          self.showGuide(captureFailed: true)
        }
    }
  }

  @discardableResult
  func copy(_ value: String) -> Bool {
    NSPasteboard.general.clearContents()
    let success = NSPasteboard.general.setString(value, forType: .string)
    copiedValue = success ? value : nil
    failedCopy = success ? nil : value

    copyFeedbackWorkItem?.cancel()
    let workItem = DispatchWorkItem { [weak self] in
      self?.copiedValue = nil
      self?.failedCopy = nil
    }
    copyFeedbackWorkItem = workItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: workItem)
    return success
  }

  func copyHistory(_ sample: ColorSample) {
    let format = preferredFormat
    present(sample, format: format == .none ? .hex : format)
  }

  private var preferredFormat: CopyFormat {
    CopyFormat(rawValue: UserDefaults.standard.string(forKey: "copyFormat") ?? "") ?? .hex
  }

  private func record(_ sample: ColorSample) {
    history = sample.prepending(to: history)
    historyStore.save(history)
    present(sample, format: preferredFormat)
  }

  private func present(_ sample: ColorSample, format: CopyFormat) {
    var message = "未修改剪贴板"
    if let value = format.value(for: sample.color) {
      message = copy(value) ? "已复制 " + format.rawValue : "复制失败"
    }
    if UserDefaults.standard.object(forKey: "showResult") as? Bool ?? true {
      hudController.show(sample: sample, format: message)
    }
  }

  func clearHistory() {
    history = []
    historyStore.save(history)
    pendingSourceApplication = nil
  }

  func quit() {
    NSApp.terminate(nil)
  }

  private func finishSampling(with selectedColor: NSColor?) {
    defer {
      isSampling = false
      sampler = nil
      pendingSourceApplication = nil
    }

    guard let selectedColor,
      let color = ColorValue(nsColor: selectedColor)
    else {
      return
    }

    let sample = ColorSample(
      color: color,
      sourceApplication: pendingSourceApplication
    )
    record(sample)
  }

  private func finishLiveSampling(with color: ColorValue) {
    let sample = ColorSample(
      color: color,
      sourceApplication: pendingSourceApplication
    )
    record(sample)
    livePicker = nil
    isSampling = false
    pendingSourceApplication = nil
  }

  private func cancelSampling() {
    livePicker = nil
    isSampling = false
    pendingSourceApplication = nil
  }

  func showModes() {
    presentWindow("取色方式", content: ModeChooser(model: self))
  }

  func showPrivacy(fromChooser: Bool = false) {
    presentWindow("隐私与安全", content: PrivacyView(model: self, fromChooser: fromChooser))
  }

  private func showGuide(captureFailed: Bool = false) {
    presentWindow("实时取色设置", content: AccessGuide(model: self, failed: captureFailed))
  }

  private func presentWindow<V: View>(_ title: String, content: V) {
    guard !isSampling else { return }
    if NSApp.keyWindow !== guide { NSApp.keyWindow?.orderOut(nil) }
    let window = guide ?? NSWindow(contentRect: .zero, styleMask: [.titled, .closable],
                                   backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.title = "拾色 · " + title
    let view = NSHostingView(rootView: content)
    window.contentView = view
    window.setContentSize(view.fittingSize)
    if guide == nil { window.center() }
    if let visible = (window.screen ?? NSScreen.main)?.visibleFrame {
      window.setFrame(window.constrainFrameRect(window.frame, to: window.screen), display: true)
      if !visible.contains(window.frame) { window.center() }
    }
    guide = window
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  func closeSettings() {
    guide?.close()
    guide?.contentView = nil
  }

  var guideIsVisible: Bool { guide?.isVisible == true }

  func chooseMode(_ choice: PickupMode) {
    guard !isSampling else { return }
    mode = choice
    choice.save(to: .standard)
    beginSampling()
  }

  private func beginSystemSampling() {
    isSampling = true
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
      guard let self else { return }
      let sampler = NSColorSampler()
      self.sampler = sampler
      sampler.show { [weak self] selectedColor in
        Task { @MainActor in
          self?.finishSampling(with: selectedColor)
        }
      }
    }
  }

  func openScreenCaptureSettings() {
    guard
      let url = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
      )
    else { return }
    NSWorkspace.shared.open(url)
  }

  private func currentSourceApplicationName() -> String? {
    let ownBundleIdentifier = Bundle.main.bundleIdentifier
    let application = NSWorkspace.shared.frontmostApplication
    guard application?.bundleIdentifier != ownBundleIdentifier else {
      return pendingSourceApplication
    }
    return application?.localizedName
  }
}
