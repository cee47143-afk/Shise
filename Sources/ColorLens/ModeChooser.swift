import AppKit
import SwiftUI
import ColorLensCore

struct ModeChooser: View {
  @AppStorage("copyFormat") private var format = CopyFormat.hex.rawValue
  @ObservedObject var model: AppModel
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack(spacing: 12) {
        Image(nsImage: NSApp.applicationIconImage).resizable()
          .frame(width: 58, height: 58).accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 4) {
          Text(model.mode == nil ? "欢迎使用拾色" : "切换取色方式")
            .font(.title.weight(.semibold))
          Text("你想怎样查看颜色？")
            .font(.body).foregroundStyle(.secondary)
        }
      }
      VStack(spacing: 12) {
        option(.live, symbol: "cursorarrow.rays",
               detail: "移动鼠标就能看到色名和放大镜。",
               permission: "需要录屏权限，仅在取色时读取屏幕。")
        option(.click, symbol: "eyedropper",
               detail: "点一下屏幕，查看颜色名称。",
               permission: "使用系统取色器，无需录屏权限。")
      }
      Picker("自动复制", selection: $format) {
        ForEach(CopyFormat.allCases.map(\.rawValue), id: \.self) { Text($0) }
      }
      .pickerStyle(.segmented)
      .help("选择「不复制」可保留剪贴板现有内容")
      HStack {
        Label("本机识别，不上传画面，不录音。", systemImage: "lock")
          .font(.callout)
        Spacer()
        Button("隐私与安全") { model.showPrivacy(fromChooser: true) }.buttonStyle(.link)
      }
      Divider()
      HStack {
        Text("点菜单栏的滴管，随时切换方式。")
          .font(.callout).foregroundStyle(.secondary)
        Spacer()
        Button(model.mode == nil ? "稍后再选" : "取消") { model.closeSettings() }
          .keyboardShortcut(.cancelAction)
      }
    }
    .padding(24).frame(width: 496).fixedSize(horizontal: false, vertical: true)
  }

  private func option(_ mode: PickupMode, symbol: String,
                      detail: String, permission: String) -> some View {
    let current = mode == model.mode
    return Button { model.chooseMode(mode) } label: {
      HStack(spacing: 14) {
        Image(systemName: symbol).font(.system(size: 22, weight: .medium))
          .foregroundStyle(Color.accentColor).frame(width: 44, height: 44)
          .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
        VStack(alignment: .leading, spacing: 6) {
          HStack(spacing: 8) {
            Text(mode.rawValue).font(.system(size: 17, weight: .semibold))
            if current { Label("当前", systemImage: "checkmark.circle.fill").font(.caption.bold()) }
          }
          Text(detail).fixedSize(horizontal: false, vertical: true)
          Text(permission).font(.callout).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        Spacer(minLength: 0)
        Image(systemName: "chevron.right").font(.headline).foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(16)
      .background(.background, in: RoundedRectangle(cornerRadius: 14))
      .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(
        current ? Color.accentColor : Color.primary.opacity(0.14), lineWidth: current ? 2 : 1))
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .combine)
    .accessibilityHint(mode == .live ? "查看实时取色设置或开始实时取色" : "直接开始单击取色")
  }
}

struct PrivacyView: View {
  @ObservedObject var model: AppModel
  let fromChooser: Bool
  @State private var confirmClear = false

  var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      Text("隐私与安全").font(.system(size: 23, weight: .bold))
      item("display", "实时取色能看到什么？",
           "取色期间，拾色在本机读取所连接显示器的画面，用于放大镜和色名识别。选好或取消后停止读取。不保存截图，不采集声音，不上传画面。")
      item("eyedropper", "单击取色无需录屏权限",
           "Mac 自带的取色器只把选中的颜色交给拾色。切换到单击取色不会自动撤销以前给过的权限。")
      item("clock", "保存在这台 Mac 上的内容",
           "记住取色偏好、最近 12 种颜色和取色时间。来源应用名默认不记录。关闭选项不会删除已有记录。")
      HStack {
        Toggle("记录来源应用名称", isOn: $model.saveSource).toggleStyle(.switch).controlSize(.small)
        Spacer()
        Button("清空历史（\(model.history.count)）") { confirmClear = true }
          .disabled(model.history.isEmpty)
          .alert("清空全部取色记录？", isPresented: $confirmClear) {
            Button("取消", role: .cancel) {}
            Button("清空", role: .destructive) { model.clearHistory() }
          } message: { Text("会同时移除已保存的来源应用名称。不会更改剪贴板。") }
      }.padding(.leading, 30)
      item("doc.on.clipboard", "剪贴板",
           "默认把色值复制到系统剪贴板。菜单栏的「自动复制」选「不复制」即可关闭。手动点击历史记录仍会复制。")
      item("switch.2", "如何关闭录屏权限？",
           "打开系统设置，在「隐私与安全性」的录屏列表里关掉「拾色」。以后仍可用单击取色。")
      Divider()
      HStack {
        Button("打开录屏设置") { model.openScreenCaptureSettings() }
        Spacer()
        Button(fromChooser ? "返回取色方式" : "完成") {
          if fromChooser { model.showModes() } else { model.closeSettings() }
        }.keyboardShortcut(.defaultAction)
      }
    }.padding(22).frame(width: 496).fixedSize(horizontal: false, vertical: true)
  }

  private func item(_ symbol: String, _ heading: String, _ text: String) -> some View {
    HStack(alignment: .top, spacing: 10) {
      Image(systemName: symbol).foregroundStyle(Color.accentColor).frame(width: 20)
      VStack(alignment: .leading, spacing: 4) {
        Text(heading).font(.headline)
        Text(text).fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}
