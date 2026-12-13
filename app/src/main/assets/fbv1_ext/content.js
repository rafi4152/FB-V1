(function() {
  if (window.__fbv1ExtInit) return;
  window.__fbv1ExtInit = 1;

  function notifyNative(payload) {
    try { payload.forwardToNative = true; browser.runtime.sendMessage(payload); } catch (e) {}
  }

  function injectCleanCss() {
    if (document.getElementById("_fbv1_clean_css")) return;
    const st = document.createElement("style");
    st.id = "_fbv1_clean_css";
    st.textContent = `a[href*="play.google.com/store/apps/details?id=com.facebook"],div[data-sigil="MTopBlueBarHeader"] a[href*="fb://"]{display:none!important;}`;
    (document.head || document.documentElement).appendChild(st);
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", injectCleanCss, { once: true });
  else injectCleanCss();

  function setNightMode(enable) {
    let st = document.getElementById("_fbv1_night_css");
    if (enable) {
      if (!st) {
        st = document.createElement("style"); st.id = "_fbv1_night_css";
        st.textContent = `html{filter:invert(90%) hue-rotate(180deg)!important;background:#111!important;} img,video,picture,svg,canvas,[style*="background-image"]{filter:invert(100%) hue-rotate(180deg)!important;}`;
        (document.head || document.documentElement).appendChild(st);
      }
    } else if (st) st.remove();
  }

  function unlockCopy() {
    let st = document.getElementById("_fbv1_cp");
    if (!st) {
      st = document.createElement("style"); st.id = "_fbv1_cp";
      st.textContent = `*,*::before,*::after{user-select:text!important;-webkit-user-select:text!important;}`;
      (document.head || document.documentElement).appendChild(st);
    }
    ["copy","cut","contextmenu","selectstart"].forEach(ev => document.addEventListener(ev, e => e.stopPropagation(), true));
    notifyNative({ type: "TOAST", text: "🔓 Copy & Text Selection আনলক হয়েছে!" });
  }

  function openFind() {
    const old = document.getElementById("_fbv1_find"); if (old) { old.remove(); return; }
    const bar = document.createElement("div"); bar.id = "_fbv1_find";
    bar.style.cssText = "position:fixed;top:8px;left:10px;right:10px;z-index:2147483647;display:flex;gap:6px;align-items:center;background:#0F172A;border:1.5px solid #1877F2;border-radius:12px;padding:8px;box-shadow:0 8px 24px rgba(0,0,0,0.85);font-family:system-ui,sans-serif;";
    bar.innerHTML = `<input id="_fbv1_fq" placeholder="পেজে খুঁজুন..." style="flex:1;background:#1E293B;color:#FFF;border:1px solid #334155;border-radius:8px;padding:7px;font-size:13px;"><button id="_fbv1_fn" style="background:#1877F2;color:#FFF;border:0;border-radius:8px;padding:7px 12px;font-weight:800;">Next</button><button id="_fbv1_fx" style="background:#EF4444;color:#FFF;border:0;border-radius:8px;padding:7px 10px;font-weight:800;">✕</button>`;
    document.body.appendChild(bar);
    const inp = document.getElementById("_fbv1_fq"); inp.focus();
    document.getElementById("_fbv1_fn").onclick = () => { if (inp.value) window.find(inp.value, false, false, true); };
    inp.addEventListener("keydown", e => { if (e.key === "Enter" && inp.value) window.find(inp.value, false, false, true); });
    document.getElementById("_fbv1_fx").onclick = () => bar.remove();
  }

  function openSource() {
    const old = document.getElementById("_fbv1_src"); if (old) { old.remove(); return; }
    const m = document.createElement("div"); m.id = "_fbv1_src";
    m.style.cssText = "position:fixed;inset:12px;z-index:2147483647;background:#0F172A;color:#A7F3D0;border:2px solid #1877F2;border-radius:14px;padding:10px;display:flex;flex-direction:column;font-family:monospace;";
    const html = (document.documentElement.outerHTML || "").slice(0, 65000);
    m.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;"><b style="color:#60A5FA;font-family:system-ui;">💻 Page Source</b><button id="_fbv1_sx" style="background:#EF4444;color:#fff;border:0;border-radius:6px;padding:5px 10px;font-weight:800;">✕</button></div><textarea readonly style="flex:1;background:#1E293B;color:#D1FAE5;border:1px solid #334155;border-radius:8px;padding:8px;font-size:11px;"></textarea>`;
    document.body.appendChild(m);
    m.querySelector("textarea").value = html;
    document.getElementById("_fbv1_sx").onclick = () => m.remove();
  }

  function openConsole() {
    const old = document.getElementById("_fbv1_cons"); if (old) { old.remove(); return; }
    const m = document.createElement("div"); m.id = "_fbv1_cons";
    m.style.cssText = "position:fixed;left:8px;right:8px;bottom:10px;height:44vh;z-index:2147483647;background:#0F172A;color:#F8FAFC;border:2px solid #1877F2;border-radius:14px;padding:10px;display:flex;flex-direction:column;font-family:monospace;font-size:11px;";
    m.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;"><b style="color:#60A5FA;font-family:system-ui;">🧪 JS Console</b><button id="_fbv1_cx" style="background:#EF4444;color:#fff;border:0;border-radius:6px;padding:4px 10px;font-weight:800;">✕</button></div><div id="_fbv1_cout" style="flex:1;overflow:auto;background:#1E293B;border-radius:8px;padding:7px;color:#34D399;white-space:pre-wrap;margin-bottom:6px;">UA: ${navigator.userAgent}\nURL: ${location.href}\nWebDriver: ${navigator.webdriver}</div><div style="display:flex;gap:6px;"><input id="_fbv1_cin" placeholder="JS code..." style="flex:1;background:#1E293B;color:#FFF;border:1px solid #334155;border-radius:8px;padding:7px;"><button id="_fbv1_crun" style="background:#1877F2;color:#FFF;border:0;border-radius:8px;padding:7px 14px;font-weight:800;">Run</button></div>`;
    document.body.appendChild(m);
    document.getElementById("_fbv1_cx").onclick = () => m.remove();
    document.getElementById("_fbv1_crun").onclick = () => {
      const code = document.getElementById("_fbv1_cin").value, out = document.getElementById("_fbv1_cout");
      try { out.textContent += "\n> " + code + "\n" + String((new Function("return (" + code + ")"))()); }
      catch (e) { out.textContent += "\n> " + code + "\nERR: " + e.message; }
      out.scrollTop = out.scrollHeight;
    };
  }

  let hiderOn = false;
  document.addEventListener("click", function(e) {
    if (!hiderOn) return;
    if (e.target && !e.target.closest("#_fbv1_find,#_fbv1_src,#_fbv1_cons,#_fbv1_auto,#_fbv1_grab")) {
      e.preventDefault(); e.stopPropagation(); e.target.style.display = "none"; hiderOn = false;
      notifyNative({ type: "TOAST", text: "✅ এলিমেন্ট লুকানো হয়েছে!" });
    }
  }, true);

  function openGrabber() {
    const found = new Set();
    document.querySelectorAll("video").forEach(v => {
      if (v.currentSrc && v.currentSrc.startsWith("http")) found.add(v.currentSrc);
      if (v.src && v.src.startsWith("http")) found.add(v.src);
      v.querySelectorAll("source").forEach(s => { if (s.src && s.src.startsWith("http")) found.add(s.src); });
    });
    try {
      const html = document.documentElement.innerHTML || "";
      const re = /https?:\\\/\\\/[^"'\s]+?fbcdn\.net[^"'\s]+?\.mp4[^"'\s]*/gi;
      (html.match(re) || []).slice(0, 6).forEach(u => found.add(u.replace(/\\\//g, "/").replace(/\\u0026/g, "&").replace(/&amp;/g, "&")));
    } catch (e) {}
    const list = [...found].slice(0, 4);
    const old = document.getElementById("_fbv1_grab"); if (old) old.remove();
    const box = document.createElement("div"); box.id = "_fbv1_grab";
    box.style.cssText = "position:fixed;left:50%;bottom:24px;transform:translateX(-50%);z-index:2147483647;width:290px;background:#0F172A;color:#F8FAFC;border:2px solid #1877F2;border-radius:16px;padding:11px;box-shadow:0 12px 30px rgba(0,0,0,0.88);font-family:system-ui,sans-serif;font-size:12px;";
    box.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;"><b style="color:#60A5FA;">🎬 FB Video / Reels Grabber</b><span id="_fbv1_gx" style="color:#FB7185;font-weight:900;cursor:pointer;padding:2px 7px;">✕</span></div><div id="_fbv1_gb"></div>`;
    document.body.appendChild(box);
    document.getElementById("_fbv1_gx").onclick = () => box.remove();
    const gb = document.getElementById("_fbv1_gb");
    if (!list.length) { gb.innerHTML = "<div style='color:#FDE68A;'>⚠️ সরাসরি MP4 পাওয়া যায়নি — ভিডিওটি প্লে করে আবার চেষ্টা করো।</div>"; return; }
    list.forEach((u, idx) => {
      const row = document.createElement("div"); row.style.cssText = "display:flex;gap:6px;align-items:center;margin-bottom:6px;background:#1E293B;border-radius:8px;padding:6px;";
      const lbl = document.createElement("span"); lbl.textContent = "🎥 Video #" + (idx + 1); lbl.style.cssText = "flex:1;color:#F8FAFC;font-weight:700;";
      const bCp = document.createElement("button"); bCp.textContent = "📋"; bCp.style.cssText = "background:#1877F2;color:#FFF;border:0;border-radius:6px;padding:5px 9px;font-weight:800;";
      bCp.onclick = () => { notifyNative({ type: "COPY_TEXT", label: "FB Video URL", text: u }); box.remove(); };
      const bDl = document.createElement("button"); bDl.textContent = "📥 Save"; bDl.style.cssText = "background:#10B981;color:#FFF;border:0;border-radius:6px;padding:5px 10px;font-weight:800;";
      bDl.onclick = () => { notifyNative({ type: "DOWNLOAD_URL", url: u }); box.remove(); };
      row.appendChild(lbl); row.appendChild(bCp); row.appendChild(bDl); gb.appendChild(row);
    });
  }

  let autoRun = false, autoTimer = null, autoDone = 0, autoTarget = 20, autoMode = "warmup";
  const seenBtns = new WeakSet();
  function stopAuto(msg) { autoRun = false; if (autoTimer) { clearTimeout(autoTimer); autoTimer = null; } const st = document.getElementById("_fbv1_ast"); if (st) st.textContent = msg || "⏹ বন্ধ"; }
  function openAutomator() {
    let box = document.getElementById("_fbv1_auto");
    if (!box) {
      box = document.createElement("div"); box.id = "_fbv1_auto";
      box.style.cssText = "position:fixed;top:52px;left:50%;transform:translateX(-50%);z-index:2147483647;width:296px;background:#0F172A;color:#F8FAFC;border:2px solid #1877F2;border-radius:16px;padding:12px;box-shadow:0 14px 36px rgba(0,0,0,0.92);font-family:system-ui,sans-serif;font-size:12px;";
      box.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;"><b style="color:#60A5FA;">📘 FB Human Automator</b><span id="_fbv1_ax" style="background:#7F1D1D;color:#FFF;border-radius:6px;padding:3px 8px;font-weight:900;cursor:pointer;">✕</span></div><select id="_fbv1_amode" style="width:100%;background:#1E293B;color:#FFF;border:1px solid #334155;border-radius:8px;padding:7px;margin-bottom:7px;"><option value="warmup">🔥 Viral Warm-Up (Human Scroll)</option><option value="like">👍 Smart Like (Safe 2-5s Delay)</option><option value="follow">➕ Smart Follow / Join</option></select><div style="display:flex;gap:6px;margin-bottom:7px;"><input id="_fbv1_acnt" type="number" value="20" min="1" max="200" style="width:76px;background:#1E293B;color:#fff;border:1px solid #334155;border-radius:8px;padding:7px;"><button id="_fbv1_ago" style="flex:1;background:#1877F2;color:#FFF;border:0;border-radius:8px;padding:8px;font-weight:800;">🚀 শুরু</button><button id="_fbv1_astp" style="background:#EF4444;color:#FFF;border:0;border-radius:8px;padding:8px 12px;font-weight:800;">⏹</button></div><div id="_fbv1_ast" style="color:#34D399;font-size:11px;text-align:center;">⚡ Safe Human-Delay Ready</div>`;
      document.body.appendChild(box);
      document.getElementById("_fbv1_ax").onclick = () => { stopAuto(); box.remove(); };
      document.getElementById("_fbv1_astp").onclick = () => stopAuto("⏹ থামানো হয়েছে");
      document.getElementById("_fbv1_ago").onclick = () => {
        autoMode = document.getElementById("_fbv1_amode").value;
        autoTarget = Math.max(1, Math.min(200, parseInt(document.getElementById("_fbv1_acnt").value, 10) || 20));
        autoDone = 0; autoRun = true; stepAuto();
      };
    }
    box.style.display = "block";
  }
  function stepAuto() {
    if (!autoRun) return;
    if (autoDone >= autoTarget) { stopAuto("🎉 সম্পন্ন! " + autoDone + "/" + autoTarget + " ✓"); return; }
    const st = document.getElementById("_fbv1_ast");
    const delay = 2200 + Math.floor(Math.random() * 2600);
    if (autoMode === "warmup") {
      window.scrollBy({ top: 380 + Math.floor(Math.random() * 320), behavior: "smooth" });
      autoDone++; if (st) st.textContent = "🔥 Warm-Up " + autoDone + "/" + autoTarget;
      autoTimer = setTimeout(stepAuto, delay); return;
    }
    const want = autoMode === "like" ? /^like$/i : /^(follow|join|add friend)$/i;
    let found = null;
    for (const el of document.querySelectorAll('[role="button"], button, a')) {
      if (seenBtns.has(el)) continue;
      const lbl = ((el.getAttribute("aria-label") || "") || (el.innerText || "")).trim();
      if (want.test(lbl)) {
        const r = el.getBoundingClientRect();
        if (r.width > 16 && r.height > 14 && r.top > 40 && r.bottom < window.innerHeight - 30) { found = el; break; }
      }
    }
    if (found) { seenBtns.add(found); found.click(); autoDone++; if (st) st.textContent = "✅ " + autoMode.toUpperCase() + " " + autoDone + "/" + autoTarget; }
    else { window.scrollBy({ top: 440, behavior: "smooth" }); if (st) st.textContent = "👀 টার্গেট খুঁজছে (" + autoDone + "/" + autoTarget + ")"; }
    autoTimer = setTimeout(stepAuto, delay);
  }

  browser.runtime.onMessage.addListener((msg) => {
    if (!msg || !msg.cmd) return;
    if (msg.cmd === "NIGHT_MODE") setNightMode(msg.enabled);
    else if (msg.cmd === "FIND_IN_PAGE") openFind();
    else if (msg.cmd === "VIEW_SOURCE") openSource();
    else if (msg.cmd === "WEB_CONSOLE") openConsole();
    else if (msg.cmd === "ELEMENT_HIDER") { hiderOn = !hiderOn; notifyNative({ type: "TOAST", text: hiderOn ? "🎯 বিরক্তিকর এলিমেন্টে ট্যাপ করলেই লুকাবে!" : "🎯 Element Hider OFF" }); }
    else if (msg.cmd === "UNLOCK_COPY") unlockCopy();
    else if (msg.cmd === "COPY_ALL_LINKS") {
      const links = [...new Set([...document.querySelectorAll("a[href^='http']")].map(a => a.href))].slice(0, 80);
      notifyNative(links.length ? { type: "COPY_TEXT", label: links.length + " Links", text: links.join("\n") } : { type: "TOAST", text: "⚠️ কোনো লিংক নেই" });
    }
    else if (msg.cmd === "SCROLL_TOP") window.scrollTo({ top: 0, behavior: "smooth" });
    else if (msg.cmd === "SCROLL_BOTTOM") window.scrollTo({ top: document.body.scrollHeight, behavior: "smooth" });
    else if (msg.cmd === "OPEN_AUTOMATOR") openAutomator();
    else if (msg.cmd === "OPEN_GRABBER") openGrabber();
    else if (msg.cmd === "RUN_JS" && msg.code) {
      try { (new Function(msg.code))(); } catch (e) { notifyNative({ type: "TOAST", text: "JS Err: " + e.message }); }
    }
  });

  let lastReportedName = "", lastReportedState = "";
  setInterval(() => {
    if (document.hidden) return;
    if (!(location.hostname || "").toLowerCase().includes("facebook.com")) return;
    const p = (location.pathname || "").toLowerCase();
    const txt = (document.body ? document.body.innerText : "").slice(0, 700).toLowerCase();
    if (p.includes("/checkpoint/") || txt.includes("we suspended your account") || txt.includes("180 days left to appeal")) {
      if (lastReportedState !== "SUSPENDED") { lastReportedState = "SUSPENDED"; notifyNative({ type: "FB_STATUS", status: "SUSPENDED" }); }
    }
    if (!lastReportedName) {
      const profA = document.querySelector('a[href*="/profile.php"], a[aria-label*="Profile"]');
      const cand = profA ? (profA.innerText || "").trim() : "";
      if (cand && cand.length >= 2 && cand.length <= 36 && !/^(profile|menu|home|log in|facebook)$/i.test(cand)) {
        lastReportedName = cand; notifyNative({ type: "FB_NAME", name: cand });
      }
    }
  }, 5000);
})();
