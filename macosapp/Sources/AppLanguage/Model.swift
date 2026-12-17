import SwiftUI

enum Languages {
    static let common = ["zh-CN", "zh-TW", "zh-HK", "en-US", "en-GB", "ja-JP", "ko-KR", "fr-FR", "de-DE", "es-ES"]
    static let all: [(String, String)] = {
        let codes = Set(Locale.availableIdentifiers.map { $0.replacingOccurrences(of: "_", with: "-") }
            .filter { Bridge.validTag($0) }).subtracting(common)
        return codes.map { ($0, label($0)) }.sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }
    }()
    static func label(_ tag: String?) -> String {
        guard let tag else { return "未能读取" }
        if tag.isEmpty { return "跟随系统" }
        if tag.contains(",") { return tag.components(separatedBy: ",").map { label($0) }.joined(separator: "、") }
        switch tag {
        case "zh-CN": return "简体中文"
        case "zh-TW": return "繁體中文（台灣）"
        case "zh-HK": return "繁體中文（香港）"
        case "en-US": return "英语（美国）"
        case "en-GB": return "英语（英国）"
        case "ja-JP": return "日语"
        case "ko-KR": return "韩语"
        default: return Locale(identifier: "zh_CN").localizedString(forIdentifier: tag) ?? tag
        }
    }
}

@MainActor final class Model: ObservableObject {
    @Published var devices: [Device] = []
    @Published var selected: Device?
    @Published var inventory: Inventory?
    @Published var search = ""
    @Published var showSystem = false
    @Published var customized = false
    @Published var loading = false
    @Published var loadingArtwork = false
    @Published var writing: String?
    @Published var issue: String?
    @Published var failure: String?
    @Published var success: String?
    @Published var scanning = true
    private let bridge = Bridge.bundled
    private var pending: Task<Void, Never>?
    private var revision = 0
    private var checking = false

    var filtered: [PhoneApp] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return (inventory?.apps ?? []).filter { app in
            (showSystem || !app.system) && (!customized || app.locale?.isEmpty == false) &&
            (query.isEmpty || app.name.localizedCaseInsensitiveContains(query) || app.id.localizedCaseInsensitiveContains(query))
        }
    }

    func poll() async {
        guard !checking else { return }
        checking = true
        defer { checking = false; scanning = false }
        do {
            let current = try await Task.detached { [bridge] in try bridge.devices() }.value
            if devices != current { devices = current }
            if let old = selected {
                if let found = current.first(where: { $0.id == old.id }) {
                    if old != found { select(found) }
                } else {
                    select(current.first { $0.serial == old.serial })
                }
            } else if current.count == 1 { select(current.first) }
            else if current.isEmpty { issue = nil }
        } catch {
            devices = []
            select(nil)
            issue = "ADB 连接失败。\n" + error.localizedDescription
        }
    }

    func select(_ device: Device?) {
        if selected?.id != device?.id {
            search = ""
            customized = false
            showSystem = false
        }
        selected = device
        revision += 1
        let version = revision
        pending?.cancel()
        loadingArtwork = false
        inventory = nil
        issue = nil
        success = nil
        writing = nil
        loading = device?.online == true
        guard let device, device.online else { return }
        let request = Task.detached(priority: .userInitiated) { [bridge] in try bridge.inventory(device) }
        pending = Task {
            let result = await withTaskCancellationHandler(operation: { await request.result }, onCancel: { request.cancel() })
            guard revision == version else { return }
            loading = false
            switch result {
            case .success(let list):
                inventory = list
                await fillArtwork(list, device: device, version: version)
            case .failure(let error): issue = error.localizedDescription
            }
        }
    }

    // Show the list immediately, then enrich missing rows without blocking language changes.
    private func fillArtwork(_ list: Inventory, device: Device, version: Int) async {
        // Repeated identical images across unrelated packages are usually an OEM placeholder.
        let groups = Dictionary(grouping: list.apps.compactMap { $0.system ? nil : $0.icon }, by: { $0 })
        let repeated = Set(groups.filter { $0.value.count >= 3 }.keys)
        let missing = list.apps.filter {
            $0.icon == nil || $0.name == $0.id || (!$0.system && $0.icon.map(repeated.contains) == true)
        }
        var ids = (missing.filter { !$0.system } + missing.filter { $0.system }).map(\.id)
        guard !ids.isEmpty else { return }
        loadingArtwork = true
        defer { if revision == version { loadingArtwork = false } }
        while !ids.isEmpty {
            guard revision == version, !Task.isCancelled else { return }
            let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
            if !query.isEmpty {
                ids = ids.filter { $0.localizedCaseInsensitiveContains(query) } +
                      ids.filter { !$0.localizedCaseInsensitiveContains(query) }
            }
            let batch = Array(ids.prefix(6))
            ids.removeFirst(batch.count)
            let updates = await Task.detached(priority: .utility) { [bridge] in
                try? bridge.artwork(device, user: list.user, ids: batch)
            }.value
            guard revision == version, !Task.isCancelled, var current = inventory else { return }
            guard let updates else { continue }
            for index in current.apps.indices {
                guard let update = updates[current.apps[index].id] else { continue }
                if current.apps[index].name == current.apps[index].id, let name = update.name {
                    current.apps[index].name = name
                }
                if let replacement = update.icon,
                   current.apps[index].icon == nil || current.apps[index].icon.map(repeated.contains) == true {
                    current.apps[index].icon = replacement
                }
            }
            inventory = current
        }
        inventory?.apps.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func apply(_ app: PhoneApp, _ tag: String, revisionDevice: String) {
        guard let device = selected, device.id == revisionDevice, let user = inventory?.user,
              writing == nil, app.locale != tag else { return }
        writing = app.id
        success = nil
        let version = revision
        Task {
            let result = await Task.detached(priority: .userInitiated) { [bridge] in
                try bridge.set(device, user: user, package: app.id, tag: tag)
            }.result
            guard version == revision else { return }
            writing = nil
            switch result {
            case .success:
                if let index = inventory?.apps.firstIndex(where: { $0.id == app.id }) {
                    inventory?.apps[index].locale = tag
                }
                success = "\(app.name) 已设为\(Languages.label(tag))"
            case .failure(let error): failure = error.localizedDescription
            }
        }
    }
}
