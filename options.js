document.querySelectorAll("[data-i18n]").forEach((el) => {
  el.textContent = chrome.i18n.getMessage(el.dataset.i18n);
});

const keys = Object.keys(DEFAULTS);
const saved = document.getElementById("saved");
let timer;

chrome.storage.sync.get(DEFAULTS).then((s) => {
  for (const k of keys) {
    const box = document.getElementById(k);
    box.checked = s[k];
    box.addEventListener("change", async () => {
      await chrome.storage.sync.set({ [k]: box.checked });
      saved.textContent = chrome.i18n.getMessage("saved");
      clearTimeout(timer);
      timer = setTimeout(() => (saved.textContent = ""), 1200);
    });
  }
});

// Keep the checkboxes in sync with changes made elsewhere (toolbar icon, other devices).
chrome.storage.onChanged.addListener((changes, area) => {
  if (area !== "sync") return;
  for (const [k, { newValue }] of Object.entries(changes)) {
    const box = keys.includes(k) && document.getElementById(k);
    if (box) box.checked = newValue ?? DEFAULTS[k];
  }
});
