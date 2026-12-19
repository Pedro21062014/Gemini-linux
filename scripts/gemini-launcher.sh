#!/usr/bin/env bash
set -euo pipefail

APP_VERSION="1.29.2"
WINE_VERSION="11.23"

case "${1:-}" in
  --gemini-linux-version)
    echo "gemini-linux ${APP_VERSION} (embedded Wine ${WINE_VERSION} amd64-wow64)"
    exit 0
    ;;
  --gemini-linux-help)
    cat <<'EOF'
Gemini for Linux (embedded Wine wrapper)

Usage:
  gemini-linux [options] [args passed to Gemini.exe]

Options:
  --gemini-linux-version   Show wrapper, Gemini, and Wine versions
  --gemini-linux-help      Show this help message
  --reset-prefix           Recreate the user Wine prefix (~/.local/share/gemini-linux/wineprefix)

Environment variables:
  GEMINI_WINEPREFIX        Custom Wine prefix directory
  GEMINI_DEBUG=1           Enable Wine debug output
  GEMINI_ENABLE_GPU=1      Disable the default --disable-gpu flag (experimental)
EOF
    exit 0
    ;;
esac

# Resolve bundle base directory
if [[ -n "${APPDIR:-}" && -d "${APPDIR}/opt/gemini-linux" ]]; then
  BASE_DIR="${APPDIR}/opt/gemini-linux"
elif [[ -d "/opt/gemini-linux" ]]; then
  BASE_DIR="/opt/gemini-linux"
else
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  BASE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
fi

WINE_ROOT="${BASE_DIR}/wine"
APP_DIR="${BASE_DIR}/app"
APP_EXE="${APP_DIR}/Gemini.exe"

if [[ -x "${WINE_ROOT}/bin/wine" ]]; then
  WINE_BIN="${WINE_ROOT}/bin/wine"
elif [[ -x "${WINE_ROOT}/bin/wine64" ]]; then
  WINE_BIN="${WINE_ROOT}/bin/wine64"
else
  echo "Error: Embedded Wine binary not found in ${WINE_ROOT}/bin" >&2
  exit 1
fi

if [[ ! -f "${APP_EXE}" ]]; then
  echo "Error: Gemini.exe not found at ${APP_EXE}" >&2
  exit 1
fi

DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
export WINEPREFIX="${GEMINI_WINEPREFIX:-${DATA_HOME}/gemini-linux/wineprefix}"
export WINEARCH="win64"
export WINELOADER="${WINE_BIN}"
export WINESERVER="${WINE_ROOT}/bin/wineserver"
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:-mscoree,mshtml=}"
export PATH="${WINE_ROOT}/bin:${PATH}"

if [[ -d "${WINE_ROOT}/lib" ]]; then
  export LD_LIBRARY_PATH="${WINE_ROOT}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
fi
if [[ -d "${WINE_ROOT}/lib64" ]]; then
  export LD_LIBRARY_PATH="${WINE_ROOT}/lib64${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
fi

if [[ "${GEMINI_DEBUG:-0}" == "1" ]]; then
  export WINEDEBUG="${WINEDEBUG:-+err,+warn}"
else
  export WINEDEBUG="${WINEDEBUG:--all}"
fi

if [[ "${1:-}" == "--reset-prefix" ]]; then
  shift
  echo "Resetting Wine prefix at ${WINEPREFIX}..."
  rm -rf "${WINEPREFIX}"
fi

mkdir -p "${WINEPREFIX}"

if [[ ! -f "${WINEPREFIX}/system.reg" ]]; then
  echo "Initializing Wine prefix at ${WINEPREFIX}..."
  "${WINE_ROOT}/bin/wineboot" --init || true
fi

# NOTE: Do NOT pass --no-sandbox — Gemini.exe actively refuses to start
# when security-weakening switches like --no-sandbox are present.
# --disable-gpu is enabled by default to avoid blank white windows under WineD3D.
ELECTRON_FLAGS=()
if [[ "${GEMINI_ENABLE_GPU:-0}" != "1" ]]; then
  ELECTRON_FLAGS+=("--disable-gpu")
fi

cd "${APP_DIR}"
exec "${WINE_BIN}" "${APP_EXE}" "${ELECTRON_FLAGS[@]}" "$@"
