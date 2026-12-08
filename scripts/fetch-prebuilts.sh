#!/usr/bin/env bash
#
# Stage the device-specific binaries that cannot live in git:
#
#   prebuilt/kernel                          <- Image from a device kernel repo
#   prebuilt/dtb/ruan.dtb                     <- ruan.dtb from the same repo
#   prebuilt/vendor/lib/modules/<ver>/*.ko    <- modules, grouped by kernel version
#   prebuilt/vendor/firmware/*               <- NT36532 touch firmware
#
# Modules are grouped by their vermagic (5.10, 6.6, ...), which is exactly the
# directory layout TWRP/AERA searches for the running kernel. Give --kernel-repo
# more than once to stage several kernel generations side by side.
#
# The module list is resolved with modules.dep, so a seed module always comes
# with its dependencies.
#
# Usage:
#   scripts/fetch-prebuilts.sh [--kernel-repo URL]... [--kernel-branch B]...
#                              [--vendor-repo URL] [--vendor-branch B]
#                              [--cache DIR] [--force]
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="${RUAN_PREBUILT_CACHE:-$HOME/.cache/ruan-recovery}"

DEFAULT_KERNEL_REPO="https://github.com/noble6/device_xiaomi_ruan-kernel-6.6"
DEFAULT_KERNEL_BRANCH="axion"
DEFAULT_VENDOR_REPO="https://github.com/noble6/vendor_xiaomi_ruan-6.6"
DEFAULT_VENDOR_BRANCH="axion"

KERNEL_REPOS=()
KERNEL_BRANCHES=()
VENDOR_REPO="$DEFAULT_VENDOR_REPO"
VENDOR_BRANCH="$DEFAULT_VENDOR_BRANCH"
FORCE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --kernel-repo)
            KERNEL_REPOS+=("$2")
            KERNEL_BRANCHES+=("$DEFAULT_KERNEL_BRANCH")
            shift 2 ;;
        --kernel-branch)
            [ ${#KERNEL_REPOS[@]} -gt 0 ] || { echo "--kernel-branch needs a --kernel-repo" >&2; exit 1; }
            KERNEL_BRANCHES[$((${#KERNEL_REPOS[@]} - 1))]="$2"
            shift 2 ;;
        --vendor-repo)   VENDOR_REPO="$2"; shift 2 ;;
        --vendor-branch) VENDOR_BRANCH="$2"; shift 2 ;;
        --cache)         CACHE="$2"; shift 2 ;;
        --force)         FORCE=1; shift ;;
        -h|--help)       sed -n '2,26p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
    esac
done

if [ ${#KERNEL_REPOS[@]} -eq 0 ]; then
    KERNEL_REPOS=("$DEFAULT_KERNEL_REPO")
    KERNEL_BRANCHES=("$DEFAULT_KERNEL_BRANCH")
fi

log()  { printf 'I: %s\n' "$*"; }
warn() { printf 'W: %s\n' "$*" >&2; }
die()  { printf 'E: %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null || die "git is required"

# ---------------------------------------------------------------------------
# Source checkouts (cached between runs)
# ---------------------------------------------------------------------------
sync_repo() {
    local url="$1" branch="$2" dir="$3"

    if [ -d "$dir/.git" ] && [ "$FORCE" = 0 ]; then
        log "Updating $dir ($branch)"
        git -C "$dir" fetch --depth 1 origin "$branch"
        git -C "$dir" checkout -q FETCH_HEAD
    else
        log "Cloning $url ($branch) -> $dir"
        rm -rf "$dir"
        git clone --depth 1 --branch "$branch" "$url" "$dir"
    fi
}

# Kernel version (major.minor) of a module, from its vermagic.
module_kver() {
    local file="$1" vm
    vm="$(strings "$file" 2>/dev/null | grep -m1 '^vermagic=' || true)"
    vm="${vm#vermagic=}"
    case "$vm" in
        [0-9]*.[0-9]*)
            printf '%s.%s\n' "${vm%%.*}" "$(printf '%s' "${vm#*.}" | cut -d. -f1)" ;;
        *)
            printf '1.1\n' ;;
    esac
}

# Dependencies of <module> listed in <src>/modules.dep.
module_deps() {
    local src="$1" mod="$2"
    awk -v key="/vendor/lib/modules/$mod" '
        $1 == key ":" {
            sub(/^[^:]*:[[:space:]]*/, "");
            print
        }' "$src/modules.dep"
}

MOD_ROOT="$ROOT/prebuilt/vendor/lib/modules"
SEED_FILE="$ROOT/prebuilt/modules.seed"
[ -f "$SEED_FILE" ] || die "seed file not found: $SEED_FILE"

mapfile -t SEEDS < <(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$SEED_FILE")

rm -rf "$MOD_ROOT"
mkdir -p "$MOD_ROOT"

stage_modules() {
    local src="$1"
    if [ ! -f "$src/modules.dep" ]; then
        warn "no modules.dep in $src - skipping modules"
        return 0
    fi

    local -A seen=()
    local -a queue=("${SEEDS[@]}")
    local mod kver dep

    while [ ${#queue[@]} -gt 0 ]; do
        mod="${queue[0]}"
        queue=("${queue[@]:1}")

        [ -n "${seen[$mod]:-}" ] && continue
        if [ ! -f "$src/$mod" ]; then
            warn "module not present in $src: $mod"
            continue
        fi

        seen[$mod]=1
        kver="$(module_kver "$src/$mod")"
        mkdir -p "$MOD_ROOT/$kver"
        install -m 0644 "$src/$mod" "$MOD_ROOT/$kver/$mod"

        for dep in $(module_deps "$src" "$mod"); do
            queue+=("$(basename "$dep")")
        done
    done

    log "Staged ${#seen[@]} module(s) from $src"
}

mkdir -p "$CACHE"

KERNEL_DONE=0
DTB_DONE=0

for idx in "${!KERNEL_REPOS[@]}"; do
    kernel_url="${KERNEL_REPOS[$idx]}"
    kernel_branch="${KERNEL_BRANCHES[$idx]}"
    kernel_dir="$CACHE/$(basename "${kernel_url%.git}")"

    sync_repo "$kernel_url" "$kernel_branch" "$kernel_dir"

    if [ "$KERNEL_DONE" = 0 ] && [ -f "$kernel_dir/Image" ]; then
        mkdir -p "$ROOT/prebuilt"
        install -m 0644 "$kernel_dir/Image" "$ROOT/prebuilt/kernel"
        KERNEL_DONE=1
    fi
    if [ "$DTB_DONE" = 0 ] && [ -f "$kernel_dir/dtb/ruan.dtb" ]; then
        mkdir -p "$ROOT/prebuilt/dtb"
        install -m 0644 "$kernel_dir/dtb/ruan.dtb" "$ROOT/prebuilt/dtb/ruan.dtb"
        DTB_DONE=1
    fi

    stage_modules "$kernel_dir/modules/vendor_dlkm"
done

[ "$KERNEL_DONE" = 1 ] || die "no Image found in the given kernel repositories"
[ "$DTB_DONE" = 1 ] || warn "dtb/ruan.dtb not found - skipping"

# ---------------------------------------------------------------------------
# Touch firmware
# ---------------------------------------------------------------------------
VENDOR_SRC="$CACHE/$(basename "${VENDOR_REPO%.git}")"
sync_repo "$VENDOR_REPO" "$VENDOR_BRANCH" "$VENDOR_SRC"

FW_SRC="$VENDOR_SRC/proprietary/vendor/firmware"
FW_DEST="$ROOT/prebuilt/vendor/firmware"
rm -rf "$FW_DEST"
mkdir -p "$FW_DEST"

for fw in novatek_ts_fw_boe.bin novatek_ts_fw_csot.bin; do
    if [ -f "$FW_SRC/$fw" ]; then
        install -m 0644 "$FW_SRC/$fw" "$FW_DEST/$fw"
        log "Staged firmware $fw"
    else
        warn "firmware not found: $fw"
    fi
done

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
log "Done. Staged files:"
du -sh "$ROOT/prebuilt/kernel" "$ROOT/prebuilt/dtb" "$MOD_ROOT"/* "$FW_DEST" 2>/dev/null || true
