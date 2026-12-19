#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Ronny Krueger
# Programmsymbol von AmiCloud Desktop aus server/logo.svg erzeugen: Logo auf
# der abgerundeten Flaeche im Apple-Raster (824 px in 1024 px), daraus
# apps/amicloud-desktop-qt/icons/ (.svg, .icns, .ico, png/).
#
# Aufruf (nur macOS, siehe core/tools/mkappicon.py):
#   scripts/make_desktop_icon.sh
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT="$ROOT/apps/amicloud-desktop-qt/icons/amicloud-desktop.svg"
mkdir -p "$(dirname "$OUT")"
{
    cat <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024" role="img" aria-label="AmiCloud Desktop">
  <!-- erzeugt von scripts/make_desktop_icon.sh aus server/logo.svg -->
  <defs>
    <linearGradient id="tile" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#2a3766"/>
      <stop offset="1" stop-color="#141b33"/>
    </linearGradient>
  </defs>
  <rect x="100" y="100" width="824" height="824" rx="185" fill="url(#tile)"/>
  <g transform="translate(182 170) scale(2.53846)">
SVG
    sed -e '/^<svg /d' -e '/^<\/svg>/d' "$ROOT/server/logo.svg"
    printf '  </g>\n</svg>\n'
} > "$OUT"
python3 "$ROOT/core/tools/mkappicon.py" "$OUT"
