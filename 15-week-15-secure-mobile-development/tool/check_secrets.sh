#!/usr/bin/env bash
set -euo pipefail

# Run from anywhere: scans source and configuration for high-signal secrets.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Generated Firebase client configuration contains public client identifiers,
# not secrets. It is restricted in Google Cloud Console and documented in the
# security review. Documentation and the scanner's own rule definitions are
# excluded to avoid matching the patterns themselves.
pattern='-----BEGIN (RSA |EC )?PRIVATE KEY-----|ghp_[0-9A-Za-z]{20,}|xox[baprs]-[0-9A-Za-z-]{10,}|AKIA[0-9A-Z]{16}'

targets=()
[ -d lib ] && targets+=(lib)
[ -d test ] && targets+=(test)
[ -d android ] && targets+=(android)
[ -f pubspec.yaml ] && targets+=(pubspec.yaml)

if [ "${#targets[@]}" -eq 0 ]; then
  echo "FAIL: no source or configuration paths found." >&2
  exit 2
fi

set +e
grep -RInE -e "$pattern" \
  --exclude='firebase_options.dart' \
  --exclude='google-services.json' \
  --exclude='no_hardcoded_secrets_test.dart' \
  "${targets[@]}"
status=$?
set -e

if [ "$status" -eq 0 ]; then
  echo "FAIL: private key or access token found in source/configuration." >&2
  exit 1
fi
if [ "$status" -ne 1 ]; then
  echo "FAIL: secret scanner could not complete (grep exit $status)." >&2
  exit 2
fi

echo "PASS: no private keys or access tokens found in source/configuration."
echo "Info: Firebase client keys (AIza...) are public identifiers; restrict them in Google Cloud Console."
