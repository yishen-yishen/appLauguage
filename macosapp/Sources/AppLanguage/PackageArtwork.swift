import Foundation

// Independent of app_process. Only query public resources from installed packages.
extension Bridge {
    struct Artwork {
        let name: String?
        let icon: Data?
    }

    func artwork(_ device: Device, user: Int, ids: [String]) throws -> [String: Artwork] {
        guard user >= 0, !ids.isEmpty, ids.allSatisfy(Self.validPackage) else {
            throw Problem("无效的应用信息")
        }
        let command = #"""
        for p in \#(ids.joined(separator: " ")); do
          label=$(cmd overlay lookup --user \#(user) "$p" "$p:string/app_name" 2>/dev/null | head -1)
          case "$label" in Error:*|Exception*|res/*) label="";; esac
          apk=$(pm path --user \#(user) "$p" 2>/dev/null | head -1 | cut -d: -f2-)
          printf 'PKG\t%s\t%s\t' "$p" "$(printf '%s' "$label" | base64 | tr -d '\r\n')"
          if [ -r "$apk" ]; then
            entry=$(unzip -l "$apk" 2>/dev/null | awk '
              $1 <= 524288 && $4 ~ /^res\/(mipmap|drawable)-[a-z]+(-v4)?\/(ic_launcher|ic_launcher_round|app_icon|icon_launcher|icon)\.(png|webp)$/ {
                score = ($4 ~ /\/ic_launcher\./ ? 30 : ($4 ~ /\/ic_launcher_round\./ ? 20 : 10))
                score += ($4 ~ /-xxhdpi-/ ? 5 : ($4 ~ /-xhdpi-/ ? 4 : ($4 ~ /-xxxhdpi-/ ? 3 : 1)))
                if (score > best) { best=score; path=$4 }
              } END {print path}')
            if [ -n "$entry" ]; then
              unzip -p "$apk" "$entry" 2>/dev/null | head -c 524288 | base64 | tr -d '\r\n'
            fi
          fi
          echo
        done
        """#
        let output = try shell(device, command, timeout: 25)
        return Self.parseArtwork(output, ids: Set(ids))
    }

    static func parseArtwork(_ text: String, ids: Set<String>) -> [String: Artwork] {
        var result = [String: Artwork]()
        for line in text.components(separatedBy: .newlines) {
            let fields = line.components(separatedBy: "\t")
            guard fields.count >= 2, fields[0] == "PKG", ids.contains(fields[1]) else { continue }
            let raw = fields.count > 2 ? Data(base64Encoded: fields[2]) : nil
            let name = raw.flatMap { String(data: $0, encoding: .utf8) }?
                .components(separatedBy: " -> ").last?.trimmingCharacters(in: .whitespacesAndNewlines)
            let image = fields.count > 3 && !fields[3].isEmpty ? Data(base64Encoded: fields[3]) : nil
            result[fields[1]] = Artwork(name: name?.isEmpty == false ? name : nil, icon: image)
        }
        return result
    }
}
