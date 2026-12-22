#!/bin/bash
# One-time setup: creates the release signing key and puts its public half into both apps.
# The private key stays on this machine (default ~/.pips/release-key.pem). Never commit it;
# anyone who has it can ship updates to every Pips user.
# Usage: tools/new-release-key.sh [private-key-path]
set -euo pipefail
cd "$(dirname "$0")/.."

KEY="${1:-$HOME/.pips/release-key.pem}"
if [ -e "$KEY" ]; then
  echo "$KEY already exists; not overwriting it." >&2
  exit 1
fi
mkdir -p "$(dirname "$KEY")"
(umask 077 && openssl ecparam -name prime256v1 -genkey -noout -out "$KEY")
PUBLIC=$(openssl ec -in "$KEY" -pubout -outform DER 2>/dev/null | base64 | tr -d '\n')

perl -pi -e "s|^pub const RELEASE_KEY: &str = \".*\";|pub const RELEASE_KEY: &str = \"$PUBLIC\";|" windows/src/release.rs
perl -pi -e "s|^let releaseKey = \".*\"|let releaseKey = \"$PUBLIC\"|" macos/Sources/UpdateCheck.swift
grep -q "$PUBLIC" windows/src/release.rs && grep -q "$PUBLIC" macos/Sources/UpdateCheck.swift

echo "Private key: $KEY (back it up somewhere safe; without it you cannot publish updates)"
echo "Public key written to windows/src/release.rs and macos/Sources/UpdateCheck.swift. Commit those two files."
