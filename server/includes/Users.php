<?php
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
if (!defined('AMICLOUD')) { http_response_code(403); exit; }

/* Benutzer-Modell (docs/design/user-management-plan.md). Der Benutzername
 * ist unveraenderlich, weil er den Speicherort STORAGE_PATH/<name> bildet;
 * aenderbar ist der Anzeigename. Alle Methoden, die etwas schreiben,
 * liefern null bei Erfolg oder eine deutsche Fehlermeldung fuer die
 * Weboberflaeche bzw. das Admin-CLI. */
class Users
{
    const NAME_RE   = '/^[a-z0-9][a-z0-9._-]{0,63}$/';
    /* Muster der App-Passwoerter (AppPasswords::generate()). Auth erkennt
     * sie daran und prueft dann nur per SHA-256 statt bcrypt -- ein
     * Kontopasswort darf deshalb nicht so aussehen. */
    const APP_PW_RE = '/^[a-z2-9]{5}(-[a-z2-9]{5}){4}$/';
    /* Feste Kosten, damit Hashes von PHP 7.4 (Server) und 8.x (lokal)
     * gleich teuer sind -- Auth::DUMMY_HASH hat dieselben Kosten. */
    const BCRYPT_COST = 10;

    const COLS = 'id, username, pass_hash, created_at, active, display_name, email,
                  is_admin, quota_bytes, last_login, session_epoch, must_change_pw';

    public static function find(int $id): ?array
    {
        $stmt = DB::get()->prepare('SELECT ' . self::COLS . ' FROM users WHERE id = ?');
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    /* Collation ist case-insensitiv: "BOB" findet bob. Aufrufer muessen
     * danach mit $row['username'] weiterarbeiten, nie mit der Eingabe. */
    public static function byName(string $name): ?array
    {
        $stmt = DB::get()->prepare('SELECT ' . self::COLS . ' FROM users WHERE username = ? LIMIT 1');
        $stmt->execute([substr($name, 0, 64)]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    /* Alle Benutzer inkl. Belegung: fuer die Admin-Seite nur die normalen
     * Benutzer, fuer user:list ($withAdmins) auch die Verwaltungskonten. */
    public static function all(bool $withAdmins = false): array
    {
        return DB::get()->query(
            'SELECT u.id, u.username, u.created_at, u.active, u.display_name, u.email,
                    u.is_admin, u.must_change_pw, u.quota_bytes, u.last_login,
                    (SELECT COALESCE(SUM(f.size_bytes), 0) FROM files f
                      WHERE f.user_id = u.id AND f.deleted_at IS NULL AND f.is_dir = 0) AS used_bytes
             FROM users u ' . ($withAdmins ? '' : 'WHERE u.is_admin = 0 ') . 'ORDER BY u.username'
        )->fetchAll();
    }

    /* Amiga-Modus (migrate_007): laengster NEUER Name in Zeichen, den das
     * Konto anlegen darf -- 30 (klassisches FFS), oder 0 = keine Grenze
     * (long_names = 1). Fehlt die Spalte noch (Migration nicht
     * eingespielt), gilt keine Grenze: ein vergessener Schritt blockiert
     * nichts. Pro Request einmal gelesen. */
    const AMIGA_NAME_MAX = 30;
    private static array $nameMax = [];

    public static function nameMax(int $id): int
    {
        if (!array_key_exists($id, self::$nameMax)) {
            try {
                $q = DB::get()->prepare('SELECT long_names FROM users WHERE id = ?');
                $q->execute([$id]);
                $v = $q->fetchColumn();
                self::$nameMax[$id] = ($v === false || (int)$v === 1) ? 0 : self::AMIGA_NAME_MAX;
            } catch (PDOException $e) {
                self::$nameMax[$id] = 0;
            }
        }
        return self::$nameMax[$id];
    }

    /* null bei Erfolg, sonst Fehlermeldung (auch ohne migrate_007) */
    public static function setLongNames(int $id, bool $on): ?string
    {
        try {
            DB::get()->prepare('UPDATE users SET long_names = ? WHERE id = ?')
                ->execute([$on ? 1 : 0, $id]);
        } catch (PDOException $e) {
            return 'Die Datenbank kennt die Einstellung noch nicht (migrate_007.sql einspielen).';
        }
        unset(self::$nameMax[$id]);
        return null;
    }

    /* Zeile eines normalen Benutzers, den die Weboberflaeche verwalten
     * darf -- null fuer unbekannte IDs und fuer Verwaltungskonten
     * (is_admin = 1). Verwaltungskonten sind nur per Admin-CLI aenderbar. */
    public static function managed(int $id): ?array
    {
        $row = self::find($id);
        return ($row !== null && !(int)$row['is_admin']) ? $row : null;
    }

    public static function displayName(array $row): string
    {
        return $row['display_name'] !== '' ? $row['display_name'] : $row['username'];
    }

    /* ── Validierung ────────────────────────────────────────────────── */

    public static function validateName(string $name): ?string
    {
        if (!preg_match(self::NAME_RE, $name)) {
            return 'Benutzername: 1–64 Zeichen, nur a–z, 0–9, Punkt, Bindestrich und Unterstrich; '
                 . 'muss mit Buchstabe oder Ziffer beginnen.';
        }
        return null;
    }

    public static function validatePassword(string $pass): ?string
    {
        if (strlen($pass) < 8) {
            return 'Das Passwort muss mindestens 8 Zeichen lang sein.';
        }
        if (strlen($pass) > 200) {
            return 'Das Passwort darf höchstens 200 Zeichen lang sein.';
        }
        if (preg_match(self::APP_PW_RE, $pass)) {
            return 'Dieses Passwort hat das Format eines App-Passworts und ist als Kontopasswort nicht erlaubt.';
        }
        return null;
    }

    private static function validateProfile(string $display, string $email): ?string
    {
        if (mb_strlen($display, 'UTF-8') > 128) {
            return 'Der Anzeigename darf höchstens 128 Zeichen lang sein.';
        }
        if (preg_match('/[\x00-\x1f\x7f]/', $display)) {
            return 'Der Anzeigename enthält Steuerzeichen.';
        }
        if ($email !== '' && (strlen($email) > 255 || filter_var($email, FILTER_VALIDATE_EMAIL) === false)) {
            return 'Die E-Mail-Adresse ist ungültig.';
        }
        return null;
    }

    /* "5G", "500M", "1.5 GB", "0"/"" (= unbegrenzt) -> Bytes bzw. null.
     * Liefert false bei unlesbarer Eingabe. */
    public static function parseSize(string $s)
    {
        $s = strtoupper(str_replace([' ', ','], ['', '.'], trim($s)));
        if ($s === '' || $s === '0' || $s === 'UNBEGRENZT' || $s === 'UNLIMITED' || $s === 'NONE') {
            return null;
        }
        if (!preg_match('/^(\d+(?:\.\d+)?)([KMGT]?)I?B?$/', $s, $m)) {
            return false;
        }
        $mult = ['' => 1, 'K' => 1024, 'M' => 1048576, 'G' => 1073741824, 'T' => 1099511627776];
        return (int)round((float)$m[1] * $mult[$m[2]]);
    }

    /* ── Belegung / Kontingent ──────────────────────────────────────── */

    public static function usedBytes(int $uid): int
    {
        $stmt = DB::get()->prepare(
            'SELECT COALESCE(SUM(size_bytes), 0) FROM files
              WHERE user_id = ? AND deleted_at IS NULL AND is_dir = 0'
        );
        $stmt->execute([$uid]);
        return (int)$stmt->fetchColumn();
    }

    /* Wie ownCloud: bei unbegrenztem Kontingent ist "frei" der freie
     * Plattenplatz und "gesamt" = belegt + frei. free ist nie negativ
     * (ein Admin kann das Kontingent unter die Belegung senken). */
    public static function quotaInfo(array $row): array
    {
        $used = self::usedBytes((int)$row['id']);
        if ($row['quota_bytes'] === null) {
            $disk = @disk_free_space(STORAGE_PATH);
            $free = $disk === false ? 0 : (int)$disk;
            return ['used' => $used, 'total' => $used + $free, 'free' => $free, 'unlimited' => true];
        }
        $total = (int)$row['quota_bytes'];
        return ['used' => $used, 'total' => $total, 'free' => max(0, $total - $used), 'unlimited' => false];
    }

    /* ── Schreiben ──────────────────────────────────────────────────── */

    private static function userDir(string $name): string
    {
        return rtrim(STORAGE_PATH, '/') . '/' . $name;
    }

    /* Liefert [id, null] oder [0, Fehlermeldung]. Legt den Speicherordner
     * an; ein vorhandener, nicht leerer Ordner gleichen Namens (Rest eines
     * gescheiterten Loeschens) blockiert das Anlegen, damit niemand fremde
     * Dateien erbt. */
    public static function create(
        string $name, string $pass, string $display = '', string $email = '',
        ?int $quota = null, bool $admin = false, bool $mustChange = false
    ): array {
        $err = self::validateName($name) ?? self::validatePassword($pass)
            ?? self::validateProfile($display, $email);
        if ($err !== null) {
            return [0, $err];
        }
        if (self::byName($name) !== null) {
            return [0, "Den Benutzer $name gibt es schon."];
        }
        /* Verwaltungskonten haben keine Dateien und keinen Speicherordner */
        $dir = self::userDir($name);
        if (!$admin && is_dir($dir) && count(scandir($dir)) > 2) {
            return [0, "Der Speicherordner $dir existiert bereits und ist nicht leer."];
        }
        if (!$admin && !is_dir($dir) && !@mkdir($dir, 0755, true)) {
            return [0, "Der Speicherordner $dir konnte nicht angelegt werden."];
        }

        DB::get()->prepare(
            'INSERT INTO users (username, pass_hash, display_name, email, quota_bytes, is_admin, must_change_pw)
             VALUES (?, ?, ?, ?, ?, ?, ?)'
        )->execute([
            $name,
            password_hash($pass, PASSWORD_BCRYPT, ['cost' => self::BCRYPT_COST]),
            $display, $email, $quota, $admin ? 1 : 0, $mustChange ? 1 : 0,
        ]);
        $id = (int)DB::get()->lastInsertId();
        if (!$admin) {
            FileStore::seedNewUser($id);
        }
        return [$id, null];
    }

    /* Wuerde die Aenderung den letzten aktiven Admin entfernen? */
    private static function wouldRemoveLastAdmin(array $row, bool $admin, bool $active): bool
    {
        if (!$row['is_admin'] || !$row['active'] || ($admin && $active)) {
            return false;
        }
        $n = (int)DB::get()->query('SELECT COUNT(*) FROM users WHERE is_admin = 1 AND active = 1')
                          ->fetchColumn();
        return $n <= 1;
    }

    public static function updateProfile(int $id, string $display, string $email): ?string
    {
        $err = self::validateProfile($display, $email);
        if ($err !== null) {
            return $err;
        }
        DB::get()->prepare('UPDATE users SET display_name = ?, email = ? WHERE id = ?')
                 ->execute([$display, $email, $id]);
        return null;
    }

    /* Admin-Felder. Deaktivieren erhoeht session_epoch, damit offene
     * Web-Sessions sofort enden; App-Passwoerter scheitern an active = 0. */
    public static function updateAdmin(int $id, ?int $quota, bool $admin, bool $active): ?string
    {
        $row = self::find($id);
        if ($row === null) {
            return 'Benutzer nicht gefunden.';
        }
        if (self::wouldRemoveLastAdmin($row, $admin, $active)) {
            return 'Der letzte aktive Administrator kann weder herabgestuft noch deaktiviert werden.';
        }
        $bump = ($row['active'] && !$active) ? 1 : 0;
        DB::get()->prepare(
            'UPDATE users SET quota_bytes = ?, is_admin = ?, active = ?,
                              session_epoch = session_epoch + ? WHERE id = ?'
        )->execute([$quota, $admin ? 1 : 0, $active ? 1 : 0, $bump, $id]);
        return null;
    }

    /* Beendet alle Web-Sessions dieses Benutzers (session_epoch++).
     * App-Passwoerter bleiben gueltig (wie bei ownCloud).
     * $mustChange: Benutzer muss das Passwort beim naechsten Web-Login
     * selbst aendern (Admin setzt ein Startpasswort); sonst wird ein
     * offener Wechselzwang aufgehoben. */
    public static function setPassword(int $id, string $pass, bool $mustChange = false): ?string
    {
        $err = self::validatePassword($pass);
        if ($err !== null) {
            return $err;
        }
        DB::get()->prepare(
            'UPDATE users SET pass_hash = ?, must_change_pw = ?, session_epoch = session_epoch + 1 WHERE id = ?'
        )->execute([password_hash($pass, PASSWORD_BCRYPT, ['cost' => self::BCRYPT_COST]), $mustChange ? 1 : 0, $id]);
        return null;
    }

    public static function touchLogin(int $id): void
    {
        DB::get()->prepare('UPDATE users SET last_login = NOW() WHERE id = ?')->execute([$id]);
    }

    /* Loescht DB-Zeilen (files/app_passwords/shares per CASCADE) und den
     * Speicherordner. $actingId = wer loescht (0 = Admin-CLI). */
    public static function delete(int $id, int $actingId = 0): ?string
    {
        $row = self::find($id);
        if ($row === null) {
            return 'Benutzer nicht gefunden.';
        }
        if ($id === $actingId) {
            return 'Das eigene Konto kann hier nicht gelöscht werden.';
        }
        if (self::wouldRemoveLastAdmin($row, false, false)) {
            return 'Der letzte aktive Administrator kann nicht gelöscht werden.';
        }

        /* Zielpfad doppelt absichern, bevor rekursiv geloescht wird: ein
         * leerer oder ungueltiger Name wuerde sonst STORAGE_PATH selbst
         * treffen. */
        $name = (string)$row['username'];
        $dir  = self::userDir($name);
        if (is_link($dir)) {
            return 'Der Speicherordner ist ein symbolischer Link – Löschen abgebrochen.';
        }
        if (preg_match(self::NAME_RE, $name) && is_dir($dir)) {
            $base = realpath(STORAGE_PATH);
            if ($base === false || realpath(dirname($dir)) !== $base || realpath($dir) === $base) {
                return 'Speicherordner liegt nicht unter STORAGE_PATH – Löschen abgebrochen.';
            }
            self::deleteTree($dir);
        }

        DB::get()->prepare('DELETE FROM users WHERE id = ?')->execute([$id]);
        return null;
    }

    private static function deleteTree(string $dir): void
    {
        foreach (scandir($dir) as $item) {
            if ($item === '.' || $item === '..') {
                continue;
            }
            $fp = $dir . '/' . $item;
            if (is_dir($fp) && !is_link($fp)) {
                self::deleteTree($fp);
            } else {
                unlink($fp);
            }
        }
        rmdir($dir);
    }
}
