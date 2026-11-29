import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import vm from "node:vm";

// clone-shared-collection AC-01, AC-02 (SCR-02): the QR button (phone width) and the header code
// (wide screen) open the large QR view, a <dialog> like the photo dialog; its close button, Escape
// and a tap outside (on the backdrop, which is the dialog element itself) close it. The page script
// runs here in node:vm against a small fake DOM with events (no package may be added); no Worker.

const SCRIPT = readFileSync(new URL("../src/session/client/page.js", import.meta.url), "utf8");

class Element {
  constructor(tag, attrs = {}) {
    this.tagName = tag.toUpperCase();
    this.attrs = new Map(Object.entries(attrs));
    this.children = [];
    this.parentNode = null;
    this.listeners = new Map();
    this.dataset = new Proxy({}, { get: (_, key) => this.attrs.get(`data-${String(key)}`) });
    this.classList = {
      add: (c) => this.attrs.set("class", `${this.attrs.get("class") ?? ""} ${c}`.trim()),
      remove: (c) => this.attrs.set("class", (this.attrs.get("class") ?? "").split(" ").filter((x) => x !== c).join(" ")),
      contains: (c) => (this.attrs.get("class") ?? "").split(" ").includes(c),
    };
  }
  append(...nodes) {
    for (const n of nodes) {
      if (typeof n === "string") {
        this.text = (this.text ?? "") + n;
        continue;
      }
      n.parentNode = this;
      this.children.push(n);
    }
    return this;
  }
  getAttribute(name) {
    return this.attrs.get(name) ?? null;
  }
  matches(selector) {
    return selector.split(/(?=[.\[])/).every((part) => {
      if (/^[a-z]/i.test(part)) return this.tagName === part.toUpperCase();
      if (part[0] === ".") return this.classList.contains(part.slice(1));
      const m = /^\[([^=\]]+)(?:="([^"]*)")?\]$/.exec(part);
      return m ? (m[2] === undefined ? this.attrs.has(m[1]) : this.attrs.get(m[1]) === m[2]) : false;
    });
  }
  closest(selector) {
    for (let el = this; el; el = el.parentNode) if (el.matches?.(selector)) return el;
    return null;
  }
  querySelectorAll(selector) {
    const out = [];
    const walk = (el) => {
      for (const child of el.children) {
        if (selector.split(",").some((s) => child.matches(s.trim()))) out.push(child);
        walk(child);
      }
    };
    walk(this);
    return out;
  }
  querySelector(selector) {
    return this.querySelectorAll(selector)[0] ?? null;
  }
  addEventListener(type, fn) {
    if (!this.listeners.has(type)) this.listeners.set(type, []);
    this.listeners.get(type).push(fn);
  }
  /** Bubbles like a real event: the target first, then each parent. */
  dispatch(type, extra = {}) {
    const event = { type, target: this, defaultPrevented: false, preventDefault() { this.defaultPrevented = true; }, ...extra };
    for (let el = this; el; el = el.parentNode) for (const fn of el.listeners?.get(type) ?? []) fn(event);
    return event;
  }
  click() {
    return this.dispatch("click");
  }
  focus() {
    focused = this;
  }
}

class Dialog extends Element {
  constructor(attrs) {
    super("dialog", attrs);
    this.open = false;
  }
  showModal() {
    this.open = true;
  }
  close() {
    if (!this.open) return;
    this.open = false;
    this.dispatch("close");
  }
}

let focused = null;

/** The QR parts of a page as page.ts renders them: header code, actions-row button, the dialog. */
function loadPage({ userAgent = "Mozilla/5.0 (iPhone)", visibility = "visible" } = {}) {
  /** The timers the script sets: run one by hand with `timers[i].fn()`. */
  const timers = [];
  const assigned = [];
  const main = new Element("main", { "data-session": "SID", "data-rev": "1", "data-max-rows": "500" });
  const corner = new Element("button", { class: "qr-corner" }).append(new Element("svg", { class: "qr-code" }));
  const header = new Element("header", { class: "title" }).append(new Element("h1"), corner);
  const button = new Element("button", { class: "btn qr-button" });
  const actions = new Element("p", { class: "actions" }).append(button);
  const close = new Element("button", { "data-qr": "close" });
  const large = new Element("div", { class: "qr-large" }).append(new Element("svg", { class: "qr-code" }));
  const dialog = new Dialog({ class: "qr-dialog" }).append(new Element("div", { class: "dialog-bar" }).append(close), large);
  const openApp = new Element("a", { class: "btn open-app", href: "vocabapp://open/s/SID", "data-intent": "intent://open/s/SID#Intent;scheme=vocabapp;end" });
  actions.append(openApp);
  const toasts = new Element("div", { class: "toasts" });
  main.append(header, actions, dialog, toasts);

  const document = {
    documentElement: new Element("html"),
    visibilityState: visibility,
    activeElement: null,
    createElement: (tag) => new Element(tag),
    querySelector: (selector) => (selector === "main[data-session]" ? main : null),
    addEventListener() {},
  };
  const window = {
    matchMedia: () => ({ matches: false, addEventListener() {} }),
    setTimeout: (fn, ms) => timers.push({ fn, ms }),
    clearTimeout() {},
    addEventListener() {},
    navigator: { userAgent },
    location: { reload() {}, assign: (url) => assigned.push(url) },
  };
  vm.runInContext(
    SCRIPT,
    vm.createContext({
      document,
      window,
      Element,
      HTMLElement: Element,
      HTMLDialogElement: Dialog,
      HTMLAnchorElement: class {},
      HTMLSpanElement: class {},
      HTMLTemplateElement: class {},
      HTMLTableCellElement: class {},
      HTMLImageElement: class {},
      fetch: async () => ({ ok: true, status: 200, json: async () => ({ rev: 1 }) }),
    })
  );
  return { corner, button, dialog, close, large, openApp, toasts, timers, assigned };
}

test("the actions-row QR button opens the large QR view, and its close button closes it", () => {
  const page = loadPage();
  assert.equal(page.dialog.open, false);
  page.button.click();
  assert.equal(page.dialog.open, true);
  assert.equal(focused, page.close, "the close button takes the focus");
  page.close.click();
  assert.equal(page.dialog.open, false);
});

test("the header code opens the large QR view, and Escape closes it", () => {
  const page = loadPage();
  page.corner.querySelector(".qr-code").click();
  assert.equal(page.dialog.open, true);
  const escape = page.dialog.dispatch("keydown", { key: "Escape" });
  assert.equal(page.dialog.open, false);
  assert.equal(escape.defaultPrevented, true);
});

test("a tap outside the code (on the backdrop) closes the view; a tap on the code does not", () => {
  const page = loadPage();
  page.button.click();
  page.large.querySelector(".qr-code").click();
  assert.equal(page.dialog.open, true, "a tap on the code keeps it open");
  page.dialog.click();
  assert.equal(page.dialog.open, false);
});

// clone-shared-collection AC-29 (SCR-01 no-app hint): "Open in the mobile app" opens the app; if the
// page is still visible 1.5 s after the tap, the .toasts hint appears and nothing else changes.
const HINT = "Open in the mobile app needs the app installed";

test("a tap that leaves the page visible for 1.5 s shows the hint and changes nothing else", () => {
  const page = loadPage();
  const before = page.timers.length;
  page.openApp.click();
  const timer = page.timers.slice(before).find((t) => t.ms === 1500);
  assert.ok(timer, "a 1.5 s timer is set by the tap");
  assert.equal(page.toasts.children.length, 0, "no hint before the time is up");
  timer.fn();
  assert.equal(page.toasts.children.length, 1);
  assert.equal(page.toasts.children[0].children[0].text, HINT);
  assert.equal(page.dialog.open, false, "nothing else on the page changes");
  assert.deepEqual(page.assigned, [], "iPhone: the link's own href opens the app, the script navigates nowhere");
});

test("a tap that took the learner away (page hidden after 1.5 s) shows no hint", () => {
  const page = loadPage({ visibility: "hidden" });
  const before = page.timers.length;
  page.openApp.click();
  page.timers.slice(before).find((t) => t.ms === 1500).fn();
  assert.equal(page.toasts.children.length, 0);
});

test("on Android the tap opens the intent link (with the page as browser fallback) instead of the scheme", () => {
  const page = loadPage({ userAgent: "Mozilla/5.0 (Linux; Android 14; Pixel 8)" });
  const event = page.openApp.click();
  assert.equal(event.defaultPrevented, true);
  assert.deepEqual(page.assigned, ["intent://open/s/SID#Intent;scheme=vocabapp;end"]);
});
