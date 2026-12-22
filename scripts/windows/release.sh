#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Ronny Krueger
# Windows-Teil eines Releases (core/docs/RELEASE-ANLEITUNG.md): baut die
# Setups genau aus dem Tag, den der Mac gesetzt hat, und haengt sie an das
# vorhandene GitHub-Release. Setzt selbst keinen Tag, committet nichts und
# loescht nichts. In der Git-Bash:
#
#   sh scripts/windows/release.sh 0.14            bauen
#   sh scripts/windows/release.sh 0.14 upload     hochladen (nach dem Testen)
#
# Gebaut wird in frischen Clones unter _winbuild/release-<version>/; die
# Arbeitsordner bleiben unberuehrt. Umgebung wie bei build_all.sh.
set -eu
PROJECTS="AmiCloud AmiVCS"          # Projekte mit install/windows/
OWNER=${OWNER:-dangelrk}

die() { echo "FEHLER: $*" >&2; exit 1; }
V=${1:-}; V=${V#v}
echo "$V" | grep -qE '^[0-9]+\.[0-9]+$' || die "Aufruf: release.sh <version> [upload], z. B. 0.14"
HERE=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${WORK:-$(dirname "$HERE")/_winbuild}
mkdir -p "$WORK"; WORK=$(cd "$WORK" && pwd); export WORK
SRC=$WORK/release-$V
OUT=$SRC/setups

case ${2:-build} in
build)
    [ ! -e "$SRC" ] || die "$(cygpath -w "$SRC") gibt es schon -- fuer einen neuen Bau erst von Hand loeschen"
    URL=$(git -C "$HERE" remote get-url origin); URL=${URL%/*}
    for p in $PROJECTS; do
        git ls-remote --exit-code --tags "$URL/$p.git" "refs/tags/v$V" >/dev/null ||
            die "$p: Tag v$V gibt es auf dem Server nicht -- erst den Mac-Teil abschliessen"
    done
    mkdir -p "$OUT"
    DAY=
    for p in $PROJECTS; do
        echo "==> $p v$V holen"
        git -c advice.detachedHead=false clone -q --branch "v$V" --recurse-submodules "$URL/$p.git" "$SRC/$p"
        h=$(sed -n 's/^#define AC_VERSION *"\([^"]*\)".*/\1/p' "$SRC/$p/core/libcloudcore/include/cloudcore/version.h")
        [ "$h" = "$V" ] || die "$p: im Tag v$V steht AC_VERSION \"$h\""
        [ -f "$SRC/$p/install/windows/make_setup.sh" ] || die "$p: v$V hat noch keinen Windows-Installer"
        [ -n "$DAY" ] || DAY=$(git -C "$SRC/$p" for-each-ref --format='%(creatordate:unix)' "refs/tags/v$V")
    done
    # Programme tragen das Datum des Tags, auch wenn spaeter gebaut wird
    # (AC_BUILD_DATE: Makefiles, SOURCE_DATE_EPOCH: CMake)
    DATE=$(date -d "@$DAY" +%d.%m.%Y); SOURCE_DATE_EPOCH=$DAY
    export DATE SOURCE_DATE_EPOCH
    echo "==> bauen, Datum $DATE"
    sh "$SRC/AmiCloud/scripts/windows/build_all.sh" $PROJECTS
    for p in $PROJECTS; do cp "$SRC/$p/build/release/$p-Setup-$V.exe" "$OUT/"; done
    echo; (cd "$OUT" && sha256sum ./*.exe)
    echo "Fertig: $(cygpath -w "$OUT")"
    echo "Setups testen, dann: sh scripts/windows/release.sh $V upload"
    ;;
upload)
    command -v gh >/dev/null || PATH="$PATH:/c/Program Files/GitHub CLI"
    command -v gh >/dev/null || die "gh fehlt: winget install GitHub.cli, danach gh auth login"
    gh auth status >/dev/null 2>&1 || die "nicht angemeldet: gh auth login"
    for p in $PROJECTS; do     # erst alles pruefen, dann hochladen
        [ -f "$OUT/$p-Setup-$V.exe" ] || die "$p-Setup-$V.exe fehlt -- erst bauen"
        gh release view "v$V" --repo "$OWNER/$p" >/dev/null 2>&1 ||
            die "$p: kein GitHub-Release v$V -- das legt der Mac an"
    done
    # Groesse der Datei $2 am Release von Projekt $1, leer wenn nicht da
    size() {
        gh release view "v$V" --repo "$OWNER/$1" --json assets \
            -q ".assets[] | select(.name==\"$2\") | .size" | tr -d '\r'
    }
    rc=0
    for p in $PROJECTS; do
        f=$p-Setup-$V.exe
        if [ -n "$(size "$p" "$f")" ]; then echo "$f liegt schon am Release, nicht ersetzt"
        else gh release upload "v$V" "$(cygpath -w "$OUT/$f")" --repo "$OWNER/$p"; fi
        if [ "$(size "$p" "$f")" = "$(stat -c %s "$OUT/$f")" ]; then echo "ok      $f"
        else echo "FEHLER  $f: Groesse am Release weicht ab"; rc=1; fi
    done
    exit $rc
    ;;
*)  die "unbekannt: $2" ;;
esac
