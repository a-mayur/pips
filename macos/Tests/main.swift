// Self-check for the update logic in Sources/UpdateCheck.swift. CI runs:
// swiftc Sources/UpdateCheck.swift Tests/main.swift -o build/tests && build/tests
precondition(isNewer("1.0.10", than: "1.0.9"))
precondition(isNewer("1.1", than: "1.0.9"))
precondition(!isNewer("1.0.1", than: "1.0.1"))
precondition(!isNewer("1.0.0", than: "1.0.1"))
precondition(expectedHash("aaa  Pips.dmg\nbbb  Pips.zip\nccc  pips.exe\n", "Pips.zip") == "bbb")
precondition(expectedHash("bbb *Pips.zip\n", "Pips.zip") == "bbb")
precondition(expectedHash("bbb  Pips.zip\n", "missing") == nil)
precondition(!releaseKey.isEmpty, "run tools/new-release-key.sh once to set the release signing key")
print("update logic: ok")
