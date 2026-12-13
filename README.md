# 📘 FB V1 — Clean GeckoView 153 Facebook Anti-Detect Browser

Built for `rafi4152/FB-V1` on **Mozilla GeckoView 153 (`arm64-v8a`)**.

## Core Features
- **Physical Per-Profile Isolation (`--profile`):** Every profile runs in its own isolated Gecko profile folder (`fbv1_profiles/<id>/`), eliminating cross-slot cookie conflicts and SQLite hangs.
- **1-Tap Working HttpOnly Cookie Vault (`🍪` right on Top Bar & Card):** Inject `c_user`, `xs`, `datr`, `sb`, `fr`, Netscape cookies, or JSON arrays directly into Gecko, auto-extract UID & display name, and pull live cookies after manual login.
- **Working Video / Photo / Reel Upload:** Full `GeckoSession.PromptDelegate.onFilePrompt` with Android document picker + multi-file upload support.
- **Pure Facebook Royal Blue & Melted Belgian Chocolate UI:** 8 clean themes, 4 crisp bundled fonts, zero clipped buttons, calm customizable Edge Glow (0% CPU), and zero Threads/IG/Pinterest menu clutter.
- **Custom Scripts & Bookmarklets Vault:** Add, edit, delete, auto-run on page load, or run manually in 1 tap.
- **Via-Grade Browser Tools (`⚙️`):** Zero-cookie-loss Mobile ↔ Desktop mode, Night Mode, Find in Page, Element Ad-Hider, Copy-Unlock, Translate, JS Console, View Source, Data-Saver No-Image mode, Ad/Tracker Blocker, Zoom, Screen Dimmer, Fullscreen, Auto-Refresh, Custom UA, FB Human Automator, and Reels MP4 Grabber.
- **Compact APK (~95–125 MB):** Enabled `useLegacyPackaging = true` to compress native libraries.
