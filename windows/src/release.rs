//! Update checks that need no Windows API: version order, checksum lookup, signature format.
//! Kept separate so they can be tested on any machine: `rustc --test src/release.rs`.

/// Public half of the release signing key (SubjectPublicKeyInfo DER, base64). The private half never
/// leaves the maintainer's machine, so a stolen GitHub token cannot ship an update. Set it once with
/// tools/new-release-key.sh; a test fails while it is empty.
pub const RELEASE_KEY: &str = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEXJl6u/vhO5EHhxsn+9SISU8baJ6YaItP3d1tXQ7Eas2nSbQ4BkaGX93RqisTYetCbvHdARqoHAFyJOL5TI6hHA==";

/// "1.0.10" is newer than "1.0.9"; missing parts count as 0.
pub fn is_newer(a: &str, b: &str) -> bool {
    let parts = |s: &str| s.split('.').map(|p| p.parse::<u64>().unwrap_or(0)).collect::<Vec<_>>();
    let (x, y) = (parts(a), parts(b));
    for i in 0..x.len().max(y.len()) {
        let (p, q) = (x.get(i).copied().unwrap_or(0), y.get(i).copied().unwrap_or(0));
        if p != q {
            return p > q;
        }
    }
    false
}

/// The hash for `name` in `sha256sum` output ("<hash>  <name>" per line).
pub fn expected_hash<'a>(sums: &'a str, name: &str) -> Option<&'a str> {
    sums.lines().find_map(|line| {
        let mut parts = line.split_whitespace();
        let (hash, file) = (parts.next()?, parts.next()?);
        (file.trim_start_matches('*') == name).then_some(hash)
    })
}

/// DER `SEQUENCE { INTEGER r, INTEGER s }` to the fixed 64-byte r||s form Windows verifies.
pub fn der_to_raw(der: &[u8]) -> Option<[u8; 64]> {
    if der.first() != Some(&0x30) || der.get(1).map(|&l| l as usize + 2) != Some(der.len()) {
        return None;
    }
    let mut out = [0u8; 64];
    let mut i = 2;
    for half in out.chunks_mut(32) {
        if der.get(i) != Some(&0x02) {
            return None;
        }
        let len = *der.get(i + 1)? as usize;
        let int = der.get(i + 2..i + 2 + len)?;
        let int = &int[int.iter().take_while(|&&b| b == 0).count()..]; // drop the sign padding byte
        if int.len() > 32 {
            return None;
        }
        half[32 - int.len()..].copy_from_slice(int);
        i += 2 + len;
    }
    (i == der.len()).then_some(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn versions_compare_numerically() {
        assert!(is_newer("1.0.10", "1.0.9"));
        assert!(is_newer("1.1", "1.0.9"));
        assert!(!is_newer("1.0.1", "1.0.1"));
        assert!(!is_newer("1.0.0", "1.0.1"));
    }

    #[test]
    fn release_key_is_set() {
        assert!(!RELEASE_KEY.is_empty(), "run tools/new-release-key.sh once to set the release signing key");
    }

    #[test]
    fn der_signature_converts_to_raw() {
        // generated with: openssl dgst -sha256 -sign key.pem (r has a sign padding byte, s does not)
        let der = hex(DER_SIGNATURE);
        assert_eq!(der_to_raw(&der).map(|r| r.to_vec()), Some(hex(RAW_SIGNATURE)));
        assert_eq!(der_to_raw(&der[..der.len() - 1]), None); // truncated
        assert_eq!(der_to_raw(&[0x31, 0x00]), None); // not a SEQUENCE
    }

    const DER_SIGNATURE: &str = "3045022100c56ad98b07c57117c351378c09c91146907f14c13b9286cfa0e7165cf1d6c5290220208e5f9fc68492d41675cb32332692d82fe656dcae5df7811cfe4a85abdd7221";
    const RAW_SIGNATURE: &str = "c56ad98b07c57117c351378c09c91146907f14c13b9286cfa0e7165cf1d6c529208e5f9fc68492d41675cb32332692d82fe656dcae5df7811cfe4a85abdd7221";

    fn hex(s: &str) -> Vec<u8> {
        (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap()).collect()
    }

    #[test]
    fn finds_hash_in_sha256sum_output() {
        let sums = "aaa  Pips.dmg\nbbb  Pips.zip\nccc  pips.exe\n";
        assert_eq!(expected_hash(sums, "pips.exe"), Some("ccc"));
        assert_eq!(expected_hash(sums, "missing"), None);
    }
}
