import Foundation

/// Public half of the release signing key (SubjectPublicKeyInfo DER, base64). The private half never
/// leaves the maintainer's machine, so a stolen GitHub token cannot ship an update. Set it once with
/// tools/new-release-key.sh; macos/Tests fails while it is empty.
let releaseKey = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEXJl6u/vhO5EHhxsn+9SISU8baJ6YaItP3d1tXQ7Eas2nSbQ4BkaGX93RqisTYetCbvHdARqoHAFyJOL5TI6hHA=="

/// "1.0.10" is newer than "1.0.9"; missing parts count as 0.
func isNewer(_ a: String, than b: String) -> Bool {
    let x = a.split(separator: ".").map { Int($0) ?? 0 }
    let y = b.split(separator: ".").map { Int($0) ?? 0 }
    for i in 0..<max(x.count, y.count) {
        let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
        if p != q { return p > q }
    }
    return false
}

/// The hash for `name` in `sha256sum` output ("<hash>  <name>" per line).
func expectedHash(_ sums: String, _ name: String) -> String? {
    for line in sums.split(separator: "\n") {
        let parts = line.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count >= 2 else { continue }
        let file = parts[1].hasPrefix("*") ? parts[1].dropFirst() : parts[1]
        if file == name[...] { return String(parts[0]) }
    }
    return nil
}
