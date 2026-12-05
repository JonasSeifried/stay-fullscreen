# Chrome Web Store listing

Texts and images for the Chrome Web Store dashboard. Kept here so they are versioned with the extension. Not part of the extension package.

| Field | Value |
|---|---|
| Package | `dist/stay-fullscreen-<version>.zip` from `scripts/pack.ps1` |
| Store icon (128×128) | [`icons/icon128.png`](../icons/icon128.png) |
| Screenshots (1280×800) | [`screenshot-1.png`](screenshot-1.png), [`screenshot-2.png`](screenshot-2.png) |
| Small promo tile (440×280) | [`promo-small-440x280.png`](promo-small-440x280.png) |
| Category | Productivity → Tools |
| Language | English |
| Homepage URL | https://github.com/JonasSeifried/stay-fullscreen |
| Support URL | https://github.com/JonasSeifried/stay-fullscreen/issues |
| Privacy policy URL | https://github.com/JonasSeifried/stay-fullscreen/blob/main/PRIVACY.md |

The name and summary come from the package (`_locales/*/messages.json`).

## Description

```text
Watching a video fullscreen on one screen while you chat on the other? Normally, clicking a link in Discord, Slack or your mail app opens it as a new tab in the window that is playing the video, and the video drops out of fullscreen.

Stay Fullscreen sends those links to your other browser window instead. The video keeps playing in fullscreen, and the link shows up where you can actually read it.

HOW IT WORKS
• Links from other apps are moved to your most recently used other browser window and shown there.
• That window only comes to the front if it is on another screen, so it never covers the video.
• When nothing is fullscreen, links open as usual.

ONE-TIME WINDOWS SETUP (for video fullscreen)
Browsers leave video fullscreen the moment a link from another app arrives, before any extension can react. A small, optional setup script fixes that: it adds Chromium's --open-in-background switch to your browser's link handler, for your Windows user only. No admin rights, undo anytime. Download and details: https://github.com/JonasSeifried/stay-fullscreen
Without the setup, F11 fullscreen is still protected.

OPTIONS
• Bring the other window to the front (only when it is on another screen)
• Only redirect links from other apps
• Treat maximized windows like fullscreen
Click the toolbar icon to turn the extension on or off.

REQUIREMENTS
Chrome, Brave or Edge 157 or newer on Windows 10 or 11, set as the default browser. Works best with two browser windows on two screens.

PRIVACY
No data collection, no network requests, no tracking. Open source under the MIT license.
```

## Description (German)

```text
Du schaust ein Video im Vollbild auf einem Bildschirm und chattest auf dem anderen? Normalerweise öffnet ein Klick auf einen Link in Discord, Slack oder deinem Mailprogramm einen neuen Tab in dem Fenster, in dem das Video läuft, und das Video verlässt den Vollbildmodus.

Stay Fullscreen schickt diese Links stattdessen in dein anderes Browserfenster. Das Video läuft im Vollbild weiter, und der Link erscheint dort, wo du ihn auch lesen kannst.

SO FUNKTIONIERT ES
• Links aus anderen Programmen werden in dein zuletzt benutztes anderes Browserfenster verschoben und dort angezeigt.
• Dieses Fenster kommt nur nach vorne, wenn es auf einem anderen Bildschirm ist, damit es nie das Video verdeckt.
• Läuft nichts im Vollbild, öffnen sich Links wie gewohnt.

EINMALIGE EINRICHTUNG UNTER WINDOWS (für Video-Vollbild)
Browser beenden das Video-Vollbild, sobald ein Link aus einem anderen Programm ankommt, noch bevor eine Erweiterung reagieren kann. Ein kleines, optionales Setup-Skript behebt das: Es ergänzt den Chromium-Schalter --open-in-background im Link-Handler deines Browsers, nur für deinen Windows-Benutzer. Keine Adminrechte, jederzeit rückgängig zu machen. Download und Details: https://github.com/JonasSeifried/stay-fullscreen
Ohne die Einrichtung bleibt F11-Vollbild trotzdem geschützt.

OPTIONEN
• Anderes Fenster nach vorne holen (nur wenn es auf einem anderen Bildschirm ist)
• Nur Links aus anderen Programmen umleiten
• Maximierte Fenster wie Vollbild behandeln
Ein Klick auf das Symbol in der Symbolleiste schaltet die Erweiterung an oder aus.

VORAUSSETZUNGEN
Chrome, Brave oder Edge ab Version 157 unter Windows 10 oder 11, als Standardbrowser eingestellt. Am besten mit zwei Browserfenstern auf zwei Bildschirmen.

DATENSCHUTZ
Keine Datenerfassung, keine Netzwerkanfragen, kein Tracking. Open Source unter der MIT-Lizenz.
```

## Privacy practices tab

**Single purpose**

```text
Keeps a fullscreen video from being interrupted when other apps open links, by moving those new tabs to the user's other browser window.
```

**Permission justification: tabs**

```text
Used to detect newly opened tabs, read their URL to skip pages that are not websites (new tab page, browser settings pages), and move them to another window. URLs are only checked locally; they are never stored or sent anywhere.
```

**Permission justification: storage**

```text
Saves the user's options (storage.sync) and keeps window focus order and tab IDs in storage.session, so the extension keeps working after its service worker restarts. Session data is cleared when the browser closes.
```

**Remote code:** No, I am not using remote code.

**Data usage:** check none of the data types. Certify all three statements (no selling or transferring data to third parties, no use unrelated to the single purpose, no use for creditworthiness or lending).

## Test instructions (for the reviewer)

```text
No account or setup needed for a basic test:
1. Open two normal browser windows.
2. Press F11 in window 1 to make it fullscreen.
3. Open a link from outside the browser, e.g. press Win+R, enter https://example.com and press Enter.
Result: window 1 stays fullscreen and example.com opens in window 2.

Protecting video fullscreen (a player's fullscreen button) additionally needs the optional Windows setup script from https://github.com/JonasSeifried/stay-fullscreen, because browsers exit video fullscreen before any extension is notified.
```
