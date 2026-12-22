#!/bin/bash
# Signs a published release's SHA256SUMS.txt with the release key and uploads SHA256SUMS.txt.sig.
# Run it after the GitHub Actions release job has finished. The apps only offer a release once it is signed.
# Usage: tools/sign-release.sh v1.0.5 [private-key-path]
set -euo pipefail

TAG="$1"
KEY="${2:-$HOME/.pips/release-key.pem}"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

gh release download "$TAG" --repo a-mayur/pips --pattern SHA256SUMS.txt --dir "$WORK"
openssl dgst -sha256 -sign "$KEY" -out "$WORK/SHA256SUMS.txt.sig" "$WORK/SHA256SUMS.txt"
# check the signature against the key before uploading
openssl ec -in "$KEY" -pubout -out "$WORK/public.pem" 2>/dev/null
openssl dgst -sha256 -verify "$WORK/public.pem" -signature "$WORK/SHA256SUMS.txt.sig" "$WORK/SHA256SUMS.txt"
gh release upload "$TAG" "$WORK/SHA256SUMS.txt.sig" --repo a-mayur/pips --clobber
echo "Signed $TAG."
