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
