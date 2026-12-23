#!/usr/bin/env bash

# ─────────────────────────────────────────────────────────────────────────────
#  install.sh — installs lockin for the current user (no sudo needed)
#
#    ./install.sh               install from a cloned repo
#    ./install.sh --uninstall   remove it again (your lists and stats are kept)
#
#  or without cloning:
#    curl -fsSL https://raw.githubusercontent.com/maxence-joosten/lockin/main/install.sh | bash
# ─────────────────────────────────────────────────────────────────────────────

set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/maxence-joosten/lockin/main"
BIN_DIR="${LOCKIN_BIN_DIR:-$HOME/.local/bin}"

bold() { printf '\033[1m%s\033[0m' "$*"; }
dim() { printf '\033[2m%s\033[0m' "$*"; }
green() { printf '\033[32m%s\033[0m' "$*"; }
yellow() { printf '\033[33m%s\033[0m' "$*"; }
cyan() { printf '\033[36m%s\033[0m' "$*"; }
red() { printf '\033[31m%s\033[0m' "$*"; }

ok() { echo "  $(green '✓') $*"; }
info() { echo "  $(cyan '→') $*"; }
warn() { echo "  $(yellow '⚠') $*"; }
die() {
  echo "  $(red 'error:') $*" >&2
  exit 1
}

header() {
  echo ""
  echo "  $(bold "lockin") ~ $(dim "$1")"
  echo "  $(dim "────────────────────────────")"
  echo ""
}

# Run from a cloned repo → use its files; piped from curl → download them
SRC_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "$(dirname "${BASH_SOURCE[0]}")/lockin" ]]; then
  SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fi

fetch() { # $1 = path in the repo, $2 = destination
  mkdir -p "$(dirname "$2")"
  if [[ -n "$SRC_DIR" ]]; then
    cp "$SRC_DIR/$1" "$2"
  else
    curl -fsSL "$REPO_RAW/$1" -o "$2" || die "couldn't download $1"
  fi
}

# ── Dependencies ──────────────────────────────────────────────────────────────

_pkg_manager() {
  local pm
  for pm in pacman apt dnf zypper; do
    command -v "$pm" &>/dev/null && echo "$pm" && return
  done
}

_install_hint() { # $1 = package name on Arch, $2 = on Debian/Ubuntu, $3 = on Fedora/openSUSE
  case "$(_pkg_manager)" in
    pacman) echo "sudo pacman -S $1" ;;
    apt) echo "sudo apt install $2" ;;
    dnf) echo "sudo dnf install $3" ;;
    zypper) echo "sudo zypper install $3" ;;
    *) echo "install '$1' with your package manager" ;;
  esac
}

check_deps() {
  local missing=0 cmd
  ((BASH_VERSINFO[0] >= 4)) || {
    warn "bash 4 or newer is needed (you have $BASH_VERSION)"
    missing=1
  }
  for cmd in pgrep sudo sed awk; do
    if ! command -v "$cmd" &>/dev/null; then
      warn "missing $(bold "$cmd")"
      missing=1
    fi
  done
  date -d '1 day ago' +%F &>/dev/null || {
    warn "GNU date is needed (coreutils)"
    missing=1
  }
  ((missing)) && die "install the missing tools above and run this again."
  ok "required tools found"

  echo ""
  echo "  $(bold "optional")"
  if command -v arttime &>/dev/null; then
    ok "arttime $(dim "— ascii art timer")"
  else
    info "arttime not found $(dim "— lockin uses a simple progress bar instead")"
    echo "      $(dim "get it: https://github.com/poetaman/arttime#installation")"
  fi
  if command -v fortune &>/dev/null; then
    ok "fortune $(dim "— random quotes")"
  else
    info "fortune not found $(dim "— lockin uses its built-in quotes")"
    echo "      $(dim "get it: $(_install_hint fortune-mod fortune-mod fortune-mod)")"
  fi
  if command -v notify-send &>/dev/null; then
    ok "notify-send $(dim "— desktop notifications")"
  else
    info "notify-send not found $(dim "— no desktop notifications")"
    echo "      $(dim "get it: $(_install_hint libnotify libnotify-bin libnotify)")"
  fi
  echo ""
}

# ── PATH ──────────────────────────────────────────────────────────────────────

check_path() {
  case ":$PATH:" in
    *":$BIN_DIR:"*) return ;;
  esac
  warn "$BIN_DIR is not in your PATH yet. add it with:"
  case "$(basename "${SHELL:-bash}")" in
    fish) echo "      fish_add_path $BIN_DIR" ;;
    zsh) echo "      echo 'export PATH=\"$BIN_DIR:\$PATH\"' >> ~/.zshrc && source ~/.zshrc" ;;
    *) echo "      echo 'export PATH=\"$BIN_DIR:\$PATH\"' >> ~/.bashrc && source ~/.bashrc" ;;
  esac
  echo ""
}

# ── Install / uninstall ───────────────────────────────────────────────────────

do_install() {
  header "install"
  check_deps
  fetch lockin "$BIN_DIR/lockin"
  chmod +x "$BIN_DIR/lockin"
  ok "installed $(bold "$BIN_DIR/lockin")"
  echo ""
  check_path
  echo "  run $(bold lockin) to start, or $(bold "lockin help") to see everything it can do."
  echo ""
}

do_uninstall() {
  header "uninstall"
  if grep -q "# lockin-block" /etc/hosts 2>/dev/null; then
    warn "sites are still blocked — run $(bold "lockin unblock") first"
    exit 1
  fi
  rm -f "$BIN_DIR/lockin"
  ok "removed $BIN_DIR/lockin"
  echo ""
  echo "  $(dim "your lists and stats are kept. to delete them too:")"
  echo "    rm -rf ${XDG_CONFIG_HOME:-$HOME/.config}/lockin ${XDG_DATA_HOME:-$HOME/.local/share}/lockin"
  echo ""
}

((EUID == 0)) && die "don't run this with sudo — lockin installs for your user only."

case "${1:-}" in
  "") do_install ;;
  -u | --uninstall) do_uninstall ;;
  -h | --help) sed -n '4,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown option '$1' — try --help" ;;
esac
