#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Ronny Krueger
# Neues Konto: das Laufwerkssymbol Disk.info (server/skel/) muss als erste
# und einzige Datei darin liegen. Nur gegen ein eben angelegtes Konto
# sinnvoll (make server-test), vor allen anderen Tests.
#
# Aufruf: AC_SERVER=... AC_USER=... AC_PASS=... PKG=<ausgepacktes Paket> \
#             scripts/test_newuser.sh
set -eu
API="$AC_SERVER/api.php"
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
curl -sSf -u "$AC_USER:$AC_PASS" "$API?action=download&path=/Disk.info" -o "$TMP"
cmp "$TMP" "$PKG/server/skel/Disk.info"
curl -sSf -u "$AC_USER:$AC_PASS" "$API?action=list&path=/" | python3 -c '
import json, sys
e = json.load(sys.stdin)["entries"]
assert [x["name"] for x in e] == ["Disk.info"], e
assert e[0]["revision"] == 1 and e[0]["change_seq"] == 1 and e[0]["id"] > 0, e'
curl -sSf -u "$AC_USER:$AC_PASS" "$API?action=changes&since=0" | python3 -c '
import json, sys
e = json.load(sys.stdin)["entries"]
assert [x["path"] for x in e] == ["/Disk.info"], e'
echo "ok    neues Konto enthaelt Disk.info"
