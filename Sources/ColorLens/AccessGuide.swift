import AppKit
import SwiftUI

struct AccessGuide: View {
  @ObservedObject var model: AppModel
  let failed: Bool
  @State private var ready = CGPreflightScreenCaptureAccess()
  @State private var more = false

  private var title: String {
    if ready { return failed ? "实时预览暂时没能启动" : "可以实时取色了" }
    return failed ? "实时取色未成功" : "设置实时取色"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Button("‹  返回取色方式") { model.showModes() }.buttonStyle(.link)
      Label(title, systemImage: ready ? "eyedropper" : "cursorarrow.rays")
        .font(.system(size: 21, weight: .semibold))
      Text(ready
        ? (failed ? "已检测到屏幕权限。请重开拾色后再试，或先改用单击取色。" : "移动鼠标预览颜色，单击确认，按 Esc 退出。")
        : "实时取色需要读取屏幕。拾色不录音，不保存截图。")
        .fixedSize(horizontal: false, vertical: true)
      if !ready {
        VStack(alignment: .leading, spacing: 9) {
          step(1, "点「打开系统设置」", "如果 Mac 已经弹出「录屏」提示，点提示里的同名按钮就行。", "gearshape")
          Button("打开系统设置") { model.openScreenCaptureSettings() }
            .buttonStyle(.borderedProminent).controlSize(.large).padding(.leading, 32)
          Divider()
          step(2, "找到「拾色」这一行，点右边的开关", "圆点在右边就已经开了，不用再点。", "switch.2")
          HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 26, height: 26)
            Text("拾色").fontWeight(.medium)
            Text("示意图").font(.caption).foregroundStyle(.secondary)
            Spacer()
            switchExample(false)
            Image(systemName: "arrow.right").accessibilityHidden(true)
            switchExample(true)
          }.padding(9).background(.background, in: RoundedRectangle(cornerRadius: 8))
            .padding(.leading, 32).accessibilityElement(children: .ignore)
            .accessibilityLabel("开关示意，圆点在左边为关闭，在右边为开启")
          Divider()
          step(3, "如果 Mac 让你确认身份", "只在 Mac 系统弹窗里按指纹或输入这台电脑的登录密码。若要求管理员，请找管理员。没弹窗就跳过。", "touchid")
          Divider()
          step(4, "回来试一试", "看到「退出并重新打开」就点它，再按 ⌥⌘C。没看到就点下面的「验证并取色」。鼠标旁出现色名就成功了。", "cursorarrow.rays")
        }.padding(14).background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        Button("没找到开关，或打开后仍不能用？") { more = true }.buttonStyle(.link).popover(isPresented: $more) { VStack(alignment: .leading) {
          Text("打开「系统设置」→「隐私与安全性」，查找「录屏与系统录音」、「屏幕录制」或「屏幕与系统音频录制」。\n\n没有拾色？点 ＋，在「应用程序」里选「拾色」。没有 ＋ 就点下方「开启实时预览」。\n\n更新后开关已经打开？先点「验证并取色」。仍失败时，退出拾色，仅移除列表中的拾色，再用 ＋ 添加「应用程序」中的拾色，按提示重新打开。")
            .fixedSize(horizontal: false, vertical: true).padding(.vertical, 4)
          Button("开启实时预览") {
            _ = CGRequestScreenCaptureAccess()
            refresh()
          }
          }.padding().frame(width: 310)
        }
        HStack {
          Button("验证并取色") { model.verifyCapture() }.buttonStyle(.borderedProminent)
          Text("可能出现 Mac 授权提示").font(.caption)
        }.controlSize(.large)
      } else {
        Button(failed ? "再试一次" : "开始实时取色") { model.verifyCapture() }
          .buttonStyle(.borderedProminent).controlSize(.large)
      }
      Divider()
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text("无需录屏权限").font(.headline)
          Text("单击目标后显示色名。以后可在菜单栏切换。")
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        Spacer()
        Button("改用单击取色") { model.chooseMode(.click) }.controlSize(.large)
      }
    }.padding(22).frame(width: 496).fixedSize(horizontal: false, vertical: true)
      .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh() }
  }

  private func switchExample(_ on: Bool) -> some View {
    HStack(spacing: 5) {
      Capsule().fill(on ? Color.accentColor : Color.secondary)
        .frame(width: 36, height: 22)
        .overlay(alignment: on ? .trailing : .leading) { Circle().fill(.white).padding(2) }
      Text(on ? "已开" : "未开").font(.caption.bold())
    }
  }

  private func refresh() {
    guard model.mode == .live, model.guideIsVisible else { return }
    ready = CGPreflightScreenCaptureAccess()
  }

  private func step(_ n: Int, _ name: String, _ detail: String, _ icon: String) -> some View {
    HStack(alignment: .top, spacing: 10) {
      Text(String(n)).font(.headline).frame(width: 22, height: 22)
        .background(.primary.opacity(0.1), in: Circle())
      VStack(alignment: .leading, spacing: 4) {
        Label(name, systemImage: icon).font(.headline)
        Text(detail).fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}
