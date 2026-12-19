# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Ronny Krueger
# AmiCloud -- Top-Level-Makefile. "make help" zeigt alle Ziele; Details in
# docs/BUILD.md. Die eigentliche Logik liegt in core/mk/project.mk
# (AmiCloudCore-Submodul), jedes Programm hat zusaetzlich sein eigenes
# Makefile.pc / Makefile.amiga-cross / CMakeLists.txt.

PROJECT    = AmiCloud
PC_DIRS    = apps/amicloud apps/amicloud-shell apps/amicloud-sync
QT_DIRS    = apps/amicloud-commander-qt apps/amicloud-desktop-qt
AMIGA_DIRS = apps/amicloud apps/amicloud-shell apps/amicloud-sync apps/amicloud-commander-mui apps/amicloud-prefs handler/cloudhandler
# Zusaetzlich in die Amiga-Installationsschublade (make dist-amiga):
# DOSDriver fuer AMICLOUD: nach Storage/DOSDrivers/ (Install-AmiCloud kopiert
# ihn von dort nach DEVS:DOSDrivers/).
DIST_EXTRA = handler/cloudhandler/mount/AMICLOUD:Storage/DOSDrivers

# Server-Paket (make server-release): Abschnitt aus docs/INSTALL.md und
# Zusatzdateien (quelle[:ziel im Archiv])
SERVER_DOC_HEADING = \#\# Server
SERVER_EXTRA = docs/api/API.md:api/API.md scripts/test_api.sh scripts/test_changes.py
# make server-test: diese Tests aus dem Paket gegen die Probeinstallation
SERVER_TEST = sh scripts/test_newuser.sh && sh "$$PKG/scripts/test_api.sh" && python3 "$$PKG/scripts/test_changes.py"

# Without the AmiCloudCore submodule there is no core/mk/project.mk --
# say so instead of make's bare "No such file or directory".
ifeq ($(wildcard core/mk/project.mk),)
$(error core/ fehlt -- das AmiCloudCore-Submodul holen: git submodule update --init)
endif

include core/mk/project.mk
