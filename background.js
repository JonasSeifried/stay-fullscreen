importScripts("defaults.js");

const getSettings = () => chrome.storage.sync.get(DEFAULTS);

// Only real pages get redirected. This skips the new-tab page (Ctrl+T),
// about:blank, chrome://, extension pages and custom new-tab extensions.
const WEB_URL = /^(https?|file):/i;

// After a browser start or a freshly created window, background tabs are
// usually session restore, not a link from another app.
const STARTUP_GRACE_MS = 10_000;
const NEW_WINDOW_GRACE_MS = 3_000;

// ---------------------------------------------------------------------------
// Session state, kept in memory and mirrored to storage.session so it
// survives service-worker restarts (but not browser restarts).
//   focusOrder: window ids, most recently focused first
//   activeTabs: { [windowId]: { current, previous } }
//   windowBorn: { [windowId]: timestamp }
//   startupAt:  timestamp of the last browser start
// ---------------------------------------------------------------------------
let state = null;
let loading = null;
let writing = Promise.resolve();

function loadState() {
  if (state) return Promise.resolve(state);
  loading ??= chrome.storage.session
    .get({ focusOrder: [], activeTabs: {}, windowBorn: {}, startupAt: 0 })
    .then((s) => (state = s));
  return loading;
}

// fn mutates the shared state synchronously, so concurrent events can't
// overwrite each other's changes.
async function mutate(fn) {
  const s = await loadState();
  fn(s);
  writing = writing
    .then(() => chrome.storage.session.set(s))
    .catch((e) => console.warn("Stay Fullscreen: saving state failed", e));
  return writing;
}

chrome.windows.onFocusChanged.addListener((windowId) => {
  if (windowId === chrome.windows.WINDOW_ID_NONE) return;
  mutate((s) => {
    s.focusOrder = [windowId, ...s.focusOrder.filter((id) => id !== windowId)].slice(0, 20);
  });
});

chrome.windows.onCreated.addListener((win) => {
  mutate((s) => {
    s.windowBorn[win.id] = Date.now();
  });
});

chrome.windows.onRemoved.addListener((windowId) => {
  mutate((s) => {
    s.focusOrder = s.focusOrder.filter((id) => id !== windowId);
    delete s.activeTabs[windowId];
    delete s.windowBorn[windowId];
  });
});

chrome.tabs.onActivated.addListener(({ tabId, windowId }) => {
  mutate((s) => {
    const entry = s.activeTabs[windowId];
    if (entry?.current === tabId) return;
    s.activeTabs[windowId] = { current: tabId, previous: entry?.current };
  });
});

// ---------------------------------------------------------------------------
// Core logic
// ---------------------------------------------------------------------------
const isFullscreenLike = (win, s) =>
  win.state === "fullscreen" || (s.maximizedCounts && win.state === "maximized");

// True if the middle of window a lies inside window b, i.e. they share a screen.
const sharesScreen = (a, b) => {
  const cx = a.left + a.width / 2;
  const cy = a.top + a.height / 2;
  return cx >= b.left && cx < b.left + b.width && cy >= b.top && cy < b.top + b.height;
};

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function pickTargetWindow(sourceWin, tab) {
  const all = await chrome.windows.getAll({ windowTypes: ["normal"] });
  const candidates = all.filter(
    (w) =>
      w.id !== sourceWin.id &&
      w.incognito === tab.incognito &&
      w.state !== "minimized" &&
      w.state !== "fullscreen"
  );
  if (!candidates.length) return null;
  const { focusOrder } = await loadState();
  const rank = (w) => {
    const i = focusOrder.indexOf(w.id);
    return i === -1 ? Infinity : i;
  };
  candidates.sort((a, b) => rank(a) - rank(b));
  return candidates[0];
}

// tabs.move fails while the user is dragging a tab; retry briefly.
async function moveTab(tabId, windowId) {
  for (let attempt = 0; ; attempt++) {
    try {
      return await chrome.tabs.move(tabId, { windowId, index: -1 });
    } catch (e) {
      if (attempt >= 5 || !/cannot be edited/i.test(String(e?.message))) throw e;
      await sleep(100);
    }
  }
}

// A new tab appeared in a fullscreen window: move it to the other window.
async function redirect(tab, sourceWin, s, external) {
  const target = await pickTargetWindow(sourceWin, tab);
  if (!target) {
    // Nowhere to go. In real fullscreen the tab waits in the background and
    // the video keeps playing. A merely maximized window ("treat maximized
    // like fullscreen") has no fullscreen to lose, so show the link there.
    if (external && sourceWin.state !== "fullscreen") await bringExternalTabToFront(tab, sourceWin, s);
    return;
  }

  const { activeTabs } = await loadState();
  const entry = activeTabs[sourceWin.id];
  const previousTabId = entry && (entry.current === tab.id ? entry.previous : entry.current);

  await moveTab(tab.id, target.id);

  // Background tabs from a middle-click stay in the background.
  // Links from other apps and foreground tabs become active.
  const activate = tab.active || external;
  if (activate) await chrome.tabs.update(tab.id, { active: true });

  // If Chrome had switched the fullscreen window to the new tab (F11
  // fullscreen, or the setup switch isn't active), switch back.
  if (tab.active && previousTabId !== undefined) {
    const prev = await chrome.tabs.get(previousTabId).catch(() => null);
    if (prev?.windowId === sourceWin.id) await chrome.tabs.update(prev.id, { active: true });
  }

  // On a single screen, focusing the other window would cover the video.
  const sameScreen = sharesScreen(target, sourceWin);
  if (activate && s.focusTarget && !sameScreen) {
    await chrome.windows.update(target.id, { focused: true });
  }
}

// With --open-in-background every link from another app arrives as a
// background tab. When it didn't land in a fullscreen window, restore the
// usual behaviour: show the tab and bring the window to the front.
async function bringExternalTabToFront(tab, win, s) {
  const { startupAt, windowBorn } = await loadState();
  const now = Date.now();
  if (now - startupAt < STARTUP_GRACE_MS) return;
  if (now - (windowBorn[win.id] ?? 0) < NEW_WINDOW_GRACE_MS) return;

  await chrome.tabs.update(tab.id, { active: true });

  // Another window may still be showing a fullscreen video (e.g. an incognito
  // window: external links always go to a regular one). Apply the same rules
  // as when moving a tab, so this window doesn't cover the video.
  const all = await chrome.windows.getAll({ windowTypes: ["normal"] });
  const videos = all.filter((w) => w.id !== win.id && w.state === "fullscreen");
  const covers = videos.some((v) => sharesScreen(win, v));
  if (videos.length && (!s.focusTarget || covers)) return;
  await chrome.windows.update(win.id, { focused: true });
}

async function handleNewTab(tab) {
  const s = await getSettings();
  const url = tab.pendingUrl || tab.url || "";
  if (!s.enabled) return;
  if (!WEB_URL.test(url)) return;

  // Links from other apps can't be recognised by a missing opener: Chrome sets
  // the opener to the window's active tab for them too. But with
  // --open-in-background they arrive as background tabs while the browser
  // doesn't have focus, whereas a middle-click always happens inside the
  // focused browser.
  const browserFocused = (await chrome.windows.getLastFocused()).focused;
  const external = !tab.active && !browserFocused;
  // Only background tabs (middle-click) count as opened from a page. A new
  // foreground tab can't be told apart from an external link when the setup
  // switch isn't active, so it is always redirected.
  const fromPage = !external && !tab.active && tab.openerTabId !== undefined;
  const win = await chrome.windows.get(tab.windowId);
  if (win.type !== "normal") return;

  if (isFullscreenLike(win, s)) {
    if (fromPage && s.onlyExternal) return;
    await redirect(tab, win, s, external);
  } else if (external) {
    await bringExternalTabToFront(tab, win, s);
  }
}

chrome.tabs.onCreated.addListener((tab) => {
  handleNewTab(tab).catch((e) => console.warn("Stay Fullscreen:", e));
});

// ---------------------------------------------------------------------------
// Toolbar icon = on/off switch
// ---------------------------------------------------------------------------
async function renderBadge() {
  const { enabled } = await getSettings();
  await chrome.action.setBadgeText({ text: enabled ? "" : chrome.i18n.getMessage("badgeOff") });
  await chrome.action.setBadgeBackgroundColor({ color: "#777" });
  await chrome.action.setTitle({
    title: chrome.i18n.getMessage(enabled ? "actionTitleOn" : "actionTitleOff")
  });
}

chrome.action.onClicked.addListener(async () => {
  const { enabled } = await getSettings();
  await chrome.storage.sync.set({ enabled: !enabled });
});

chrome.storage.onChanged.addListener((changes, area) => {
  if (area === "sync" && changes.enabled) renderBadge();
});

chrome.runtime.onStartup.addListener(() => {
  mutate((s) => {
    s.startupAt = Date.now();
  });
});

chrome.runtime.onInstalled.addListener((details) => {
  if (details.reason === "install") chrome.runtime.openOptionsPage();
});

// Runs on every service-worker start, so the badge is also right after the
// extension is disabled and enabled again.
renderBadge();
