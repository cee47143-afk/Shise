import SwiftUI
import ColorLensCore

struct MenuContentView: View {
  @ObservedObject var model: AppModel
  @AppStorage("copyFormat") private var format = "HEX"
  @AppStorage("showResult") private var showResult = true
  @State private var confirmClear = false
  @State private var details = false
  @State private var preferences = false

  var body: some View {
    VStack(spacing: 0) {
      HStack {
        Text("拾色").font(.headline)
        Spacer()
        Button { model.showModes() } label: {
          HStack(spacing: 5) {
            Text(model.mode?.rawValue ?? "选择方式")
            Image(systemName: "chevron.up.chevron.down").font(.caption)
          }
        }.buttonStyle(.plain).foregroundStyle(.secondary).help("切换取色方式")
          .accessibilityLabel("切换取色方式，当前" + (model.mode?.rawValue ?? "未选择"))
        Button { preferences.toggle(); details = false } label: {
          Image(systemName: "gearshape").frame(width: 24, height: 24)
        }.buttonStyle(.borderless).help("取色设置").accessibilityLabel("取色设置")
          .accessibilityValue(preferences ? "已展开" : "已收起")
      }.padding(.horizontal, 18).padding(.top, 12)
      VStack(spacing: 16) {
        if let latest = model.latest {
          result(latest)
        } else {
          VStack(spacing: 8) {
            Image(systemName: "eyedropper").font(.system(size: 30)).foregroundStyle(.tint)
            Text("想知道这是什么颜色？").font(.title3.weight(.semibold))
            Text(model.mode == .click ? "开始取色后，点一下目标就能看到色名。" :
                  (model.mode == .live ? "移动鼠标看色名，单击保存。" : "先选一种取色方式，之后随时可以切换。"))
              .foregroundStyle(.secondary).font(.callout)
          }.padding(.vertical, 8)
        }
        Button(action: model.beginSampling) {
          HStack {
            Label(model.isSampling ? "正在取色…" : (model.mode == nil ? "选择取色方式" : "开始取色"),
                  systemImage: "eyedropper")
            Spacer()
            if model.hotKeyIsAvailable { Text("⌥⌘C").font(.callout.weight(.medium)) }
          }.frame(maxWidth: .infinity).padding(.vertical, 3)
        }.buttonStyle(.borderedProminent).controlSize(.large).disabled(model.isSampling)
        if !model.hotKeyIsAvailable {
          Text("快捷键被占用，请用上方按钮取色。").font(.callout)
        }
      }.padding(18)
      if preferences {
        Divider()
        VStack(alignment: .leading, spacing: 12) {
            Picker("自动复制", selection: $format) {
              ForEach(CopyFormat.allCases.map(\.rawValue), id: \.self) { Text($0) }
            }.pickerStyle(.segmented)
            Toggle("短暂显示取色结果", isOn: $showResult).toggleStyle(.switch).controlSize(.small)
        }.padding(18)
      }
      if model.history.count > 1 {
        Divider()
        HStack {
          Text("最近取色").font(.callout.weight(.medium)).foregroundStyle(.secondary)
          Spacer()
          Button("清空") { confirmClear = true }.buttonStyle(.borderless).font(.callout)
            .alert("清空全部取色记录？", isPresented: $confirmClear) {
              Button("取消", role: .cancel) {}
              Button("清空", role: .destructive) { model.clearHistory() }
            }
        }.padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 5)
        ScrollView {
          VStack(spacing: 0) {
            ForEach(model.history.dropFirst()) { sample in
              Button { model.copyHistory(sample) } label: {
                HStack(spacing: 10) {
                  swatch(sample.color, size: 24)
                  Text(sample.description.conversationalName).lineLimit(1)
                  Spacer()
                  Text(sample.color.hex).font(.system(.callout, design: .monospaced)).foregroundStyle(.secondary)
                }.padding(.horizontal, 8).frame(height: 36).contentShape(Rectangle())
              }.buttonStyle(QuietRow()).padding(.horizontal, 10).help("点击复制 " + (format == "不复制" ? "HEX" : format))
            }
          }
        }.frame(height: CGFloat(min(model.history.count - 1, details || preferences ? 1 : 3)) * 36)
          .padding(.bottom, 8)
      }
      Divider()
      HStack {
        Button { model.showPrivacy() } label: { Label("隐私与安全", systemImage: "hand.raised") }
        Spacer()
        Text("v" + appVersion).foregroundStyle(.secondary).font(.caption)
        Divider().frame(height: 12).padding(.horizontal, 4)
        Button("退出", action: model.quit)
      }.buttonStyle(.borderless).font(.callout).padding(.horizontal, 17).frame(height: 40)
    }
    .frame(width: 356)
    .fixedSize(horizontal: false, vertical: true)
    .background(.regularMaterial)
  }

  private func result(_ sample: ColorSample) -> some View {
    let d = sample.description
    return VStack(alignment: .leading, spacing: 14) {
      HStack(spacing: 16) {
        swatch(sample.color, size: 88)
        VStack(alignment: .leading, spacing: 5) {
          Text(d.conversationalName).font(.system(size: 23, weight: .semibold))
            .lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
          Text("接近" + d.nearestCommonName).foregroundStyle(.secondary)
          HStack {
            copyLine("HEX", sample.color.hex, compact: true)
            Spacer(minLength: 2)
            Button {
              details.toggle()
              preferences = false
            } label: {
              Image(systemName: details ? "chevron.up.circle.fill" : "chevron.down.circle")
                .font(.system(size: 16)).frame(width: 26, height: 26)
            }.buttonStyle(.borderless).help("颜色详情与其他复制格式")
              .accessibilityLabel("颜色详情与其他复制格式")
              .accessibilityValue(details ? "已展开" : "已收起")
          }
        }
      }
      if details {
        VStack(alignment: .leading, spacing: 6) {
          Text("主色 " + d.basicName + " · " + d.tone)
          if let source = sample.sourceApplication {
            Text("来自 " + source).lineLimit(2)
          }
          if model.history.count > 1 {
            Label(sample.color.comparison(with: model.history[1].color), systemImage: "arrow.left.arrow.right")
          }
          copyLine("中文名", d.conversationalName)
          copyLine("RGB", sample.color.rgbText)
          copyLine("HSL", sample.color.hslText)
        }.font(.callout)
      }
    }
  }

  private func swatch(_ color: ColorValue, size: CGFloat) -> some View {
    let shape = RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
    return shape.fill(color.swiftUIColor).frame(width: size, height: size)
      .overlay(shape.strokeBorder(.primary.opacity(0.14), lineWidth: 1)).accessibilityHidden(true)
  }

  private func copyLine(_ label: String, _ value: String, compact: Bool = false) -> some View {
    Button { model.copy(value) } label: {
      HStack(spacing: 7) {
        if !compact { Text(label).foregroundStyle(.secondary).font(.callout) }
        Text(value).font(.system(.body, design: .monospaced)).lineLimit(1).minimumScaleFactor(0.8)
        if !compact { Spacer(minLength: 0) }
        if model.copiedValue == value {
          Label("已复制", systemImage: "checkmark").font(.caption)
        } else if model.failedCopy == value {
          Label("复制失败", systemImage: "exclamationmark.triangle").font(.caption)
        } else {
          Image(systemName: "doc.on.doc").foregroundStyle(.secondary)
        }
      }.padding(.horizontal, compact ? 4 : 8).frame(height: compact ? 26 : 30)
        .contentShape(Rectangle())
    }.buttonStyle(QuietRow()).padding(.leading, compact ? -4 : 0).help("复制" + label)
      .accessibilityHint("复制" + label)
  }
}

private struct QuietRow: ButtonStyle {
  @State private var hovering = false
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .background(Color.primary.opacity(configuration.isPressed ? 0.14 : hovering ? 0.07 : 0),
                  in: RoundedRectangle(cornerRadius: 6, style: .continuous))
      .onHover { hovering = $0 }
  }
}
