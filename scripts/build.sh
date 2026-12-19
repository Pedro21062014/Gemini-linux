#!/usr/bin/env bash
set -euo pipefail

# Reproducible builder for Gemini Linux (AppImage + .deb) with embedded Wine.
# Requires: curl, python3, 7z, tar, mksquashfs, dpkg-deb

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_VERSION="${APP_VERSION:-1.29.2}"
WINE_VERSION="${WINE_VERSION:-11.23}"
ARCH="x86_64"
DEB_ARCH="amd64"

WORK_DIR="${WORK_DIR:-${REPO_ROOT}/build}"
DIST_DIR="${DIST_DIR:-${REPO_ROOT}/dist}"
GEMINI_CRX_URL="${GEMINI_CRX_URL:-https://dl.google.com/release2/Google%20DeepMind/djmb3cyu6rfsfhfezvbnomiyna_1.29.2/-533dd80c-942a-4464-b6a9-2e59428d784e-_1.29.2_all_ac3lmofltjyzqtvfiemxn4kaeooa.crx3}"
WINE_URL="${WINE_URL:-https://github.com/Kron4ek/Wine-Builds/releases/download/${WINE_VERSION}/wine-${WINE_VERSION}-amd64-wow64.tar.xz}"
APPIMAGETOOL_URL="${APPIMAGETOOL_URL:-https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage}"

mkdir -p "${WORK_DIR}" "${DIST_DIR}"

echo "==> Checking source inputs..."
if [[ -z "${APP_SRC_DIR:-}" ]]; then
  CRX_PATH="${WORK_DIR}/gemini_${APP_VERSION}.crx3"
  ZIP_PATH="${WORK_DIR}/gemini_${APP_VERSION}.zip"
  CRX_DIR="${WORK_DIR}/crx_extracted"
  NSIS_DIR="${WORK_DIR}/nsis_extracted"

  if [[ ! -f "${CRX_PATH}" ]]; then
    echo "==> Downloading Gemini ${APP_VERSION} package..."
    curl -L --fail -o "${CRX_PATH}" "${GEMINI_CRX_URL}"
  fi

  if [[ ! -d "${NSIS_DIR}/app-${APP_VERSION}" ]]; then
    echo "==> Extracting CRX3..."
    rm -rf "${CRX_DIR}" "${NSIS_DIR}"
    mkdir -p "${CRX_DIR}" "${NSIS_DIR}"
    python3 - "${CRX_PATH}" "${ZIP_PATH}" "${CRX_DIR}" <<'PY'
import struct, sys, zipfile
crx_path, zip_path, out_dir = sys.argv[1:4]
with open(crx_path, 'rb') as f:
    magic = f.read(4)
    if magic != b'Cr24':
        raise RuntimeError(f"Unexpected CRX magic: {magic!r}")
    _ver, hdr_len = struct.unpack('<II', f.read(8))
    f.seek(12 + hdr_len)
    data = f.read()
with open(zip_path, 'wb') as out:
    out.write(data)
with zipfile.ZipFile(zip_path) as z:
    z.extractall(out_dir)
PY
    echo "==> Extracting NSIS installer..."
    7z x -y -o"${NSIS_DIR}" "${CRX_DIR}/GeminiSetup-${APP_VERSION}_uncompressed.exe" >/dev/null
  fi
  APP_SRC_DIR="${NSIS_DIR}/app-${APP_VERSION}"
fi

if [[ -z "${WINE_SRC_DIR:-}" ]]; then
  WINE_TAR="${WORK_DIR}/wine-${WINE_VERSION}-amd64-wow64.tar.xz"
  WINE_EXTRACT="${WORK_DIR}/wine_extracted"
  if [[ ! -f "${WINE_TAR}" ]]; then
    echo "==> Downloading Wine ${WINE_VERSION} (amd64-wow64)..."
    curl -L --fail -o "${WINE_TAR}" "${WINE_URL}"
  fi
  if [[ ! -d "${WINE_EXTRACT}/wine-${WINE_VERSION}-amd64-wow64" ]]; then
    echo "==> Extracting Wine ${WINE_VERSION}..."
    rm -rf "${WINE_EXTRACT}"
    mkdir -p "${WINE_EXTRACT}"
    tar -xf "${WINE_TAR}" -C "${WINE_EXTRACT}"
  fi
  WINE_SRC_DIR="${WINE_EXTRACT}/wine-${WINE_VERSION}-amd64-wow64"
fi

if [[ -z "${APPIMAGETOOL_BIN:-}" ]]; then
  APPIMAGETOOL_BIN="${WORK_DIR}/appimagetool-x86_64.AppImage"
  if [[ ! -x "${APPIMAGETOOL_BIN}" ]]; then
    echo "==> Downloading appimagetool..."
    curl -L --fail -o "${APPIMAGETOOL_BIN}" "${APPIMAGETOOL_URL}"
    chmod +x "${APPIMAGETOOL_BIN}"
  fi
fi

# Create shared staging bundle under opt/gemini-linux
BUNDLE_DIR="${WORK_DIR}/bundle/opt/gemini-linux"
echo "==> Staging shared bundle at ${BUNDLE_DIR}..."
rm -rf "${WORK_DIR}/bundle"
mkdir -p "${BUNDLE_DIR}/bin" "${BUNDLE_DIR}/app" "${BUNDLE_DIR}/wine"

cp -a "${APP_SRC_DIR}/." "${BUNDLE_DIR}/app/"

# Copy Wine runtime (omit headers and compiler/dev tools to reduce package size)
cp -a "${WINE_SRC_DIR}/bin" "${BUNDLE_DIR}/wine/"
cp -a "${WINE_SRC_DIR}/lib" "${BUNDLE_DIR}/wine/"
cp -a "${WINE_SRC_DIR}/share" "${BUNDLE_DIR}/wine/"
rm -rf "${BUNDLE_DIR}/wine/share/man" \
       "${BUNDLE_DIR}/wine/bin/widl" \
       "${BUNDLE_DIR}/wine/bin/winebuild" \
       "${BUNDLE_DIR}/wine/bin/winedump" \
       "${BUNDLE_DIR}/wine/bin/winegcc" \
       "${BUNDLE_DIR}/wine/bin/wineg++" \
       "${BUNDLE_DIR}/wine/bin/winecpp" \
       "${BUNDLE_DIR}/wine/bin/winemaker" \
       "${BUNDLE_DIR}/wine/bin/function_grep.pl"

install -m 755 "${REPO_ROOT}/scripts/gemini-launcher.sh" "${BUNDLE_DIR}/bin/gemini-linux"

# ---- Build .deb ----
DEB_ROOT="${WORK_DIR}/deb_root"
DEB_OUT="${DIST_DIR}/gemini-linux_${APP_VERSION}_${DEB_ARCH}.deb"
echo "==> Building Debian package: ${DEB_OUT}..."
rm -rf "${DEB_ROOT}"
mkdir -p "${DEB_ROOT}/DEBIAN" \
         "${DEB_ROOT}/opt" \
         "${DEB_ROOT}/usr/bin" \
         "${DEB_ROOT}/usr/share/applications" \
         "${DEB_ROOT}/usr/share/icons/hicolor/256x256/apps"

cp -a "${BUNDLE_DIR}" "${DEB_ROOT}/opt/gemini-linux"
ln -s /opt/gemini-linux/bin/gemini-linux "${DEB_ROOT}/usr/bin/gemini-linux"
install -m 644 "${REPO_ROOT}/assets/gemini-linux.desktop" "${DEB_ROOT}/usr/share/applications/gemini-linux.desktop"
install -m 644 "${REPO_ROOT}/assets/gemini.png" "${DEB_ROOT}/usr/share/icons/hicolor/256x256/apps/gemini-linux.png"

cp "${REPO_ROOT}/packaging/DEBIAN/control" "${DEB_ROOT}/DEBIAN/control"
sed -i "s/^Version: .*/Version: ${APP_VERSION}/" "${DEB_ROOT}/DEBIAN/control"
install -m 755 "${REPO_ROOT}/packaging/DEBIAN/postinst" "${DEB_ROOT}/DEBIAN/postinst"
install -m 755 "${REPO_ROOT}/packaging/DEBIAN/postrm" "${DEB_ROOT}/DEBIAN/postrm"

dpkg-deb --build --root-owner-group -Zxz "${DEB_ROOT}" "${DEB_OUT}"

# ---- Build .AppImage ----
APPDIR="${WORK_DIR}/Gemini.AppDir"
APPIMAGE_OUT="${DIST_DIR}/Gemini-Linux-${APP_VERSION}-${ARCH}.AppImage"
echo "==> Building AppImage: ${APPIMAGE_OUT}..."
rm -rf "${APPDIR}"
mkdir -p "${APPDIR}/opt" \
         "${APPDIR}/usr/share/icons/hicolor/256x256/apps"

cp -a "${BUNDLE_DIR}" "${APPDIR}/opt/gemini-linux"
install -m 755 "${REPO_ROOT}/packaging/AppRun" "${APPDIR}/AppRun"
install -m 644 "${REPO_ROOT}/assets/gemini-linux.desktop" "${APPDIR}/gemini-linux.desktop"
install -m 644 "${REPO_ROOT}/assets/gemini.png" "${APPDIR}/gemini-linux.png"
install -m 644 "${REPO_ROOT}/assets/gemini.png" "${APPDIR}/usr/share/icons/hicolor/256x256/apps/gemini-linux.png"
ln -s gemini-linux.png "${APPDIR}/.DirIcon"

# Use extract-and-run so AppImage works inside containers without FUSE
ARCH="${ARCH}" "${APPIMAGETOOL_BIN}" --appimage-extract-and-run "${APPDIR}" "${APPIMAGE_OUT}"
chmod +x "${APPIMAGE_OUT}"

echo "==> Build complete!"
ls -lh "${DEB_OUT}" "${APPIMAGE_OUT}"
