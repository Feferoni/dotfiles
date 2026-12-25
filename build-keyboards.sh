#!/usr/bin/env bash
#
# Builds the keyboard firmware in containers, so no toolchains are installed.
#
#   ./build-keyboards.sh           both keyboards
#   ./build-keyboards.sh zmk       wireless Lily58 (ZMK), both halves
#   ./build-keyboards.sh qmk       wired Lily58 (QMK)
#   ./build-keyboards.sh -u zmk    first update ZMK to its latest main
#
# Needs podman or docker, and the repos from ./install.sh -k.
# The firmware files end up in build/keyboards/.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZMK="$DOTFILES/modules/keyboards/lily58-zmk"
QMK="$DOTFILES/modules/keyboards/qmk_firmware"
OUT="$DOTFILES/build/keyboards"
# ZMK and Zephyr sources, kept between builds
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/keyboard-build/zmk"

# The image GitHub's ZMK build uses
ZMK_IMAGE=docker.io/zmkfirmware/zmk-build-arm:stable
QMK_IMAGE=docker.io/qmkfm/qmk_cli:latest

die() { echo "$*" >&2; exit 1; }

TARGET=all
UPDATE=0
for arg in "$@"; do
    case "$arg" in
        all|zmk|qmk) TARGET="$arg" ;;
        -u|--update) UPDATE=1 ;;
        -h|--help) sed -n '3,12p' "$0"; exit 0 ;;
        *) die "Unknown argument: $arg (see --help)" ;;
    esac
done

# Either way the built files belong to you, not to root
if command -v podman >/dev/null 2>&1; then
    CONTAINER=(podman run --rm --userns=keep-id --user "$(id -u):$(id -g)")
elif command -v docker >/dev/null 2>&1; then
    CONTAINER=(docker run --rm --user "$(id -u):$(id -g)")
else
    die "Install podman first: sudo apt install podman"
fi

build_zmk() {
    [ -f "$ZMK/build.yaml" ] || die "Missing $ZMK, run: ./install.sh -k"
    mkdir -p "$CACHE" "$OUT"
    "${CONTAINER[@]}" -i \
        -e HOME=/workspace -e UPDATE="$UPDATE" \
        -v "$CACHE:/workspace" -v "$ZMK:/repo:ro" -v "$OUT:/out" \
        -w /workspace "$ZMK_IMAGE" bash -euo pipefail -s <<'INSIDE'
rm -rf config
cp -r /repo/config config
[ -d .west ] || west init -l config
# .updated is only written after a complete download
if [ "$UPDATE" = 1 ] || [ ! -e .updated ]; then
    west update --fetch-opt=--filter=tree:0
    touch .updated
fi
west zephyr-export

# One line per entry in build.yaml: board, shields, snippet
python3 - <<'PY' >matrix
import yaml
for e in yaml.safe_load(open("/repo/build.yaml"))["include"]:
    print(e["board"], e.get("shield", ""), e.get("snippet", ""), sep="|")
PY

while IFS='|' read -r board shield snippet; do
    name="${shield%% *}"
    echo "==> $name"
    west build -p auto -s zmk/app -d "build/$name" -b "$board" \
        ${snippet:+-S "$snippet"} -- \
        -DZMK_CONFIG=/workspace/config -DSHIELD="$shield" </dev/null
    cp "build/$name/zephyr/zmk.uf2" "/out/$name.uf2"
done <matrix
INSIDE
}

build_qmk() {
    [ -d "$QMK/keyboards" ] || die "Missing $QMK, run: ./install.sh -k"
    mkdir -p "$OUT"
    # The only submodules of QMK that the Pro Micro (AVR) needs
    git -C "$QMK" submodule update --init --depth 1 lib/lufa lib/printf
    "${CONTAINER[@]}" -e HOME=/tmp -v "$QMK:/qmk_firmware" -w /qmk_firmware \
        "$QMK_IMAGE" make lily58/rev1:olle
    cp "$QMK/lily58_rev1_olle.hex" "$OUT/"
}

[ "$TARGET" = qmk ] || build_zmk
[ "$TARGET" = zmk ] || build_qmk

echo
ls -l "$OUT"
