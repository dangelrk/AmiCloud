#!/usr/bin/env python3
"""Wegwerfserver fuer Screenshots: servertest.py mit Demo-Benutzer, beendet sich nie selbst.
Die Benutzerverwaltung sieht nur das Verwaltungskonto admin (Passwort 12345, muss
beim ersten Login geaendert werden)."""
import sys
sys.path.insert(0, "/Users/ils/Dev/AmiCloud/core/tools")
import servertest
servertest.USER, servertest.PASS = "demo", "demo-passwort-1"
sys.argv = ["servertest.py", sys.argv[1], sys.argv[2]]
servertest.main()
