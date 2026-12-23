#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Ronny Krueger
# Baut aus frischen Clones alle Windows-Programme und die Installer.
# Voraussetzungen und Erklaerung: docs/BUILD-WINDOWS.md. In der Git-Bash:
#
#   sh scripts/windows/build_all.sh [AmiCloud] [AmiVCS] [AmiOwnCloud] [AmiDevIDE]
#
# Ohne Angabe: alle vier. Die Projekte liegen nebeneinander; was fehlt,
# wird neben AmiCloud geklont. Vorhandene Clones werden nicht aktualisiert.
#
# Umgebung (Vorgaben):
#   QTDIR     C:/Qt/6.12.0/mingw_64
#   MINGW     C:/Qt/Tools/mingw1510_64
#   QT_TOOLS  C:/Qt/Tools              (CMake_64, Ninja)
#   PYDIR     C:/Program Files/Python313
#   ISCC      C:/Program Files/Inno Setup/ISCC.exe
#   SRC_ROOT  Ordner mit den Projekten (neben AmiCloud)
#   WORK      ../_winbuild             (libcurl, Protokolle, dist/)
set -eu
HERE=$(cd "$(dirname "$0")/../.." && pwd)
ROOT=${SRC_ROOT:-$(dirname "$HERE")}
QTDIR=$(cygpath -u "${QTDIR:-C:/Qt/6.12.0/mingw_64}")
MINGW=$(cygpath -u "${MINGW:-C:/Qt/Tools/mingw1510_64}")
QT_TOOLS=$(cygpath -u "${QT_TOOLS:-C:/Qt/Tools}")
PYDIR=$(cygpath -u "${PYDIR:-C:/Program Files/Python313}")
ISCC=$(cygpath -u "${ISCC:-C:/Program Files/Inno Setup/ISCC.exe}")
WORK=${WORK:-$ROOT/_winbuild}
CURL_VERSION=8.23.0
CURL_SHA256=e3de77cfa6367083c776a26647fc9f633b538c06c3baa73d931a252ac8f72b49

die() { echo "FEHLER: $*" >&2; exit 1; }
need() { [ -e "$1" ] || die "$1 fehlt -- $2 (docs/BUILD-WINDOWS.md)"; }

PROJECTS=${*:-AmiCloud AmiVCS AmiOwnCloud AmiDevIDE}
for p in $PROJECTS; do
    case $p in AmiCloud|AmiVCS|AmiOwnCloud|AmiDevIDE) ;; *) die "unbekanntes Projekt: $p" ;; esac
done
has() { case " $PROJECTS " in *" $1 "*) return 0 ;; esac; return 1; }

need "$QTDIR/bin/windeployqt.exe" "Qt 6.12 fuer MinGW"
need "$MINGW/bin/mingw32-make.exe" "MinGW 15.1 aus dem Qt-Installer"
need "$QT_TOOLS/CMake_64/bin/cmake.exe" "CMake aus dem Qt-Installer"
need "$QT_TOOLS/Ninja/ninja.exe" "Ninja aus dem Qt-Installer"
if has AmiCloud || has AmiVCS || has AmiDevIDE; then need "$ISCC" "Inno Setup 7"; fi
if has AmiDevIDE; then need "$PYDIR/python.exe" "Python 3.11+"; fi
export PATH="$MINGW/bin:$QTDIR/bin:$QT_TOOLS/CMake_64/bin:$QT_TOOLS/Ninja:$PYDIR:/c/Program Files/7-Zip:$PATH"
export CMAKE_GENERATOR=Ninja ISCC

mkdir -p "$WORK/src" "$WORK/log" "$WORK/dist"
WORK=$(cd "$WORK" && pwd)
WORKW=$(cygpath -m "$WORK")
QTW=$(cygpath -m "$QTDIR")
CURLDIR=$WORK/curl
CURL_SRC=$WORK/src/curl-$CURL_VERSION

# --- Quellen ---------------------------------------------------------------
URL=$(git -C "$HERE" remote get-url origin)
for p in $PROJECTS; do
    [ -e "$ROOT/$p/.git" ] || git clone "${URL%/*}/$p.git" "$ROOT/$p"
    if [ -f "$ROOT/$p/.gitmodules" ] && [ ! -e "$ROOT/$p/core/.git" ]; then
        git -C "$ROOT/$p" submodule update --init
    fi
done

# --- libcurl, einmalig: statisch, TLS ueber Schannel -----------------------
if [ ! -f "$CURL_SRC/COPYING" ]; then
    A=$WORK/src/curl-$CURL_VERSION.tar.gz
    [ -f "$A" ] || curl -fL -o "$A" "https://curl.se/download/curl-$CURL_VERSION.tar.gz"
    echo "$CURL_SHA256 *$A" | sha256sum -c - || die "Pruefsumme von $A stimmt nicht"
    tar -xzf "$A" -C "$WORK/src"
fi
if [ ! -f "$CURLDIR/lib/libcurl.a" ]; then
    echo "==> libcurl $CURL_VERSION"
    {   cmake -S "$CURL_SRC" -B "$WORK/build-curl" -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="$WORKW/curl" \
            -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON -DBUILD_CURL_EXE=OFF \
            -DBUILD_TESTING=OFF -DBUILD_EXAMPLES=OFF -DBUILD_LIBCURL_DOCS=OFF \
            -DBUILD_MISC_DOCS=OFF -DENABLE_CURL_MANUAL=OFF \
            -DCURL_USE_SCHANNEL=ON -DCURL_USE_OPENSSL=OFF -DCURL_USE_LIBPSL=OFF \
            -DCURL_USE_LIBSSH2=OFF -DUSE_LIBIDN2=OFF -DUSE_WIN32_IDN=ON \
            -DUSE_NGHTTP2=OFF -DCURL_ZLIB=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF \
            -DCURL_DISABLE_LDAP=ON -DCURL_USE_PKGCONFIG=OFF &&
        cmake --build "$WORK/build-curl" && cmake --install "$WORK/build-curl"
    } > "$WORK/log/curl.log" 2>&1 || die "libcurl: siehe $WORK/log/curl.log"
fi

# --- Projekte gleichzeitig, die Kerne aufgeteilt ---------------------------
export CMAKE_PREFIX_PATH="$QTW;$WORKW/curl"
JOBS=$(( $(nproc) / 4 )); [ "$JOBS" -ge 1 ] || JOBS=1
export CMAKE_BUILD_PARALLEL_LEVEL=$JOBS
PKG_CF="-I$WORKW/curl/include -DCURL_STATICLIB"
PKG_LF="-L$WORKW/curl/lib -lcurl -lnormaliz -lbcrypt -ladvapi32 -lcrypt32 -lsecur32 -lws2_32 -liphlpapi"

# deploy <projekt> <exe...>: nach dist/, Qt-DLLs fuer Fensterprogramme dazu
deploy() {
    d=$WORK/dist/$1; shift
    mkdir -p "$d"; cp "$@" "$d/"
    for f in "$@"; do
        e=${f##*/}
        case $e in *commander*|*desktop*|*gui*|amigaide*)
            windeployqt --release --no-translations "$(cygpath -w "$d/$e")" ;;
        esac
    done
}

build() {
    cd "$ROOT/$1"
    if [ "$1" = AmiDevIDE ]; then
        cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
            -DACD_MAKE="$(cygpath -m "$MINGW/bin/mingw32-make.exe")" \
            -DPython3_EXECUTABLE="$(cygpath -m "$PYDIR/python.exe")" &&
        cmake --build build && deploy "$1" build/ide/amigaide.exe || return 1
    else
        # -B: immer vollstaendig, keine Objekte aelterer Staende
        mingw32-make -B -j"$JOBS" pc PKG_CF="$PKG_CF" PKG_LF="$PKG_LF" &&
        mingw32-make qt && deploy "$1" bin/pc/*.exe || return 1
    fi
    if [ -f install/windows/make_setup.sh ]; then
        CURL_LICENSE="$CURL_SRC/COPYING" sh install/windows/make_setup.sh &&
        mkdir -p "$WORK/dist/setup" &&
        cp build/release/"$1"-Setup-*.exe "$WORK/dist/setup/"
    fi
}

for p in $PROJECTS; do
    rm -f "$WORK/log/$p.ok"
    echo "==> $p"
    ( build "$p" > "$WORK/log/$p.log" 2>&1 && : > "$WORK/log/$p.ok" ) &
done
wait
rc=0
for p in $PROJECTS; do
    if [ -f "$WORK/log/$p.ok" ]; then echo "ok      $p"; rm -f "$WORK/log/$p.ok"
    else echo "FEHLER  $p: siehe $WORK/log/$p.log"; rc=1; fi
done
echo "Ergebnis: $(cygpath -w "$WORK/dist")"
exit $rc
