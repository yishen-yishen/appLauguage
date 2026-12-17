import Foundation

// Explicitly opt in with an emulator serial. Only the project's demo package is modified.
@main struct Smoke {
    static func main() throws {
        let root = URL(fileURLWithPath: "build/应用语言.app/Contents")
        let adb = Bridge(adb: root.appendingPathComponent("Helpers/adb"), helper: root.appendingPathComponent("Resources/AppList.jar"))
        let args = CommandLine.arguments
        guard args.count == 2, let phone = try adb.devices().first(where: { $0.emulator && $0.online && $0.serial == args[1] }) else {
            throw Problem("Specify a connected emulator serial.")
        }
        let original = try adb.inventory(phone)
        let pkg = "demo.language"
        guard let app = original.apps.first(where: { $0.id == pkg }), let initial = app.locale, !initial.contains(",") else {
            throw Problem("Install Language Demo and ensure it has a readable single locale first.")
        }
        print("Android",original.version,original.systemLocale,"apps",original.apps.count,"name",app.name,"icon bytes",app.icon?.count ?? 0)
        do {
            for tag in ["zh-CN", ""] {
                try adb.set(phone, user: original.user, package: pkg, tag: tag)
                let refreshed = try adb.inventory(phone)
                guard refreshed.apps.first(where: { $0.id == pkg })?.locale == tag,
                      refreshed.systemLocale == original.systemLocale else { throw Problem("Readback mismatch") }
                print("Verified",tag.isEmpty ? "system default" : tag)
            }
        } catch {
            try adb.set(phone, user: original.user, package: pkg, tag: initial)
            throw error
        }
        if !initial.isEmpty { try adb.set(phone, user: original.user, package: pkg, tag: initial) }
        print("Original setting restored.")
    }
}
