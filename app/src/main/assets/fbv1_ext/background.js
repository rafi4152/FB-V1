(function() {
  let port = null;
  let lastAutoSyncKey = "";

  function connectNative() {
    try {
      port = browser.runtime.connectNative("fbv1_native");
      port.onMessage.addListener(handleNativeMessage);
      port.onDisconnect.addListener(() => { port = null; setTimeout(connectNative, 1000); });
      port.postMessage({ type: "EXT_READY", ts: Date.now() });
    } catch (e) { setTimeout(connectNative, 1500); }
  }

  function guessBaseDomain(targetUrl, rawCookies) {
    const s = ((targetUrl || "") + " " + (rawCookies || "")).toLowerCase();
    if (s.includes("c_user=") || s.includes("facebook.com") || s.includes("fbcdn")) return "facebook.com";
    if (s.includes("auth_token=") || s.includes("x.com") || s.includes("twitter.com")) return "x.com";
    try {
      if (targetUrl && targetUrl.startsWith("http")) {
        const h = new URL(targetUrl).hostname.replace(/^(www\.|m\.|mbasic\.|mobile\.)/, "");
        if (h && h.includes(".")) return h;
      }
    } catch (e) {}
    return "facebook.com";
  }

  function parseCookieInput(raw, defDom) {
    const list = [];
    const s = (raw || "").trim();
    if (!s) return list;

    if (s.startsWith("[")) {
      try {
        const arr = JSON.parse(s);
        for (const it of arr) {
          if (it && it.name && it.value !== undefined) {
            const nm = String(it.name).trim(), vl = String(it.value).trim();
            if (!nm || !vl) continue;
            list.push({
              name: nm, value: vl,
              domain: (it.domain || ("." + defDom)).replace(/^https?:\/\//, ""),
              path: it.path || "/",
              httpOnly: Boolean(it.httpOnly || ["xs","sb","datr","fr","auth_token"].includes(nm)),
              secure: it.secure !== false
            });
          }
        }
        return list;
      } catch (e) {}
    }

    for (const line of s.split(/\r?\n/)) {
      const ln = line.trim();
      if (!ln || ln.startsWith("#")) continue;
      if (ln.includes("\t")) {
        const cols = ln.split("\t");
        if (cols.length >= 7) {
          list.push({
            name: cols[5].trim(), value: cols[6].trim(), domain: cols[0].trim(), path: cols[2].trim() || "/",
            httpOnly: ["xs","sb","datr","fr","auth_token"].includes(cols[5].trim()), secure: true
          });
          continue;
        }
      }
      for (const part of ln.split(";")) {
        const eq = part.indexOf("=");
        if (eq > 0) {
          const k = part.slice(0, eq).trim(), v = part.slice(eq + 1).trim();
          if (k && v && !["path","domain","expires","max-age","secure","httponly","samesite"].includes(k.toLowerCase())) {
            list.push({
              name: k, value: v, domain: "." + defDom, path: "/",
              httpOnly: ["xs","sb","datr","fr","auth_token"].includes(k), secure: true
            });
          }
        }
      }
    }
    return list;
  }

  async function getAllStoreIds() {
    const ids = new Set(["firefox-default"]);
    try {
      const stores = await browser.cookies.getAllCookieStores();
      for (const st of stores) if (st && st.id) ids.add(st.id);
    } catch (e) {}
    return [...ids];
  }

  async function importCookies(raw, targetUrl) {
    const defDom = guessBaseDomain(targetUrl, raw);
    const parsed = parseCookieInput(raw, defDom);
    if (!parsed.length) return { ok: false, count: 0, domain: defDom, c_user: "", header: "" };

    const storeIds = await getAllStoreIds();
    const exp = Math.floor(Date.now() / 1000) + 31536000;
    let okCount = 0, cUser = "";
    const outMap = {};

    for (const c of parsed) {
      if (c.name === "c_user") cUser = c.value;
      outMap[c.name] = c.value;
      const cleanDom = c.domain.replace(/^\./, "");
      const targetBaseUrl = "https://" + (cleanDom === "facebook.com" ? "www.facebook.com" : cleanDom) + "/";

      for (const sid of storeIds) {
        try {
          await browser.cookies.set({
            url: targetBaseUrl, name: c.name, value: c.value,
            domain: "." + cleanDom, path: c.path || "/",
            secure: true, httpOnly: c.httpOnly, expirationDate: exp, storeId: sid
          });
          if (sid === "firefox-default") okCount++;
        } catch (e) {
          try {
            await browser.cookies.set({
              url: targetBaseUrl, name: c.name, value: c.value,
              domain: "." + cleanDom, path: "/", secure: true, expirationDate: exp
            });
            if (sid === "firefox-default") okCount++;
          } catch (e2) {}
        }
      }
    }
    const header = Object.keys(outMap).map(k => k + "=" + outMap[k]).join("; ");
    return { ok: okCount > 0 || parsed.length > 0, count: Object.keys(outMap).length, domain: defDom, c_user: cUser, header };
  }

  async function exportCookies(targetUrl) {
    const dom = guessBaseDomain(targetUrl, "");
    const storeIds = await getAllStoreIds();
    const map = {}, seen = new Set(), jsonList = [];
    for (const sid of storeIds) {
      try {
        const all = await browser.cookies.getAll({ domain: dom, storeId: sid });
        for (const c of all) {
          if (c && c.name && c.value && !seen.has(c.name)) {
            seen.add(c.name); map[c.name] = c.value;
            jsonList.push({ name: c.name, value: c.value, domain: c.domain, path: c.path, secure: c.secure, httpOnly: c.httpOnly });
          }
        }
      } catch (e) {}
    }
    if (!Object.keys(map).length) {
      try {
        const all2 = await browser.cookies.getAll({ domain: dom });
        for (const c of all2) {
          if (c && c.name && c.value && !seen.has(c.name)) {
            seen.add(c.name); map[c.name] = c.value;
            jsonList.push({ name: c.name, value: c.value, domain: c.domain, path: c.path, secure: c.secure, httpOnly: c.httpOnly });
          }
        }
      } catch (e) {}
    }
    const header = Object.keys(map).map(k => k + "=" + map[k]).join("; ");
    return { count: Object.keys(map).length, domain: dom, c_user: map["c_user"] || "", xs: map["xs"] || "", header, json: JSON.stringify(jsonList) };
  }

  async function clearCookies(targetUrl) {
    const dom = guessBaseDomain(targetUrl, "");
    const storeIds = await getAllStoreIds();
    let cleared = 0;
    for (const sid of storeIds) {
      try {
        const all = await browser.cookies.getAll({ domain: dom, storeId: sid });
        for (const c of all) {
          const d = (c.domain || dom).replace(/^\./, "");
          try { await browser.cookies.remove({ url: "https://" + d + (c.path || "/"), name: c.name, storeId: sid }); cleared++; } catch (e) {}
        }
      } catch (e) {}
    }
    return { cleared, domain: dom };
  }

  async function sendToTabs(cmdObj) {
    try {
      let tabs = await browser.tabs.query({ active: true });
      if (!tabs || !tabs.length) tabs = await browser.tabs.query({});
      for (const t of tabs) {
        if (t && t.id != null) { try { await browser.tabs.sendMessage(t.id, cmdObj); } catch (e) {} }
      }
    } catch (e) {}
  }

  async function handleNativeMessage(msg) {
    if (!msg || !msg.type) return;
    if (msg.type === "IMPORT_COOKIES") {
      const res = await importCookies(msg.raw || "", msg.targetUrl || "https://m.facebook.com/");
      if (port) port.postMessage({ type: "IMPORT_RESULT", reqId: msg.reqId || "", ...res });
    } else if (msg.type === "EXPORT_COOKIES") {
      const res = await exportCookies(msg.targetUrl || "https://m.facebook.com/");
      if (port) port.postMessage({ type: "EXPORT_RESULT", reqId: msg.reqId || "", silent: Boolean(msg.silent), ...res });
    } else if (msg.type === "CLEAR_COOKIES") {
      const res = await clearCookies(msg.targetUrl || "https://m.facebook.com/");
      if (port) port.postMessage({ type: "CLEAR_RESULT", ...res });
    } else if (msg.type === "CONTENT_CMD") {
      await sendToTabs(msg);
    }
  }

  browser.cookies.onChanged.addListener((info) => {
    try {
      if (!info || info.removed || !info.cookie) return;
      const nm = info.cookie.name, dom = (info.cookie.domain || "").toLowerCase();
      if (dom.includes("facebook.com") && (nm === "c_user" || nm === "xs")) {
        const key = nm + ":" + info.cookie.value;
        if (key !== lastAutoSyncKey) {
          lastAutoSyncKey = key;
          setTimeout(async () => {
            const res = await exportCookies("https://m.facebook.com/");
            if (port && res.c_user && res.xs) port.postMessage({ type: "EXPORT_RESULT", silent: true, ...res });
          }, 1200);
        }
      }
    } catch (e) {}
  });

  browser.runtime.onMessage.addListener((msg) => {
    if (port && msg && msg.forwardToNative) port.postMessage(msg);
  });

  connectNative();
})();
