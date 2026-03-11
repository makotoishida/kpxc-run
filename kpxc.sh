#!/usr/bin/env bash
set -euo pipefail

#
# kpxc
#
# Wrapper for keepassxc-cli using macOS Keychain
#
# Usage:
#   kpxc <service> <keepassxc-cli arguments>
#
# Example:
#   kpxc keepassxc-dev ls ~/vault/dev.kdbx
#   kpxc keepassxc-dev show -q -s -a Notes ~/vault/dev.kdbx myapp/dev
#

usage() {
  echo "Usage: kpxc <service> <keepassxc-cli args...>" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Error: command not found: $1" >&2
    exit 1
  }
}

[[ $# -ge 1 ]] || usage

SERVICE="$1"
shift

ACCOUNT="${KPXC_KEYCHAIN_ACCOUNT:-$USER}"
KEY_FILE="${KPXC_KEY_FILE:-}"

require_cmd security
require_cmd keepassxc-cli

MASTER_PASSWORD="$(
  security find-generic-password \
    -a "$ACCOUNT" \
    -s "$SERVICE" \
    -w
)"

cleanup() {
  unset MASTER_PASSWORD
}
trap cleanup EXIT

if [[ -n "$KEY_FILE" ]]; then
  printf '%s\n' "$MASTER_PASSWORD" | keepassxc-cli --key-file "$KEY_FILE" "$@"
else
  printf '%s\n' "$MASTER_PASSWORD" | keepassxc-cli "$@"
fi

