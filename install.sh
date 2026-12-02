#!/bin/sh
# Install the matching verified release into the user's bin directory.
set -eu
version=0.1.0
base="https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v$version"
case "$(uname -s)" in Linux) os=linux ;; Darwin) os=macos ;; *) echo 'Supported systems: Linux and macOS' >&2; exit 1 ;; esac
case "$(uname -m)" in x86_64|amd64) arch=x86_64 ;; arm64|aarch64) arch=arm64 ;; *) echo 'Supported CPUs: x86_64 and arm64' >&2; exit 1 ;; esac
for tool in bash curl jq tar; do
    command -v "$tool" >/dev/null || { echo "Missing dependency: $tool (see README)" >&2; exit 1; }
done
if [ "$os" = linux ] && ! getconf GNU_LIBC_VERSION >/dev/null 2>&1; then
    echo 'Linux release binaries require glibc. For musl, build from source (see README).' >&2
    exit 1
fi
archive="yandex-internetometer-$os-$arch.tar.gz"
dest=${BIN_DIR:-"$HOME/.local/bin"}
work=$(mktemp -d)
trap 'find "$work" -depth -delete' EXIT
trap 'exit 1' HUP INT TERM
fetch() { curl -q -fsSL --retry 3 --proto '=https' --proto-redir '=https' "$base/$1" -o "$work/$1"; }
fetch "$archive"
fetch SHA256SUMS
expected=$(awk -v name="$archive" '$2 == name {print $1}' "$work/SHA256SUMS")
if command -v sha256sum >/dev/null; then hash=$(sha256sum "$work/$archive"); else hash=$(shasum -a 256 "$work/$archive"); fi
[ "${hash%% *}" = "$expected" ] || { echo "SHA-256 mismatch: $archive" >&2; exit 1; }
tar -xzf "$work/$archive" -C "$work" yandex-internetometer
"$work/yandex-internetometer" --version
mkdir -p "$dest"
install -m 755 "$work/yandex-internetometer" "$dest/yandex-internetometer"
printf 'Installed: %s/yandex-internetometer\n' "$dest"
