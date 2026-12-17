import Foundation

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ description: String) { errorDescription = description }
}

struct Device: Identifiable, Equatable {
    let serial: String
    let transport: String?
    let state: String
    let model: String
    var id: String { serial + "#" + (transport ?? "") }
    var online: Bool { state == "device" }
    var emulator: Bool { serial.hasPrefix("emulator-") }
    var title: String { emulator ? "Android 模拟器" : model }
    var status: String {
        switch state {
        case "device": return "已连接"
        case "unauthorized": return "等待授权"
        case "offline": return "离线"
        default: return "不可用"
        }
    }

    static func parse(_ output: String) -> [Device] {
        output.components(separatedBy: .newlines).compactMap { line in
            let parts = line.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            guard parts.count >= 2, !line.hasPrefix("List of"), !line.hasPrefix("*"),
                  !parts[0].hasPrefix("-") else { return nil }
            func field(_ key: String) -> String? {
                parts.first { $0.hasPrefix(key + ":") }.map { String($0.dropFirst(key.count + 1)) }
            }
            return Device(serial: parts[0], transport: field("transport_id"), state: parts[1],
                          model: field("model")?.replacingOccurrences(of: "_", with: " ") ?? parts[0])
        }
    }
}

struct PhoneApp: Identifiable {
    let id: String
    var name: String
    let system: Bool
    var icon: Data?
    var locale: String?
}

struct Inventory {
    let user: Int
    let version: String
    let systemLocale: String
    var apps: [PhoneApp]
    let fallback: Bool
}

struct Bridge {
    let adb: URL
    let helper: URL

    static let bundled = Bridge(
        adb: Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/adb"),
        helper: Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/AppList.jar")
    )

    // Run only from background tasks. Drain the pipe before waiting for large icon lists.
    func run(_ args: [String], timeout: Double = 15) throws -> String {
        let job = Process(), pipe = Pipe()
        job.executableURL = adb
        job.arguments = args
        job.standardOutput = pipe
        job.standardError = pipe
        job.standardInput = FileHandle.nullDevice
        try job.run()
        let timer = DispatchWorkItem { if job.isRunning { job.interrupt() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timer)
        defer { timer.cancel() }
        let bytes = pipe.fileHandleForReading.readDataToEndOfFile()
        job.waitUntilExit()
        let text = String(decoding: bytes, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        guard job.terminationStatus == 0 else {
            throw Problem(text.isEmpty ? "ADB 连接超时或中断，请重新连接设备。" : String(text.prefix(360)))
        }
        return text
    }

    func devices() throws -> [Device] { Device.parse(try run(["devices", "-l"])) }

    func target(_ device: Device) -> [String] {
        if let transport = device.transport { return ["-t", transport] }
        return ["-s", device.serial]
    }
    func shell(_ device: Device, _ command: String, timeout: Double = 15) throws -> String {
        try run(target(device) + ["shell", command], timeout: timeout)
    }

    static func validPackage(_ value: String) -> Bool {
        value.range(of: #"\A[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)*\z"#, options: .regularExpression) != nil
    }
    static func validTag(_ value: String) -> Bool {
        value.range(of: #"\A[a-zA-Z]{2,3}(-[A-Za-z0-9]{2,8})*\z"#, options: .regularExpression) != nil
    }

    static func preference(_ output: String) -> String? {
        guard output.hasPrefix("Locales for "), let start = output.lastIndex(of: "["), output.last == "]" else { return nil }
        let tags = output[output.index(after: start)...].dropLast().replacingOccurrences(of: " ", with: "")
        guard tags.isEmpty || tags.components(separatedBy: ",").allSatisfy(validTag) else { return nil }
        return tags
    }

    func metadata(_ device: Device, _ user: Int) throws -> [PhoneApp] {
        let path = "/data/local/tmp/applanguage-\(UUID().uuidString).jar"
        defer { _ = try? shell(device, "rm -f \(path)") }
        _ = try run(target(device) + ["push", helper.path, path])
        let command = "chmod 444 \(path) && CLASSPATH=\(path) app_process /system/bin AppList \(user)"
        let raw: String
        do {
            raw = try shell(device, command, timeout: 45)
        } catch {
            // Keep labels if the OEM graphics stack terminates the icon renderer.
            try Task.checkCancellation()
            raw = try shell(device, command + " labels")
        }
        return raw.split(separator: "\n").compactMap { line in
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard fields.count >= 4, fields[0] == "APP", Self.validPackage(String(fields[1])) else { return nil }
            return PhoneApp(id: String(fields[1]), name: String(fields[3]), system: fields[2] == "1",
                            icon: fields.count > 4 && !fields[4].isEmpty ? Data(base64Encoded: String(fields[4])) : nil)
        }
    }

    func packages(_ device: Device, _ user: Int) throws -> [PhoneApp] {
        let system = try shell(device, "pm list packages -s --user \(user)")
        let ids = Set(system.components(separatedBy: .newlines))
        let text = try shell(device, "cmd package query-activities --brief --components --user \(user) -a android.intent.action.MAIN -c android.intent.category.LAUNCHER")
        var seen = Set<String>()
        return text.components(separatedBy: .newlines).compactMap { line in
            guard let slash = line.firstIndex(of: "/") else { return nil }
            let pkg = String(line[..<slash])
            guard Self.validPackage(pkg), seen.insert(pkg).inserted else { return nil }
            return PhoneApp(id: pkg, name: pkg, system: ids.contains("package:" + pkg), icon: nil)
        }
    }

    func inventory(_ device: Device) throws -> Inventory {
        let info = try shell(device, "getprop ro.build.version.sdk; getprop ro.build.version.release; am get-current-user; am get-config | head -1")
            .components(separatedBy: .newlines)
        guard info.count >= 3, let api = Int(info[0]), let user = Int(info[2]), user >= 0 else {
            throw Problem("无法读取设备信息，请确认已允许 USB 调试。")
        }
        guard api >= 33 else { throw Problem("设备运行 Android \(info[1])，单独设置语言需要 Android 13 或更高版本。") }
        let config = info.last ?? ""
        let range = config.range(of: #"(?<=-)(?:[a-z]{2,3}-r[A-Z]{2}|b\+[A-Za-z+0-9]+)(?=[,-])"#, options: .regularExpression)
        let system = range.map { String(config[$0]).replacingOccurrences(of: "-r", with: "-")
            .replacingOccurrences(of: "b+", with: "").replacingOccurrences(of: "+", with: "-") } ?? ""
        var apps = (try? metadata(device, user)) ?? []
        let fallback = apps.isEmpty
        if fallback { apps = try packages(device, user) }
        guard !apps.isEmpty else { throw Problem("没有读到可启动应用，请检查设备调试权限。") }
        apps.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        // One shell per batch keeps USB round trips low. Only validated package IDs enter shell commands.
        for base in stride(from: 0, to: apps.count, by: 40) {
            try Task.checkCancellation()
            let end = min(base + 40, apps.count)
            let ids = apps[base..<end].map(\.id).joined(separator: " ")
            let raw = try shell(device, "for p in \(ids); do echo @pkg:$p; cmd locale get-app-locales $p --user \(user); done; true", timeout: 35)
            var current = ""
            var values: [String:String] = [:]
            for line in raw.components(separatedBy: .newlines) {
                if line.hasPrefix("@pkg:") { current = String(line.dropFirst(5)) }
                else if let value = Self.preference(line) { values[current] = value }
            }
            for i in base..<end { apps[i].locale = values[apps[i].id] }
        }
        return Inventory(user: user, version: info[1], systemLocale: system, apps: apps, fallback: fallback)
    }

    func set(_ device: Device, user: Int, package: String, tag: String) throws {
        guard user >= 0, Self.validPackage(package), tag.isEmpty || Self.validTag(tag) else {
            throw Problem("无效的包名或语言代码。")
        }
        let option = tag.isEmpty ? "" : " --locales \(tag)"
        let command = "cmd locale set-app-locales \(package) --user \(user)\(option)"
        let read = "cmd locale get-app-locales \(package) --user \(user)"
        let result = try shell(device, "[ \"$(am get-current-user)\" = \(user) ] && \(command) && \(read)")
        guard Self.preference(result) == tag else {
            throw Problem("未能确认修改，请刷新后核对设备、当前用户和调试权限。\n" + String(result.prefix(250)))
        }
    }
}
