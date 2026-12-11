#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
#
# install.sh NixOS detection checks: no dependencies beyond bash + coreutils.
# Covers detect_format's NixOS branch (via --dry-run with the OS_RELEASE and
# NIX_STORE test hooks). Run: bash tests/test-install-nixos.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL_SH="$REPO_ROOT/install.sh"

PASS=0
FAIL=0

ok()   { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n' "$1"; }

assert_contains() {
    if [[ "$1" == *"$2"* ]]; then ok "$3"; else
        fail "$3 (missing '$2' in: $1)"
    fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- dry-run decision matrix -------------------------------------------------

# 1. os-release ID=nixos: AppImage + the NixOS reason line.
printf 'ID=nixos\n' > "$TMP/nixos.release"
out="$(OS_RELEASE="$TMP/nixos.release" NIX_STORE="$TMP/no-store" OSTREE_BOOTED="$TMP/no-marker" \
    FAKE_MACHINE=x86_64 bash "$INSTALL_SH" --dry-run)"
assert_contains "$out" "Selected format: .AppImage (NixOS" "ID=nixos selects AppImage with NixOS reason"

# 2. nix store marker present (Nix on another distro): same branch.
printf 'ID=arch\n' > "$TMP/arch.release"
mkdir -p "$TMP/store"
out="$(OS_RELEASE="$TMP/arch.release" NIX_STORE="$TMP/store" OSTREE_BOOTED="$TMP/no-marker" \
    FAKE_MACHINE=x86_64 bash "$INSTALL_SH" --dry-run)"
assert_contains "$out" "NixOS" "nix-store marker selects the NixOS branch"

# 3. Regular distro, no store: no NixOS branch, unchanged behavior.
printf 'ID=fedora\n' > "$TMP/fedora.release"
out="$(OS_RELEASE="$TMP/fedora.release" NIX_STORE="$TMP/no-store" OSTREE_BOOTED="$TMP/no-marker" \
    FAKE_MACHINE=x86_64 bash "$INSTALL_SH" --dry-run)"
assert_contains "$out" "Selected format: .rpm" "fedora still selects rpm"
if [[ "$out" != *"NixOS"* ]]; then ok "no NixOS mention on regular distros"; else
    fail "regular distro wrongly flagged as NixOS"
fi

# --- summary -----------------------------------------------------------------
printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
