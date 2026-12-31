# Windows: alles aus einem frischen Clone bauen

Diese Seite beschreibt, was auf einem neuen Windows-Rechner nötig ist, um
die Windows-Programme von **AmiCloud, AmiVCS, AmiOwnCloud und AmiDevIDE**
sowie die **Installer** von AmiCloud, AmiVCS und AmiDevIDE zu bauen. Einzelschritte und Hintergründe
stehen in [BUILD.md](BUILD.md#windows-nativ-mit-qtmingw) und in der
`INSTALL.md` von AmiDevIDE.

## 1. Einmal installieren

| Was | Getestet mit | Woher | Wofür |
|---|---|---|---|
| Windows 11, 64 Bit | – | – | – |
| Git for Windows (mit Git-Bash) | 2.54 | <https://git-scm.com> | Quellen; `sh`, `sed`, `date`, `curl` |
| Qt „6.12.1 → MinGW 15.1.0 64-bit“ | 6.12.1 | Qt Online Installer | Fensterprogramme |
| Qt „Build Tools“: MinGW 15.1.0 64-bit, CMake, Ninja | CMake 3.30.5 | Qt Online Installer | Compiler und Build |
| Python ab 3.11 (von python.org, nicht aus dem Microsoft Store) | 3.13 | <https://www.python.org> | AmiDevIDE |
| Inno Setup 7 | 7 | <https://jrsoftware.org/isinfo.php> | Installer |
| 7-Zip | – | <https://www.7-zip.org> | nur für die Amiga-Toolchain (Abschnitt 5) |

MSYS2 wird nicht gebraucht. **libcurl** muss nicht installiert werden: Das
Skript lädt die Quellen (8.23.0, mit Prüfsumme) und baut sie einmal statisch
mit Schannel. Dafür ist beim ersten Mal Internetzugang nötig, ebenso zum
Klonen der Projekte und des Submoduls `core/` (AmiCloudCore).

Die Programme sind nicht signiert. „Smart App Control“ von Windows 11 kann
frisch gebaute Programme blockieren (Fehler `0xC0E90002`), auch die Tests
von AmiDevIDE.

## 2. Klonen und bauen

In der Git-Bash, in einem Ordner mit kurzem Pfad (z. B. `/d/Dev`):

```sh
git clone --recurse-submodules https://github.com/dangelrk/AmiCloud.git
sh AmiCloud/scripts/windows/build_all.sh
```

Das Skript klont fehlende Projekte **neben** AmiCloud und baut alle vier
gleichzeitig. Einzelne Projekte: Namen anhängen, z. B.
`build_all.sh AmiCloud`. Liegen Qt, Python oder Inno Setup woanders, die
Variablen im Kopf des Skripts setzen, z. B.
`QTDIR=E:/Qt/6.12.1/mingw_64 sh …/build_all.sh`.

Vorhandene Clones werden nicht verändert. Aktualisieren:

```sh
git pull --ff-only && git submodule update --init
```

## 3. Ergebnis

Alles liegt in `_winbuild/` neben den Projekten (anderer Ort: `WORK=…`):

| Ordner | Inhalt |
|---|---|
| `dist/setup/` | `AmiCloud-Setup-<version>.exe`, `AmiVCS-Setup-<version>.exe`, `AmiDevIDE-Setup-<version>.exe` |
| `dist/AmiCloud/` | `amicloud-desktop`, `amicloud-commander`, `amicloud`, `amicloud-shell`, `amicloud-sync` |
| `dist/AmiVCS/` | `amivcs-gui`, `amivcs` |
| `dist/AmiOwnCloud/` | `amiowncloud-sync`, `amiowncloud-synctest` |
| `dist/AmiDevIDE/` | `amigaide` |
| `log/` | ein Protokoll je Projekt |

Die Ordner enthalten die Qt- und MinGW-DLLs und lassen sich so weitergeben.
Die Installer entstehen aus `install/windows/` im jeweiligen Projekt
(`make_setup.sh` und ein Inno-Setup-Skript). Optionen:
[BUILD.md](BUILD.md#windows-installer), bei AmiVCS ebenfalls `docs/BUILD.md`,
bei AmiDevIDE `INSTALL.md`.

**Für ein Release** nicht diese Setups hochladen, sondern mit
`scripts/windows/release.sh <version>` aus dem Tag bauen. Ablauf:
[core/docs/RELEASE-ANLEITUNG.md](../core/docs/RELEASE-ANLEITUNG.md).

## 4. Tests unter Windows

- **AmiDevIDE:** `ctest --test-dir build` (mit dem `PATH` aus BUILD.md).
  `tst_templates` schlägt fehl, wenn `python3` der Platzhalter des Microsoft
  Store ist; abschalten unter Einstellungen → Apps → App-Ausführungsaliase.
- **C-Tests** in `core/*/tests` und AmiVCS `libs/libcloudvcs/tests`: MinGW hat
  keine Sanitizer, daher `mingw32-make SAN=`. `test_sync` und `test_vcsname`
  brauchen POSIX (`mkdtemp`) und lassen sich nicht bauen.
- **AmiVCS `scripts/test_cli.sh`:** scheitert unter Windows an seinen
  Voraussetzungen (Tab und Doppelpunkt in Dateinamen, Konfiguration über
  `HOME` statt `USERPROFILE`).

## 5. Amiga-Programme auf Windows

Für die Windows-Programme nicht nötig. Die vbcc-Toolchain baut AmiDevIDE mit
`cmake --build build --target acd-toolchain`; dafür wird zusätzlich 7-Zip
gebraucht. Quellen, Handarbeit (Roadshow SDK) und der Offline-Weg über
`var/downloads/` stehen in der `INSTALL.md` von AmiDevIDE. Danach mit
`VBCC=<AmiDevIDE>/toolchain` weiter wie in
[BUILD.md](BUILD.md#amiga-cross-compile-mit-vbcc).
