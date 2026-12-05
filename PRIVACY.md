# Privacy Policy

*Last updated: December 5, 2026*

Stay Fullscreen is a browser extension for Chrome, Brave and Edge. This policy covers the extension and the optional Windows setup scripts in this repository.

## Data collection

The extension does **not** collect, transmit, sell or share any personal data or browsing data. It makes no network requests and contains no analytics, tracking or remote code.

## What the extension accesses, and why

- **Tabs and windows** (`tabs` permission): when a new tab opens, the extension reads its address, whether it is active, and the state and position of browser windows. It uses this only to decide whether to move the tab to another window. Addresses are never stored.
- **Settings** (`storage` permission): your options are saved with the browser's sync storage, so they follow your browser profile if you use browser sync. While the browser runs, the extension also keeps window and tab IDs and timestamps in session storage. That is deleted when the browser closes.

Nothing leaves your device except through your browser's own sync, which you control in the browser settings.

## Setup scripts

The optional scripts in `setup/` change one registry value per installed Chromium browser under `HKEY_CURRENT_USER` (the browser's link handler command). They make no network requests and collect no data.

## Changes

Changes to this policy are published in this repository.

## Contact

Questions: open an issue at <https://github.com/JonasSeifried/stay-fullscreen/issues> or email contact@jonasseifried.com.
