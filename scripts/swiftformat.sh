#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
version=0.64.8
# Upstream tag commit: 907437ed88aae927eb2c29b9aeeeb203b5ae40ef
archive_sha256=0e72c4bbd35c795723fcb1d9baf672eecac1a9569fed1bd8afc2f79f0c0ce67b
binary_sha256=60805c693ac5252963c22f6b29ba12cdf357b5bcaffe408643c504ad6f093459
cache_dir="${SWIFTFORMAT_CACHE_DIR:-${CODEX_DEPENDENCIES_DIR:-$root/.build/tools}/swiftformat/$version}"
binary="$cache_dir/swiftformat"

verify_binary() {
    [[ -x "$1" ]] &&
        [[ "$(shasum -a 256 "$1" | awk '{print $1}')" == "$binary_sha256" ]] &&
        [[ "$("$1" --version)" == "$version" ]]
}

if ! verify_binary "$binary"; then
    mkdir -p "$cache_dir"
    install_dir="$(mktemp -d "$cache_dir/.install.XXXXXX")"
    trap 'rm -rf "$install_dir"' EXIT
    curl --fail --location --retry 2 --output "$install_dir/swiftformat.zip" \
        "https://github.com/nicklockwood/SwiftFormat/releases/download/$version/swiftformat.zip"
    printf '%s  %s\n' "$archive_sha256" "$install_dir/swiftformat.zip" | shasum -a 256 -c -
    unzip -q "$install_dir/swiftformat.zip" -d "$install_dir"
    chmod +x "$install_dir/swiftformat"
    verify_binary "$install_dir/swiftformat"
    mv -f "$install_dir/swiftformat" "$binary"
    rm -f "$install_dir/swiftformat.zip"
    rmdir "$install_dir"
    trap - EXIT
fi
verify_binary "$binary"

cd "$root"
if [[ $# -eq 0 ]]; then
    set -- --lint
elif [[ "$1" == --format ]]; then
    shift
fi
exec "$binary" "$@" --config "$root/.swiftformat" --cache ignore "$root"
