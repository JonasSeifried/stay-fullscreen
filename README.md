# <img src="assets/icon.svg" width="40" height="40" alt="" align="top"> Stay Fullscreen

[![Chrome Web Store](https://img.shields.io/chrome-web-store/v/icgehiojbpomjfcdhpclpmhhkmbcjaip?label=Chrome%20Web%20Store&logo=googlechrome&logoColor=white)](https://chromewebstore.google.com/detail/stay-fullscreen/icgehiojbpomjfcdhpclpmhhkmbcjaip)

A browser extension for Chrome, Brave and Edge (Manifest V3). While a video plays in fullscreen in one browser window, links you click in other apps (Discord, Slack, Outlook, ...) open in your **other** browser window instead of kicking the video out of fullscreen.

![Demo: a link clicked in a chat app opens in the other browser window while the video stays fullscreen](docs/demo.gif)

## The problem

You watch a video fullscreen on one screen and chat on the other. Someone sends a link, you click it, and the browser opens it as a new tab in the window that is playing the video. Switching to that tab ends fullscreen, so the video drops back into the page and the link appears where you didn't want it.

## The solution

Stay Fullscreen has two parts:

1. **A one-time Windows setup** (in [`setup/`](setup)) tells the browser to open links from other apps as **background tabs**. The browser no longer switches away from the video, so fullscreen stays on.
2. **The extension** moves that background tab to your most recently used other browser window and shows it there. It brings that window to the front only if it is on another screen, so it never covers the video. When nothing is fullscreen, links from other apps come to the front as usual.

Without the setup, the extension still protects **F11 fullscreen**, but not video fullscreen (a player's fullscreen button). [Why?](#why-does-this-need-a-setup-script)

## Requirements

- Windows 10 or 11
- Chrome, Brave or Edge **157 or newer**, set as your default browser
- Ideally two browser windows, e.g. one per screen

## Install

**Chrome Web Store:** [install Stay Fullscreen](https://chromewebstore.google.com/detail/stay-fullscreen/icgehiojbpomjfcdhpclpmhhkmbcjaip) (works in Chrome, Brave and Edge). Then download [`stay-fullscreen-setup.zip`](https://github.com/JonasSeifried/stay-fullscreen/releases/latest/download/stay-fullscreen-setup.zip) for the one-time Windows setup below.

**From source (unpacked):**

1. Download this repository (**Code → Download ZIP**, then unzip) or clone it.
2. Open `chrome://extensions` (`brave://extensions`, `edge://extensions`), turn on **Developer mode**, click **Load unpacked** and select the folder.
3. Do the one-time Windows setup below.

## One-time Windows setup

Double-click [`setup/enable-background-links.cmd`](setup/enable-background-links.cmd) once (also in [`stay-fullscreen-setup.zip`](https://github.com/JonasSeifried/stay-fullscreen/releases/latest/download/stay-fullscreen-setup.zip)). That's it: no admin rights, no browser restart. Windows may ask you to confirm running a downloaded file.

**What it changes.** When another app opens a link, Windows runs your default browser's link handler, a command stored in the registry. The script adds Chromium's `--open-in-background` switch to that command, for example for Brave:

```text
before: "C:\...\brave.exe" --single-argument %1
after:  "C:\...\brave.exe" --open-in-background --single-argument %1
```

- It writes only to `HKEY_CURRENT_USER\Software\Classes\<ProgId>\shell\open\command` (for example `BraveHTML`, `ChromeHTML`, `MSEdgeHTM`). That is a per-user override; the browser's own machine-wide entry is not touched.
- It does this for every installed Chromium browser of version 157 or newer and skips everything else (Firefox, older versions).
- It marks its changes, so the undo removes exactly what it added and nothing else.
- It's a short, readable PowerShell script: [`setup/background-links.ps1`](setup/background-links.ps1).

**Preview** what would change, without changing anything:

```powershell
powershell -ExecutionPolicy Bypass -File setup\background-links.ps1 -DryRun
```

**Undo:** double-click [`setup/disable-background-links.cmd`](setup/disable-background-links.cmd). Do this before you uninstall the extension, otherwise links from other apps keep opening as background tabs.

**Run it again** if links start interrupting fullscreen again, for example after setting your default browser again or reinstalling the browser. Both can rewrite the link handler.

## Try it

1. Open two browser windows, ideally one on each screen.
2. Start a video in window 1 and make it fullscreen.
3. Click a link in another app, for example in Discord.

The video stays fullscreen, and the link opens in window 2, even though window 1 was the last one you used.

## Options

Click the toolbar icon to turn the extension on or off (the badge shows OFF). Right-click it → **Options** for:

| Option | Default | What it does |
|---|---|---|
| Bring the other window to the front | on | Only if that window is on another screen, so it never covers the video. Off: the link opens quietly in the other window. |
| Only redirect links from other apps | off | Links you open inside the fullscreen window yourself (e.g. middle-click) stay there. |
| Treat maximized windows like fullscreen | off | For watching videos in a maximized window instead of true fullscreen. |

## Limitations

- **Only links that go through Windows are covered.** Desktop apps (Discord, Slack, Outlook, Explorer, ...) are. Links that stay inside the browser are not: for example Discord running in a browser tab or installed from the browser as an app.
- **If there is no other usable window** (none, or all minimized or fullscreen), the link waits as a background tab in the fullscreen window and the video keeps playing.
- **Background tabs opened by other extensions** while you're in another app are treated like links from other apps and brought to the front.
- **Incognito:** links from other apps always open in a regular window. To keep that window from covering a fullscreen video in an incognito window, allow the extension in incognito.
- **Profiles:** links go to the last used browser profile; tabs can't be moved between profiles.
- **Windows only** for the setup. On other systems only F11 fullscreen is protected.

## FAQ

### Why does this need a setup script?

When another app opens a link, Windows starts the browser with the URL, and the already running browser [adds it as a foreground tab](https://github.com/chromium/chromium/blob/4955b1f10c0942c0270a767a2020c695832b86d4/chrome/browser/ui/startup/startup_browser_creator_impl.cc#L332-L460) in the most recently active window. Switching tabs [exits video fullscreen](https://github.com/chromium/chromium/blob/4955b1f10c0942c0270a767a2020c695832b86d4/chrome/browser/ui/exclusive_access/fullscreen_controller.cc#L575-L581) in that same step, before any extension is even notified. An extension can't re-enter fullscreen afterwards either: browsers only allow that right after a click inside the page.

So the tab switch has to be prevented before it happens. Chromium 157 added the [`--open-in-background`](https://github.com/chromium/chromium/commit/4cf0ffb4318bfc8a1d4938ae98ae19078663930f) switch for exactly this: links passed to a running browser open as background tabs and the window is not activated. Extensions can't set browser switches, so the setup script adds it to the link handler. F11 fullscreen belongs to the window rather than the tab, which is why it works without the setup.

### Does the setup need admin rights or change anything system-wide?

No. It only writes under `HKEY_CURRENT_USER`, for your Windows user. See [What it changes](#one-time-windows-setup).

### What happens if I uninstall the extension but keep the setup?

Links from other apps keep opening as background tabs, and the browser no longer comes to the front for them. Run `disable-background-links.cmd` to go back to normal.

## Privacy

The extension collects no data and makes no network requests. It reads the address and window of newly opened tabs only to decide where to move them, and stores its settings with Chrome's sync storage. Details: [PRIVACY.md](PRIVACY.md).

Permissions: `tabs` (see where new tabs open and move them), `storage` (save your settings).

## Contributing

Bug reports and pull requests are welcome. Please describe your browser and version, Windows version, how your windows and screens are set up, and which app the link came from.

To build the release zips (the extension for the Chrome Web Store, without `setup/` and docs, and the setup scripts on their own):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\pack.ps1
```

The result lands in `dist/`. The icon source is [`assets/icon.svg`](assets/icon.svg) (with a hand-tuned [`assets/icon-16.svg`](assets/icon-16.svg) for the toolbar size).

## License

[MIT](LICENSE) © Jonas Seifried
