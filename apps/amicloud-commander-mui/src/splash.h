/* SPDX-License-Identifier: GPL-3.0-only
 * Copyright (C) 2026 Ronny Krueger
 */
#ifndef COMMANDER_SPLASH_H
#define COMMANDER_SPLASH_H

/* Startup splash: a plain Intuition window, no MUI. main() opens it as
 * soon as intuition.library is there -- before muimaster.library and
 * AmiSSL are loaded, which is what makes the start slow -- and gui_run()
 * closes it once the main window is up. Same code as in AmigaIDE.
 *
 * Every call is safe without an open splash (no Workbench screen, no
 * graphics.library, out of memory): the program then just starts without
 * one. splash_close() may be called any number of times. */

/* `version` is the second line, e.g. "Version 0.6 (09.11.2026)". */
void splash_open(const char *version);

/* Shows `text` as the current step and the bar at `percent` (0..100).
 * Drawn right away; `text` is not kept. */
void splash_status(const char *text, int percent);

void splash_close(void);

#endif /* COMMANDER_SPLASH_H */
