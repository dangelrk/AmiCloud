#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Ronny Krueger
# Windows-Teil eines Releases (core/docs/RELEASE-ANLEITUNG.md): baut die
# Setups genau aus dem Tag, den der Mac gesetzt hat, und haengt sie an das
# vorhandene GitHub-Release. Setzt selbst keinen Tag, committet nichts und
# loescht nichts. In der Git-Bash:
#
#   sh scripts/windows/release.sh 0.14            bauen
#   sh scripts/windows/release.sh 0.14 upload     hochladen (nach dem Testen)
#
# Das gilt fuer AmiCloud und AmiVCS zusammen. Erscheint nur eines davon,
# oder AmiDevIDE (eigene Versionen), wird der Name dazugeschrieben:
#
#   sh scripts/windows/release.sh 0.15 build AmiCloud
#   sh scripts/windows/release.sh 0.15 upload AmiCloud
#   sh scripts/windows/release.sh 0.10 build AmiDevIDE
#   sh scripts/windows/release.sh 0.10 upload AmiDevIDE
#
# Gebaut wird in frischen Clones unter _winbuild/release-<version>/ bzw.
# _winbuild/release-<Projekt>-<version>/; die Arbeitsordner bleiben unberuehrt. Umgebung wie bei build_all.sh.
set -eu
OWNER=${OWNER:-dangelrk}

die() { echo "FEHLER: $*" >&2; exit 1; }
V=${1:-}; V=${V#v}
echo "$V" | grep -qE '^[0-9]+\.[0-9]+$' || die "Aufruf: release.sh <version> [build|upload] [Projekt], z. B. 0.15"
HERE=$(cd "$(dirname "$0")/../.." && pwd)
WORK=${WORK:-$(dirname "$HERE")/_winbuild}
mkdir -p "$WORK"; WORK=$(cd "$WORK" && pwd); export WORK
case ${3:-} in
"")        PROJECTS="AmiCloud AmiVCS"; SRC=$WORK/release-$V ;;
AmiCloud|AmiVCS|AmiDevIDE)
           PROJECTS=$3;                SRC=$WORK/release-$3-$V ;;
*)         die "unbekannt: $3 (AmiCloud, AmiVCS oder AmiDevIDE; beide ersten: nichts angeben)" ;;
esac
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
        case $p in
        AmiDevIDE) h=$SRC/$p/ide/core/include/aide/aide_version.h ;;
        *)         h=$SRC/$p/core/libcloudcore/include/cloudcore/version.h ;;
        esac
        h=$(sed -nE 's/^#define (AC_VERSION|AMIGAIDE_VERSION_STRING) *"([^"]*)".*/\2/p' "$h")
        [ "$h" = "$V" ] || die "$p: im Tag v$V steht Version \"$h\""
        [ -f "$SRC/$p/install/windows/make_setup.sh" ] || die "$p: v$V hat noch keinen Windows-Installer"
        [ -n "$DAY" ] || DAY=$(git -C "$SRC/$p" for-each-ref --format='%(creatordate:unix)' "refs/tags/v$V")
    done
    # Programme tragen das Datum des Tags, auch wenn spaeter gebaut wird
    # (AC_BUILD_DATE: Makefiles, SOURCE_DATE_EPOCH: CMake)
    DATE=$(date -d "@$DAY" +%d.%m.%Y); SOURCE_DATE_EPOCH=$DAY
    export DATE SOURCE_DATE_EPOCH
    echo "==> bauen, Datum $DATE"
    b=$SRC/AmiCloud; [ -d "$b" ] || b=$HERE     # AmiDevIDE: Skript von hier
    SRC_ROOT=$SRC sh "$b/scripts/windows/build_all.sh" $PROJECTS
    for p in $PROJECTS; do cp "$SRC/$p/build/release/$p-Setup-$V.exe" "$OUT/"; done
    echo; (cd "$OUT" && sha256sum ./*.exe)
    echo "Fertig: $(cygpath -w "$OUT")"
    echo "Setups testen, dann: sh scripts/windows/release.sh $V upload${3:+ $3}"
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
