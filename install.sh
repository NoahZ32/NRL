#!/usr/bin/env bash
# NRL (Noah's Recon Log) installer
#
#   ./install.sh             install dependencies, build eww if needed, install NRL
#   ./install.sh --no-deps   skip apt (install the packages in README yourself)
#   ./install.sh --no-eww    don't build eww (use one already on your PATH)
#
# Environment overrides:
#   EWW_REF=<branch|tag>   eww version to build (default: master)
#   EWW_SRC=<dir>          where to clone eww (default: ~/.local/src/eww)
set -euo pipefail

SRC="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
NRL_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nrl"
BIN_DIR="$HOME/.local/bin"
EWW_SRC="${EWW_SRC:-$HOME/.local/src/eww}"
EWW_REF="${EWW_REF:-master}"
DO_DEPS=1
DO_EWW=1

RUNTIME_PKGS=(jq inotify-tools xclip file libglib2.0-bin xdg-utils findutils)
BUILD_PKGS=(git build-essential pkg-config libgtk-3-dev libpango1.0-dev
            libglib2.0-dev libcairo2-dev libgdk-pixbuf-2.0-dev libdbusmenu-gtk3-dev)

info() { printf '\033[1;34m::\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

for arg in "$@"; do
  case "$arg" in
    --no-deps) DO_DEPS=0 ;;
    --no-eww)  DO_EWW=0 ;;
    -h | --help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $arg (see --help)" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "run as your normal user; the script uses sudo where needed"
[ "${XDG_SESSION_TYPE:-x11}" != wayland ] ||
  warn "Wayland session detected. NRL is built for X11 (i3, bspwm, Openbox, XFCE, KDE/GNOME on X11)."

find_eww() {
  command -v eww 2>/dev/null || { [ -x "$BIN_DIR/eww" ] && echo "$BIN_DIR/eww"; } || true
}

need_eww_build() {
  [ "$DO_EWW" -eq 1 ] && [ -z "$(find_eww)" ]
}

install_deps() {
  local pkgs=("${RUNTIME_PKGS[@]}")
  need_eww_build && pkgs+=("${BUILD_PKGS[@]}")
  if ! command -v apt-get >/dev/null; then
    warn "apt not found. Install these with your package manager, then rerun with --no-deps:"
    printf '   %s\n' "${pkgs[@]}" >&2
    exit 1
  fi
  info "Installing packages: ${pkgs[*]}"
  sudo apt-get update
  sudo apt-get install -y "${pkgs[@]}"
}

# Sets CARGO (and RUSTC when using rustup) to a working toolchain.
find_cargo() {
  if ! command -v rustup >/dev/null && ! command -v cargo >/dev/null &&
     [ ! -x "$HOME/.cargo/bin/cargo" ]; then
    if command -v apt-get >/dev/null && apt-cache show rustup >/dev/null 2>&1; then
      info "Installing rustup from apt"
      sudo apt-get install -y rustup
    else
      die "No Rust toolchain found. Install one from https://rustup.rs, then rerun."
    fi
  fi
  [ -d "$HOME/.cargo/bin" ] && PATH="$HOME/.cargo/bin:$PATH"
  if command -v rustup >/dev/null; then
    rustup default >/dev/null 2>&1 || rustup default stable
    CARGO="$(rustup which cargo)"
    RUSTC="$(rustup which rustc)"
    export RUSTC
  else
    CARGO="$(command -v cargo)"
  fi
}

build_eww() {
  if ! need_eww_build; then
    [ "$DO_EWW" -eq 1 ] && info "eww already installed at $(find_eww), skipping build"
    return
  fi
  find_cargo
  info "Fetching eww ($EWW_REF) into $EWW_SRC"
  if [ -d "$EWW_SRC/.git" ]; then
    git -C "$EWW_SRC" fetch --depth 1 origin "$EWW_REF"
    git -C "$EWW_SRC" checkout -q FETCH_HEAD
  else
    mkdir -p "$(dirname "$EWW_SRC")"
    git clone --depth 1 --branch "$EWW_REF" https://github.com/elkowar/eww "$EWW_SRC"
  fi
  info "Building eww (X11). This takes a few minutes."
  (cd "$EWW_SRC" && "$CARGO" build --release --no-default-features --features x11)
  install -Dm755 "$EWW_SRC/target/release/eww" "$BIN_DIR/eww"
  info "eww installed to $BIN_DIR/eww"
}

install_nrl() {
  if [ -d "$NRL_DIR" ]; then
    local backup
    backup="$NRL_DIR.bak-$(date +%Y%m%d-%H%M%S)"
    cp -a "$NRL_DIR" "$backup"
    info "Existing install backed up to $backup"
  fi

  mkdir -p "$NRL_DIR/scripts" "$BIN_DIR"
  install -m644 "$SRC/config/eww.yuck" "$NRL_DIR/eww.yuck"
  install -m644 "$SRC/config/eww.scss" "$NRL_DIR/eww.scss"
  install -m755 "$SRC/config/scripts/lib.sh" \
                "$SRC/config/scripts/feed.sh" \
                "$SRC/config/scripts/action.sh" "$NRL_DIR/scripts/"
  install -m755 "$SRC/bin/nrl" "$BIN_DIR/nrl"

  if [ -f "$NRL_DIR/nrl.conf" ]; then
    info "Keeping your existing nrl.conf"
  else
    install -m644 "$SRC/config/nrl.conf" "$NRL_DIR/nrl.conf"
  fi

  local esc
  esc="$(printf '%s' "$NRL_DIR" | sed 's/[&|\\]/\\&/g')"
  sed -i "s|@NRL_DIR@|$esc|g" "$NRL_DIR/eww.yuck"

  # Create the watched folder now so screenshot tools can be pointed at it.
  local shots
  shots="$(NRL_DIR="$NRL_DIR" bash -c '. "$NRL_DIR/scripts/lib.sh"; echo "$SCREENSHOT_DIR"')"
  mkdir -p "$shots"
  info "Watching: $shots"
}

[ "$DO_DEPS" -eq 1 ] && install_deps
build_eww
install_nrl

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) warn "$BIN_DIR is not on your PATH. Add it (bash/zsh: export PATH=\"\$HOME/.local/bin:\$PATH\"; fish: fish_add_path ~/.local/bin)" ;;
esac

cat <<EOF

NRL installed.

  Try it:      nrl open
  Settings:    $NRL_DIR/nrl.conf
  Theme:       $NRL_DIR/eww.scss

Still to do (see README.md):
  1. Point your screenshot tool at the watched folder
  2. Add a keybind for:  $BIN_DIR/nrl toggle
  3. Optional: autostart with  $BIN_DIR/nrl open
EOF
