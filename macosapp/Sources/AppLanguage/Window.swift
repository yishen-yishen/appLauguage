import SwiftUI

private let jade = Color(red: 0.025, green: 0.51, blue: 0.44)

@main struct AppLanguage: App {
    var body: some Scene {
        Window("应用语言", id: "main") {
            Home().frame(minWidth: 840, minHeight: 550).tint(jade)
        }
        .defaultSize(width: 1000, height: 680)
        .windowStyle(.hiddenTitleBar)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}

struct Home: View {
    @StateObject private var model = Model()
    @State private var help = false
    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 234).background(.bar)
            Divider()
            VStack(spacing: 0) {
                if let issue = model.issue {
                    empty("无法读取设备", issue, "exclamationmark.triangle")
                } else if let device = model.selected {
                    header(device)
                    if !device.online {
                        empty(device.status, device.state == "unauthorized" ? "请解锁手机，在 USB 调试提示中允许此电脑连接。" : "请检查数据线并重新连接设备。", "cable.connector")
                    } else if model.loading {
                        VStack(spacing: 14) { ProgressView(); Text("正在读取应用与语言偏好…").foregroundStyle(.secondary) }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let list = model.inventory {
                        apps(list, device)
                    }
                } else if model.scanning {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if model.devices.isEmpty {
                    empty("连接 Android 设备", "使用数据线连接手机，开启「开发者选项」中的 USB 调试，\n然后在手机上允许此电脑连接。", "iphone.gen3.radiowaves.left.and.right")
                } else {
                    empty("选择设备", "在左侧选择要管理的手机或模拟器。", "sidebar.left")
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .controlBackgroundColor))
        }
        .task {
            while !Task.isCancelled {
                await model.poll()
                try? await Task.sleep(for: .seconds(3))
            }
        }
        .alert("无法确认语言变更", isPresented: Binding(get: { model.failure != nil }, set: { if !$0 { model.failure = nil } })) {
            Button("好") { model.failure = nil }
        } message: { Text(model.failure ?? "") }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable().frame(width: 38, height: 38)
                Text("应用语言").font(.title2.bold())
            }.padding(.top, 35).padding(.horizontal, 10)
            HStack {
                Text("设备 · \(model.devices.count)").font(.headline).foregroundStyle(.secondary)
                Spacer()
                Button { Task { await model.poll() } } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.plain).help("重新检测设备")
            }.padding(.horizontal, 10).padding(.top, 12)
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(model.devices) { device in
                        let active = device.id == model.selected?.id
                        Button { model.select(device) } label: {
                            HStack(spacing: 10) {
                                Image(systemName: device.emulator ? "desktopcomputer" : "iphone.gen3")
                                    .font(.title2).frame(width: 25).foregroundStyle(active ? jade : .secondary)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(device.title).fontWeight(.semibold).lineLimit(1)
                                    Text(device.serial).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1)
                                    HStack(spacing: 5) {
                                        Circle().fill(device.online ? jade : .orange).frame(width: 6, height: 6)
                                        Text(device.status).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer(minLength: 0)
                            }.padding(11).background(active ? jade.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 11))
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain).help(device.serial).disabled(model.writing != nil)
                    }
                    if model.devices.isEmpty { Text("暂无设备").foregroundStyle(.secondary).padding() }
                }
            }
            Divider()
            Button { help.toggle() } label: { Label("连接与使用说明", systemImage: "questionmark.circle") }
                .buttonStyle(.plain).padding(.leading, 10)
                .popover(isPresented: $help, arrowEdge: .trailing) {
                    VStack(alignment: .leading, spacing: 13) {
                        Text("连接与使用说明").font(.title3.bold())
                        Text("1. 手机需运行 Android 13 或以上版本。开启 USB 调试，连接 Mac，在手机上允许调试。")
                        Text("2. 选择设备，搜索目标应用，点击右侧语言按钮。选择语言后立即生效，选择「跟随系统」可恢复默认。")
                        Text("目标应用需已安装对应语言资源。").bold()
                        Text("若界面未变化，请保存工作后重开目标应用。某些厂商会限制 ADB 修改权限。")
                        Link("查看授权排查指南 ↗", destination: URL(string: "https://priv-kit.pages.dev/guide/startup-tutorial#coloros")!)
                        Text("读取名称与图标时会临时运行清单助手，结束后删除。无需安装手机端工具。操作完成后可断开连接并关闭 USB 调试。").foregroundStyle(.secondary)
                    }.padding(22).frame(width: 350).fixedSize(horizontal: false, vertical: true)
                }
            VStack(alignment: .leading, spacing: 12) {
                Link(destination: URL(string: "mailto:yishen@mdashen.com")!) {
                    Label("yishen@mdashen.com", systemImage: "envelope")
                }
                Link(destination: URL(string: "https://github.com/yishen-yishen/appLauguage")!) {
                    Label("GitHub ↗", systemImage: "chevron.left.forwardslash.chevron.right")
                }
            }.font(.callout).padding(.leading, 10).padding(.bottom, 20)
        }.padding(.horizontal, 12)
    }

    private func empty(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        VStack(spacing: 15) {
            Image(systemName: icon).font(.system(size: 42)).foregroundStyle(jade)
            Text(title).font(.title2.bold())
            Text(subtitle).multilineTextAlignment(.center).lineSpacing(5).foregroundStyle(.secondary).textSelection(.enabled)
            Button("重新检测") { model.select(model.selected); Task { await model.poll() } }
        }.padding(30).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func header(_ device: Device) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 7) {
                Text(device.title).font(.system(size: 23, weight: .bold)).lineLimit(1)
                if let list = model.inventory {
                    Text("Android \(list.version)" + (list.systemLocale.isEmpty ? "" : "   ·   系统语言  " + Languages.label(list.systemLocale)))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button { model.select(device) } label: { Label("刷新", systemImage: "arrow.clockwise") }
                .disabled(model.loading || model.writing != nil).keyboardShortcut("r")
        }.padding(.horizontal, 26).padding(.top, 32).padding(.bottom, 22)
    }

    private func apps(_ list: Inventory, _ device: Device) -> some View {
        let filtered = model.filtered
        return VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("搜索应用名称或包名", text: $model.search).textFieldStyle(.plain)
                if !model.search.isEmpty {
                    Button { model.search = "" } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain)
                }
            }.padding(10).background(.quaternary.opacity(0.65), in: RoundedRectangle(cornerRadius: 9)).padding(.horizontal, 26)
            HStack(spacing: 18) {
                Text("应用 · \(filtered.count)").fontWeight(.semibold)
                Spacer()
                Toggle("显示系统应用", isOn: $model.showSystem)
                Toggle("仅看已指定语言", isOn: $model.customized)
            }.toggleStyle(.checkbox).padding(.horizontal, 26).padding(.vertical, 17)
            Divider()
            if filtered.isEmpty {
                ContentUnavailableView("没有匹配的应用", systemImage: "magnifyingglass", description: Text("请调整筛选条件或搜索词。"))
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filtered) { app in
                            AppRow(app: app, busy: model.writing == app.id) { tag in
                                model.apply(app, tag, revisionDevice: device.id)
                            }.disabled(model.writing != nil)
                            Divider().padding(.leading, 54)
                        }
                    }.padding(.horizontal, 26)
                }.id(device.id)
            }
            Divider()
            HStack(spacing: 7) {
                Image(systemName: model.success == nil ? "info.circle" : "checkmark.circle.fill").foregroundStyle(jade)
                Text(model.success ?? (model.loadingArtwork ? "正在补全应用名称和图标…" : list.fallback ? "兼容模式 · 部分应用可能仅显示包名。" : "目标应用需支持所选语言。若未生效，请重新打开目标应用。"))
                    .lineLimit(2).foregroundStyle(.secondary)
                Spacer()
                if model.success != nil {
                    Button { model.success = nil } label: { Image(systemName: "xmark") }.buttonStyle(.plain)
                }
            }.font(.callout).padding(.horizontal, 26).padding(.vertical, 13)
        }
    }
}

struct AppRow: View {
    let app: PhoneApp
    let busy: Bool
    let choose: (String) -> Void
    @State private var presented = false
    var body: some View {
        HStack(spacing: 13) {
            if let data = app.icon, let icon = NSImage(data: data) {
                Image(nsImage: icon).resizable().frame(width: 40, height: 40)
            } else {
                Image(systemName: "app.dashed").font(.largeTitle).frame(width: 40, height: 40).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(app.name).font(.system(size: 14, weight: .medium)).lineLimit(1)
                if app.name != app.id { Text(app.id).font(.callout).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle) }
            }
            Spacer()
            if busy { ProgressView().controlSize(.small) }
            Button { presented = true } label: {
                HStack {
                    Text(Languages.label(app.locale)).lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                }.frame(minWidth: 101).padding(.horizontal, 9).padding(.vertical, 7)
                    .background(jade.opacity(app.locale?.isEmpty == false ? 0.14 : 0.055), in: RoundedRectangle(cornerRadius: 8))
                    .contentShape(Rectangle())
            }.buttonStyle(.plain).foregroundStyle(app.locale?.isEmpty == false ? jade : Color.primary)
                .help(app.locale ?? "未能读取当前语言")
                .popover(isPresented: $presented) {
                    PickerPanel(app: app) { tag in presented = false; choose(tag) }
                }
        }.padding(.vertical, 14).help(app.id)
    }
}

struct PickerPanel: View {
    let app: PhoneApp
    let choose: (String) -> Void
    @State private var query = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(app.name).font(.headline).lineLimit(1)
            TextField("搜索语言、地区或代码", text: $query).textFieldStyle(.roundedBorder)
            option("", "跟随系统")
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    let items = (Languages.common.map { ($0, Languages.label($0)) } + Languages.all).filter {
                        query.isEmpty || $0.0.localizedCaseInsensitiveContains(query) || $0.1.localizedCaseInsensitiveContains(query)
                    }
                    if items.isEmpty { Text("未找到语言").foregroundStyle(.secondary).padding() }
                    ForEach(items, id: \.0) { code, name in option(code, name) }
                }
            }.id(query)
        }.padding(15).frame(width: 310, height: 428)
    }
    func option(_ tag: String, _ label: String) -> some View {
        Button { choose(tag) } label: {
            HStack {
                Text(label)
                Spacer()
                Text(tag).font(.caption.monospaced()).foregroundStyle(.secondary)
                if app.locale == tag { Image(systemName: "checkmark").foregroundStyle(jade) }
            }.padding(7).background(app.locale == tag ? jade.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
