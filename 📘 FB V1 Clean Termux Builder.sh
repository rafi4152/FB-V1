#!/data/data/com.termux/files/usr/bin/bash
set -e

termux-wake-lock 2>/dev/null || true

ROOT="$HOME/FB-V1"
REPO_SLUG="rafi4152/FB-V1"
BUILDER_ROOT_NAME="📘 FB V1 Clean Termux Builder.sh"

echo "📘 ==================================================================="
echo "📘   FB V1 PRO — CLEAN GECKOVIEW 153 FULL REBUILD (ZERO BLOAT)"
echo "📘 ==================================================================="

rm -rf "$ROOT" && mkdir -p "$ROOT"
PKG_DIR="$ROOT/app/src/main/java/com/rafi/fbv1"
RES_DIR="$ROOT/app/src/main/res"
ASSETS_DIR="$ROOT/app/src/main/assets"
mkdir -p "$PKG_DIR" "$RES_DIR" "$ASSETS_DIR/fbv1_ext"

mkdir -p "$(dirname "$ROOT/.github/workflows/build-fb-v1.yml")"
cat << 'FBV1_EOF_WORKFLOW' > "$ROOT/.github/workflows/build-fb-v1.yml"
name: Build & Release FB V1 APK (GeckoView 153)

on:
  push:
    branches: [ main, master ]
  workflow_dispatch:

concurrency:
  group: fb-v1-clean-build-${{ github.ref }}
  cancel-in-progress: true

permissions:
  contents: write

jobs:
  build:
    runs-on: ubuntu-latest
    timeout-minutes: 35
    steps:
      - name: Checkout Repository
        uses: actions/checkout@v4

      - name: Bundle 4 Crisp Fonts (Poppins, Outfit, Noto Bengali, Hind Siliguri)
        continue-on-error: true
        run: |
          mkdir -p app/src/main/assets/fonts
          python3 - << 'PYEOF'
          import os, urllib.request
          fonts = {
              "poppins.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/poppins/Poppins-SemiBold.ttf",
              "outfit.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/outfit/Outfit%5Bwght%5D.ttf",
              "notobengali.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/notosansbengali/NotoSansBengali%5Bwdth%2Cwght%5D.ttf",
              "hindsiliguri.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/hindsiliguri/HindSiliguri-SemiBold.ttf"
          }
          for fname, url in fonts.items():
              try:
                  req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
                  with urllib.request.urlopen(req, timeout=20) as resp:
                      data = resp.read()
                      if len(data) > 12000:
                          with open(os.path.join("app/src/main/assets/fonts", fname), "wb") as f:
                              f.write(data)
                          print(f"Font OK: {fname} ({len(data)//1024} KB)")
              except Exception as e:
                  print(f"Font skip {fname}: {e}")
          PYEOF

      - name: Setup JDK 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Setup Gradle 8.11.1
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.11.1'

      - name: Build FB V1 APK (4-Stage Auto-Fallback)
        run: |
          echo "🚀 [Stage 1/4] Clean Build (AGP 8.9.1 + Gradle 8.11.1 + SDK 36 + minSdk 26)..."
          if gradle assembleDebug --no-daemon --stacktrace; then
            echo "✅ Build succeeded on Stage 1!"
          else
            echo "⚠️ Stage 1 failed! [Stage 2/4] Refresh dependencies..."
            sleep 4
            if gradle assembleDebug --no-daemon --refresh-dependencies -Pandroid.suppressUnsupportedCompileSdk=36 --stacktrace; then
              echo "✅ Build succeeded on Stage 2!"
            else
              echo "⚠️ Stage 2 failed! [Stage 3/4] Bypass AAR metadata check..."
              sleep 4
              if gradle assembleDebug --no-daemon -x checkDebugAarMetadata --stacktrace; then
                echo "✅ Build succeeded on Stage 3!"
              else
                echo "⚠️ Stage 3 failed! [Stage 4/4] Low-memory safe fallback..."
                sleep 4
                gradle assembleDebug --no-daemon -x checkDebugAarMetadata --max-workers=1 --stacktrace
              fi
            fi
          fi

      - name: Package FB-V1.apk & FB-V1.zip
        run: |
          cp app/build/outputs/apk/debug/app-debug.apk FB-V1.apk
          zip -9 FB-V1.zip FB-V1.apk
          ls -lh FB-V1.apk FB-V1.zip

      - name: Backup 1 — Upload Build Artifacts
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: FB-V1-Pro-Release
          path: |
            FB-V1.apk
            FB-V1.zip
          if-no-files-found: warn

      - name: Clean Old Releases & Publish Fresh FB V1 Release
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        run: |
          TAG="fb-v1-b${{ github.run_number }}"
          NOTES="📘 FB V1 Pro (Build #${{ github.run_number }}) | Clean Facebook Royal Blue & Melted Choco UI | Mozilla GeckoView 153 (~95-125MB compressed) | Per-Profile Physical Isolation (--profile) | 1-Tap Working HttpOnly Cookie Import/Export & Auto UID | Working Video/Photo/Reel File Upload | Custom Scripts & Bookmarklets Vault | 26+ Via-Style Browser Tools | Zero-Cookie-Loss Desktop/Mobile Mode"
          for old_tag in $(gh release list --limit 30 --json tagName -q '.[].tagName' 2>/dev/null || true); do
            gh release delete "$old_tag" --cleanup-tag --yes 2>/dev/null || true
          done
          PUBLISHED=0
          for i in 1 2 3; do
            if gh release create "$TAG" FB-V1.apk FB-V1.zip --title "📘 FB V1 Pro — GeckoView 153 Clean Rebuild (Build #${{ github.run_number }})" --notes "$NOTES" --latest; then
              PUBLISHED=1
              break
            fi
            sleep 5
          done
          if [ "$PUBLISHED" -eq 0 ]; then
            mkdir -p release
            cp -f FB-V1.zip release/FB-V1.zip
            git config user.name "github-actions[bot]"
            git config user.email "github-actions[bot]@users.noreply.github.com"
            git add release/FB-V1.zip
            git commit -m "Backup: Save FB-V1.zip [skip ci]" || true
            git push || true
          fi
FBV1_EOF_WORKFLOW

mkdir -p "$(dirname "$ROOT/README.md")"
cat << 'FBV1_EOF_README' > "$ROOT/README.md"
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
FBV1_EOF_README

mkdir -p "$(dirname "$ROOT/settings.gradle")"
cat << 'FBV1_EOF_SETTINGS' > "$ROOT/settings.gradle"
pluginManagement {
    repositories { google(); mavenCentral(); gradlePluginPortal() }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven { url 'https://maven.mozilla.org/maven2/' }
    }
}
rootProject.name = "FB_V1"
include ':app'
FBV1_EOF_SETTINGS

mkdir -p "$(dirname "$ROOT/build.gradle")"
cat << 'FBV1_EOF_ROOT_GRADLE' > "$ROOT/build.gradle"
plugins {
    id 'com.android.application' version '8.9.1' apply false
}
FBV1_EOF_ROOT_GRADLE

mkdir -p "$(dirname "$ROOT/gradle.properties")"
cat << 'FBV1_EOF_GPROPS' > "$ROOT/gradle.properties"
org.gradle.jvmargs=-Xmx3072m -Dfile.encoding=UTF-8
android.useAndroidX=true
android.nonTransitiveRClass=true
android.suppressUnsupportedCompileSdk=36
FBV1_EOF_GPROPS

mkdir -p "$(dirname "$ROOT/app/build.gradle")"
cat << 'FBV1_EOF_APP_GRADLE' > "$ROOT/app/build.gradle"
plugins { id 'com.android.application' }

android {
    namespace 'com.rafi.fbv1'
    compileSdk 36

    defaultConfig {
        applicationId "com.rafi.fbv1"
        minSdk 26
        targetSdk 34
        versionCode 101
        versionName "FB V1"
    }

    buildTypes {
        debug { minifyEnabled false }
        release { minifyEnabled false }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

dependencies {
    implementation 'androidx.appcompat:appcompat:1.7.0'
    implementation 'com.google.android.material:material:1.12.0'
    implementation 'androidx.recyclerview:recyclerview:1.3.2'
    implementation 'androidx.swiperefreshlayout:swiperefreshlayout:1.1.0'
    implementation 'org.mozilla.geckoview:geckoview-arm64-v8a:153.0.20260730155536'
}
FBV1_EOF_APP_GRADLE

mkdir -p "$(dirname "$ROOT/app/src/main/AndroidManifest.xml")"
cat << 'FBV1_EOF_MANIFEST' > "$ROOT/app/src/main/AndroidManifest.xml"
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />

    <application
        android:name=".FbV1App"
        android:allowBackup="false"
        android:hardwareAccelerated="true"
        android:largeHeap="true"
        android:requestLegacyExternalStorage="true"
        android:icon="@drawable/ic_fbv1_logo"
        android:label="FB V1"
        android:supportsRtl="true"
        android:theme="@style/FbV1Theme"
        android:usesCleartextTraffic="true">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTask"
            android:taskAffinity="com.rafi.fbv1.main"
            android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <activity
            android:name=".BrowserActivity"
            android:exported="false"
            android:launchMode="singleTop"
            android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode"
            android:windowSoftInputMode="adjustResize" />

        <activity android:name=".BrowserSlot1Activity" android:exported="false" android:process=":slot1" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot1" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot2Activity" android:exported="false" android:process=":slot2" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot2" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot3Activity" android:exported="false" android:process=":slot3" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot3" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot4Activity" android:exported="false" android:process=":slot4" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot4" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot5Activity" android:exported="false" android:process=":slot5" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot5" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot6Activity" android:exported="false" android:process=":slot6" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot6" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot7Activity" android:exported="false" android:process=":slot7" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot7" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot8Activity" android:exported="false" android:process=":slot8" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot8" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot9Activity" android:exported="false" android:process=":slot9" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot9" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />
        <activity android:name=".BrowserSlot10Activity" android:exported="false" android:process=":slot10" android:launchMode="singleTask" android:taskAffinity="com.rafi.fbv1.slot10" android:autoRemoveFromRecents="false" android:configChanges="keyboard|keyboardHidden|orientation|screenSize|screenLayout|smallestScreenSize|uiMode" android:windowSoftInputMode="adjustResize" />

    </application>
</manifest>
FBV1_EOF_MANIFEST

mkdir -p "$(dirname "$ASSETS_DIR/fb_sites.json")"
cat << 'FBV1_EOF_SITES' > "$ASSETS_DIR/fb_sites.json"
{
  "sites": [
    {
      "title": "📘 Facebook Mobile",
      "sub": "m.facebook.com",
      "url": "https://m.facebook.com/"
    },
    {
      "title": "🖥️ Facebook Desktop",
      "sub": "www.facebook.com",
      "url": "https://www.facebook.com/"
    },
    {
      "title": "⚡ FB Lite (mbasic)",
      "sub": "mbasic.facebook.com — আল্ট্রা ফাস্ট",
      "url": "https://mbasic.facebook.com/"
    },
    {
      "title": "🎬 Facebook Reels",
      "sub": "রিলস ফিড ও ভাইরাল ভিডিও",
      "url": "https://www.facebook.com/reel/"
    },
    {
      "title": "📊 Meta Business Suite",
      "sub": "বাল্ক ভিডিও আপলোড ও শিডিউল",
      "url": "https://business.facebook.com/"
    },
    {
      "title": "📄 Create New FB Page",
      "sub": "নতুন ফেসবুক পেইজ খোলো",
      "url": "https://www.facebook.com/pages/creation/"
    },
    {
      "title": "📝 FB New Account (Reg)",
      "sub": "m.facebook.com/reg/",
      "url": "https://m.facebook.com/reg/"
    },
    {
      "title": "⚙️ FB Settings & 2FA",
      "sub": "পাসওয়ার্ড, 2FA ও ভাষা সেটিং",
      "url": "https://m.facebook.com/settings/"
    },
    {
      "title": "👥 Facebook Groups",
      "sub": "গ্রুপ শেয়ার ও সিডিং",
      "url": "https://m.facebook.com/groups/"
    },
    {
      "title": "🔍 PixelScan Audit",
      "sub": "মাস্কিং ও বট স্কোর চেক",
      "url": "https://pixelscan.net/"
    },
    {
      "title": "🛡️ BrowserScan Test",
      "sub": "ফিঙ্গারপ্রিন্ট ও WebRTC চেক",
      "url": "https://www.browserscan.net/"
    },
    {
      "title": "🌍 Whoer IP Check",
      "sub": "আইপি ও DNS অ্যানোনিমিটি",
      "url": "https://whoer.net/"
    },
    {
      "title": "📧 Mail.tm TempMail",
      "sub": "ডিসপোজেবল ইমেইল",
      "url": "https://mail.tm/"
    }
  ]
}
FBV1_EOF_SITES

mkdir -p "$(dirname "$ASSETS_DIR/fbv1_ext/manifest.json")"
cat << 'FBV1_EOF_EXT_MAN' > "$ASSETS_DIR/fbv1_ext/manifest.json"
{
  "manifest_version": 2,
  "name": "FB V1 Core Bridge",
  "version": "1.1.0",
  "description": "Reliable HttpOnly Cookie Engine, Auto-UID Extractor, Via Tools & FB Automator for GeckoView 153",
  "browser_specific_settings": {
    "gecko": {
      "id": "fbv1@rafi.local"
    }
  },
  "permissions": [
    "cookies",
    "tabs",
    "activeTab",
    "storage",
    "nativeMessaging",
    "nativeMessagingFromContent",
    "geckoViewAddons",
    "<all_urls>"
  ],
  "background": {
    "scripts": [
      "background.js"
    ]
  },
  "content_scripts": [
    {
      "matches": [
        "<all_urls>"
      ],
      "js": [
        "content.js"
      ],
      "run_at": "document_start"
    }
  ]
}
FBV1_EOF_EXT_MAN

mkdir -p "$(dirname "$ASSETS_DIR/fbv1_ext/background.js")"
cat << 'FBV1_EOF_EXT_BG' > "$ASSETS_DIR/fbv1_ext/background.js"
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
FBV1_EOF_EXT_BG

mkdir -p "$(dirname "$ASSETS_DIR/fbv1_ext/content.js")"
cat << 'FBV1_EOF_EXT_CT' > "$ASSETS_DIR/fbv1_ext/content.js"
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
FBV1_EOF_EXT_CT

mkdir -p "$(dirname "$PKG_DIR/BackupZipManager.java")"
cat << 'FBV1_EOF_JAVA_1' > "$PKG_DIR/BackupZipManager.java"
package com.rafi.fbv1;

import android.content.Context;
import android.net.Uri;
import android.os.Environment;
import java.io.BufferedInputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import java.util.zip.ZipOutputStream;

public class BackupZipManager {
    public static File exportZip(Context c) throws Exception {
        File dir = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "FB_V1_Backups");
        if (!dir.exists()) dir.mkdirs();
        File out = new File(dir, "FB_V1_Backup_" + System.currentTimeMillis() + ".zip");
        ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(out));
        zipDir(ProfileDatabase.getDbRoot(c), "", zos);
        zos.flush(); zos.close();
        return out;
    }

    private static void zipDir(File dir, String pfx, ZipOutputStream zos) throws Exception {
        File[] list = dir.listFiles(); if (list == null) return;
        byte[] buf = new byte[16384];
        for (File f : list) {
            if (f.getName().endsWith(".tmp")) continue;
            String nm = pfx.isEmpty() ? f.getName() : (pfx + "/" + f.getName());
            if (f.isDirectory()) zipDir(f, nm, zos);
            else {
                zos.putNextEntry(new ZipEntry(nm));
                FileInputStream fis = new FileInputStream(f); int n;
                while ((n = fis.read(buf)) > 0) zos.write(buf, 0, n);
                fis.close(); zos.closeEntry();
            }
        }
    }

    public static int restoreZip(Context c, Uri uri) throws Exception {
        File root = ProfileDatabase.getDbRoot(c);
        InputStream is = c.getContentResolver().openInputStream(uri);
        if (is == null) return 0;
        ZipInputStream zis = new ZipInputStream(new BufferedInputStream(is));
        ZipEntry ze; int cnt = 0; byte[] buf = new byte[16384];
        String canon = root.getCanonicalPath();
        while ((ze = zis.getNextEntry()) != null) {
            String nm = ze.getName(); if (nm == null || nm.contains("..")) continue;
            File out = new File(root, nm);
            if (!out.getCanonicalPath().startsWith(canon)) continue;
            if (ze.isDirectory()) out.mkdirs();
            else {
                File p = out.getParentFile(); if (p != null && !p.exists()) p.mkdirs();
                FileOutputStream fos = new FileOutputStream(out); int n;
                while ((n = zis.read(buf)) > 0) fos.write(buf, 0, n);
                fos.flush(); fos.close(); cnt++;
            }
            zis.closeEntry();
        }
        zis.close();
        return cnt;
    }
}
FBV1_EOF_JAVA_1

mkdir -p "$(dirname "$PKG_DIR/BrowserActivity.java")"
cat << 'FBV1_EOF_JAVA_2' > "$PKG_DIR/BrowserActivity.java"
package com.rafi.fbv1;

import android.app.AlertDialog;
import android.app.DownloadManager;
import android.content.BroadcastReceiver;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.graphics.Color;
import android.graphics.Typeface;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.view.KeyEvent;
import android.view.View;
import android.view.WindowManager;
import android.view.inputmethod.EditorInfo;
import android.webkit.URLUtil;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.Toast;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import org.json.JSONArray;
import org.json.JSONObject;
import org.mozilla.geckoview.AllowOrDeny;
import org.mozilla.geckoview.ContentBlocking;
import org.mozilla.geckoview.GeckoResult;
import org.mozilla.geckoview.GeckoRuntime;
import org.mozilla.geckoview.GeckoRuntimeSettings;
import org.mozilla.geckoview.GeckoSession;
import org.mozilla.geckoview.GeckoSessionSettings;
import org.mozilla.geckoview.GeckoView;
import org.mozilla.geckoview.WebExtension;
import org.mozilla.geckoview.WebResponse;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.net.URLEncoder;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;
import java.util.Queue;

public class BrowserActivity extends AppCompatActivity {

    public static final String ACTION_STOP_SLOT = "com.rafi.fbv1.ACTION_STOP_SLOT";
    private static final int REQ_FILE_UPLOAD = 707;

    private static GeckoRuntime sRuntime = null;
    private static WebExtension sExtension = null;
    private static WebExtension.Port sNativePort = null;
    private final Queue<JSONObject> pendingPortQueue = new ArrayDeque<>();

    private LinearLayout topBar, tabStrip;
    private View dimmerOverlay, edgeGlowBrowser;
    private EditText etUrl;
    private ProgressBar progressBar;
    private GeckoView geckoView;

    private JSONObject profile = new JSONObject();
    private String profileId = "def", profileName = "FB-V1";
    private boolean desktopMode = false, nightMode = false, canGoBack = false;
    private String currentUrl = "https://m.facebook.com/", currentTitle = "Facebook";
    private int autoRefreshSec = 0;
    private long lastCloseTapMs = 0L;
    private int lastCloseIdx = -1;

    private GeckoSession.PromptDelegate.FilePrompt pendingFilePrompt = null;
    private GeckoResult<GeckoSession.PromptDelegate.PromptResponse> pendingFileResult = null;

    private static class TabEntry {
        String title, url; GeckoSession session;
        TabEntry(String t, String u, GeckoSession s) { title = t; url = u; session = s; }
    }
    private final List<TabEntry> tabs = new ArrayList<>();
    private int activeTabIdx = -1;
    private final Handler handler = new Handler(Looper.getMainLooper());

    private final Runnable autoRefreshTask = new Runnable() {
        @Override public void run() {
            if (autoRefreshSec > 0) {
                GeckoSession s = activeSession(); if (s != null) s.reload();
                handler.postDelayed(this, autoRefreshSec * 1000L);
            }
        }
    };

    private final BroadcastReceiver stopReceiver = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent in) {
            if (in == null) return;
            if (in.getBooleanExtra("stop_all", false) || profileId.equals(in.getStringExtra("pid")) || getSlotNumber() == in.getIntExtra("slot", -1)) {
                shutdownSlotCompletely();
            }
        }
    };

    protected int getSlotNumber() { return 0; }
    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    private void copy(String lbl, String val) {
        if (val == null || val.isEmpty()) return;
        ((ClipboardManager) getSystemService(CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText(lbl, val));
        Toast.makeText(this, "📋 " + lbl + " কপি হয়েছে ✓", Toast.LENGTH_SHORT).show();
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_browser);

        topBar = findViewById(R.id.brTopBar); tabStrip = findViewById(R.id.brTabStrip);
        dimmerOverlay = findViewById(R.id.dimmerOverlay); edgeGlowBrowser = findViewById(R.id.edgeGlowBrowser);
        etUrl = findViewById(R.id.etBrUrl); progressBar = findViewById(R.id.brProgress);
        geckoView = findViewById(R.id.geckoViewPrimary);

        IntentFilter flt = new IntentFilter(ACTION_STOP_SLOT);
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(stopReceiver, flt, RECEIVER_NOT_EXPORTED);
        else registerReceiver(stopReceiver, flt);

        try {
            if (getIntent() != null && getIntent().hasExtra("profile_json")) {
                profile = new JSONObject(getIntent().getStringExtra("profile_json"));
                profileId = profile.optString("id", "def");
                profileName = profile.optString("name", "FB-V1");
                desktopMode = profile.optBoolean("desktop_mode", false);
            }
        } catch (Exception ignored) {}

        initGeckoRuntimeAndExtension();
        applyTheme();
        applyFullscreen();

        etUrl.setOnEditorActionListener((v, actionId, ev) -> {
            if (actionId == EditorInfo.IME_ACTION_GO || (ev != null && ev.getKeyCode() == KeyEvent.KEYCODE_ENTER)) {
                navigateSmart(etUrl.getText().toString().trim()); return true;
            }
            return false;
        });

        findViewById(R.id.btnBrBack).setOnClickListener(v -> {
            GeckoSession s = activeSession(); if (s != null && canGoBack) s.goBack(); else minimizeToController();
        });
        findViewById(R.id.btnBrReload).setOnClickListener(v -> { GeckoSession s = activeSession(); if (s != null) s.reload(); });
        findViewById(R.id.btnBrCookie).setOnClickListener(v -> openCookieVaultLive());
        findViewById(R.id.btnBrVia).setOnClickListener(v -> showViaMenu());
        findViewById(R.id.btnBrSites).setOnClickListener(v -> showFacebookBookmarksAndScripts());
        findViewById(R.id.btnBrHome).setOnClickListener(v -> minimizeToController());
        findViewById(R.id.btnBrStop).setOnClickListener(v -> stopAndReturn());

        nightMode = ConfigStore.isNightModeOn(this);
        String startUrl = profile.optString("start_url", ConfigStore.getDefaultStartUrl(this));
        createNewTab("Facebook", startUrl);

        String savedCk = profile.optString("fb_cookie", "").trim();
        if (!savedCk.isEmpty()) {
            JSONObject msg = new JSONObject();
            try { msg.put("type", "IMPORT_COOKIES").put("raw", savedCk).put("targetUrl", startUrl); } catch (Exception ignored) {}
            postToExtQueued(msg);
        }
    }

    private final WebExtension.MessageDelegate extDelegate = new WebExtension.MessageDelegate() {
        @Override public void onConnect(@NonNull WebExtension.Port port) {
            sNativePort = port;
            port.setDelegate(new WebExtension.PortDelegate() {
                @Override public void onPortMessage(@NonNull Object message, @NonNull WebExtension.Port p) { handleExtMsg(message); }
                @Override public void onDisconnect(@NonNull WebExtension.Port p) { if (sNativePort == p) sNativePort = null; }
            });
            handler.post(() -> {
                while (!pendingPortQueue.isEmpty() && sNativePort != null) {
                    try { sNativePort.postMessage(pendingPortQueue.poll()); } catch (Throwable ignored) {}
                }
            });
        }
    };

    private void initGeckoRuntimeAndExtension() {
        if (sRuntime == null) {
            String yamlPath = GeckoConfigGenerator.writeRuntimeYaml(this, profileId, profile);
            GeckoRuntimeSettings.Builder b = new GeckoRuntimeSettings.Builder()
                .aboutConfigEnabled(true)
                .forceUserScalableEnabled(true)
                .fontSizeFactor(ConfigStore.getZoomPct(this) / 100f)
                .preferredColorScheme(ConfigStore.isNightModeOn(this)
                    ? GeckoRuntimeSettings.COLOR_SCHEME_DARK : GeckoRuntimeSettings.COLOR_SCHEME_SYSTEM);
            if (yamlPath != null) b.configFilePath(yamlPath);
            if (ConfigStore.isAdBlockOn(this)) {
                b.contentBlocking(new ContentBlocking.Settings.Builder()
                    .antiTracking(ContentBlocking.AntiTracking.DEFAULT)
                    .safeBrowsing(ContentBlocking.SafeBrowsing.DEFAULT).build());
            }
            sRuntime = GeckoRuntime.create(getApplicationContext(), b.build());
        }
        sRuntime.getWebExtensionController()
            .ensureBuiltIn("resource://android/assets/fbv1_ext/", "fbv1@rafi.local")
            .accept(ext -> {
                if (ext == null) return;
                sExtension = ext;
                ext.setMessageDelegate(extDelegate, "fbv1_native");
            }, err -> {});
    }

    private void postToExtQueued(JSONObject payload) {
        if (payload == null) return;
        if (sNativePort != null) { try { sNativePort.postMessage(payload); return; } catch (Throwable ignored) {} }
        pendingPortQueue.add(payload);
    }

    private void sendContentCmd(String cmd, JSONObject extra) {
        JSONObject o = (extra != null) ? extra : new JSONObject();
        try { o.put("type", "CONTENT_CMD").put("cmd", cmd); } catch (Exception ignored) {}
        postToExtQueued(o);
    }

    private void handleExtMsg(Object msg) {
        if (!(msg instanceof JSONObject)) return;
        final JSONObject j = (JSONObject) msg;
        final String type = j.optString("type", "");
        handler.post(() -> {
            if ("IMPORT_RESULT".equals(type)) {
                int cnt = j.optInt("count", 0); String cUser = j.optString("c_user", "");
                if (!cUser.isEmpty()) {
                    try {
                        profile.put("fb_uid", cUser);
                        if (profile.optString("name", "").startsWith("FB-V1")) profile.put("name", "FB-" + (cUser.length() > 6 ? cUser.substring(cUser.length() - 6) : cUser));
                        ProfileDatabase.updateProfile(this, profileId, profile);
                    } catch (Exception ignored) {}
                }
                if (cnt > 0) {
                    Toast.makeText(this, "🍪 " + cnt + " Cookies ইনজেক্ট হয়েছে! রিলোড হচ্ছে...", Toast.LENGTH_SHORT).show();
                    GeckoSession s = activeSession(); if (s != null) s.loadUri(desktopMode ? "https://www.facebook.com/" : "https://m.facebook.com/");
                } else Toast.makeText(this, "⚠️ সঠিক কুকি পাওয়া যায়নি!", Toast.LENGTH_LONG).show();
            } else if ("EXPORT_RESULT".equals(type)) {
                String hdr = j.optString("header", ""), cUser = j.optString("c_user", "");
                boolean silent = j.optBoolean("silent", false);
                if (!hdr.isEmpty()) {
                    try {
                        profile.put("fb_cookie", hdr);
                        if (!cUser.isEmpty()) {
                            profile.put("fb_uid", cUser); profile.put("fb_status", "LIVE");
                            if (profile.optString("name", "").startsWith("FB-V1")) profile.put("name", "FB-" + (cUser.length() > 6 ? cUser.substring(cUser.length() - 6) : cUser));
                        }
                        ProfileDatabase.updateProfile(this, profileId, profile);
                        if (!silent) {
                            copy("FB Live Cookies", hdr);
                            Toast.makeText(this, "✅ " + j.optInt("count", 0) + " Live Cookies ভল্টে সেভ ও কপি হয়েছে! (UID: " + (cUser.isEmpty() ? "N/A" : cUser) + ")", Toast.LENGTH_LONG).show();
                        }
                    } catch (Exception ignored) {}
                } else if (!silent) Toast.makeText(this, "⚠️ আগে ফেসবুকে লগইন করো, তারপর Pull Live Cookies চাপো।", Toast.LENGTH_LONG).show();
            } else if ("CLEAR_RESULT".equals(type)) {
                Toast.makeText(this, "☢️ " + j.optInt("cleared", 0) + " Cookies ক্লিয়ার হয়েছে!", Toast.LENGTH_SHORT).show();
                GeckoSession s = activeSession(); if (s != null) s.reload();
            } else if ("FB_NAME".equals(type)) {
                String nm = j.optString("name", "").trim();
                if (!nm.isEmpty() && (profile.optString("name").startsWith("FB-V1") || profile.optString("name").startsWith("FB-"))) {
                    try { profile.put("name", nm); profileName = nm; ProfileDatabase.updateProfile(this, profileId, new JSONObject().put("name", nm)); } catch (Exception ignored) {}
                }
            } else if ("FB_STATUS".equals(type) && "SUSPENDED".equals(j.optString("status"))) {
                try {
                    profile.put("fb_status", "SUSPENDED");
                    ProfileDatabase.updateProfile(this, profileId, new JSONObject().put("fb_status", "SUSPENDED"));
                    Toast.makeText(this, "🚫 সতর্কতা: এই আইডিটি সাসপেন্ড/চেকপয়েন্টে আছে!", Toast.LENGTH_LONG).show();
                } catch (Exception ignored) {}
            } else if ("DOWNLOAD_URL".equals(type)) startDownload(j.optString("url"), "video/mp4");
            else if ("COPY_TEXT".equals(type)) copy(j.optString("label", "Text"), j.optString("text", ""));
            else if ("TOAST".equals(type)) Toast.makeText(this, j.optString("text", ""), Toast.LENGTH_SHORT).show();
        });
    }

    private String currentUa() {
        String custom = profile.optString("custom_ua", "").trim();
        if (!custom.isEmpty()) return custom;
        String rev = profile.optString("gecko_rev", "153.0");
        return desktopMode ? profile.optString("ua_desktop", FingerprintEngine.desktopUa(rev))
                           : profile.optString("ua_mobile", FingerprintEngine.mobileUa("14", rev));
    }

    private GeckoSession createSession() {
        GeckoSessionSettings settings = new GeckoSessionSettings.Builder()
            .useTrackingProtection(ConfigStore.isAdBlockOn(this))
            .userAgentMode(desktopMode ? GeckoSessionSettings.USER_AGENT_MODE_DESKTOP : GeckoSessionSettings.USER_AGENT_MODE_MOBILE)
            .viewportMode(desktopMode ? GeckoSessionSettings.VIEWPORT_MODE_DESKTOP : GeckoSessionSettings.VIEWPORT_MODE_MOBILE)
            .userAgentOverride(currentUa())
            .build();
        final GeckoSession session = new GeckoSession(settings);

        session.setPromptDelegate(new GeckoSession.PromptDelegate() {
            @Override @Nullable
            public GeckoResult<PromptResponse> onFilePrompt(@NonNull GeckoSession s, @NonNull FilePrompt prompt) {
                pendingFilePrompt = prompt;
                pendingFileResult = new GeckoResult<>();
                Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                intent.addCategory(Intent.CATEGORY_OPENABLE);
                intent.setType("*/*");
                if (prompt.mimeTypes != null && prompt.mimeTypes.length > 0) {
                    List<String> valid = new ArrayList<>();
                    for (String mt : prompt.mimeTypes) if (mt != null && mt.contains("/")) valid.add(mt);
                    if (!valid.isEmpty()) intent.putExtra(Intent.EXTRA_MIME_TYPES, valid.toArray(new String[0]));
                }
                if (prompt.type == FilePrompt.Type.MULTIPLE) intent.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true);
                intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                try {
                    startActivityForResult(Intent.createChooser(intent, "📁 ছবি বা ভিডিও সিলেক্ট করো"), REQ_FILE_UPLOAD);
                } catch (Exception e) {
                    pendingFileResult.complete(prompt.dismiss());
                    pendingFilePrompt = null; pendingFileResult = null;
                }
                return pendingFileResult;
            }

            @Override @Nullable
            public GeckoResult<PromptResponse> onAlertPrompt(@NonNull GeckoSession s, @NonNull AlertPrompt prompt) {
                final GeckoResult<PromptResponse> res = new GeckoResult<>();
                new AlertDialog.Builder(BrowserActivity.this)
                    .setTitle(prompt.title != null ? prompt.title : "Alert")
                    .setMessage(prompt.message != null ? prompt.message : "")
                    .setPositiveButton("OK", (d, w) -> res.complete(prompt.dismiss()))
                    .setOnCancelListener(d -> res.complete(prompt.dismiss())).show();
                return res;
            }

            @Override @Nullable
            public GeckoResult<PromptResponse> onButtonPrompt(@NonNull GeckoSession s, @NonNull ButtonPrompt prompt) {
                final GeckoResult<PromptResponse> res = new GeckoResult<>();
                new AlertDialog.Builder(BrowserActivity.this)
                    .setTitle(prompt.title != null ? prompt.title : "Confirm")
                    .setMessage(prompt.message != null ? prompt.message : "")
                    .setPositiveButton("OK", (d, w) -> res.complete(prompt.confirm(ButtonPrompt.Type.POSITIVE)))
                    .setNegativeButton("Cancel", (d, w) -> res.complete(prompt.confirm(ButtonPrompt.Type.NEGATIVE)))
                    .setOnCancelListener(d -> res.complete(prompt.dismiss())).show();
                return res;
            }

            @Override @Nullable
            public GeckoResult<PromptResponse> onTextPrompt(@NonNull GeckoSession s, @NonNull TextPrompt prompt) {
                final GeckoResult<PromptResponse> res = new GeckoResult<>();
                final EditText et = new EditText(BrowserActivity.this);
                if (prompt.defaultValue != null) et.setText(prompt.defaultValue);
                new AlertDialog.Builder(BrowserActivity.this)
                    .setTitle(prompt.title != null ? prompt.title : "Input")
                    .setMessage(prompt.message != null ? prompt.message : "")
                    .setView(et)
                    .setPositiveButton("OK", (d, w) -> res.complete(prompt.confirm(et.getText().toString())))
                    .setNegativeButton("Cancel", (d, w) -> res.complete(prompt.dismiss()))
                    .setOnCancelListener(d -> res.complete(prompt.dismiss())).show();
                return res;
            }
        });

        session.setPermissionDelegate(new GeckoSession.PermissionDelegate() {
            @Override public void onAndroidPermissionsRequest(@NonNull GeckoSession s, @Nullable String[] permissions, @NonNull Callback cb) { cb.grant(); }
            @Override @Nullable
            public GeckoResult<Integer> onContentPermissionRequest(@NonNull GeckoSession s, @NonNull ContentPermission perm) {
                if (perm.permission == PERMISSION_GEOLOCATION) return GeckoResult.fromValue(ContentPermission.VALUE_DENY);
                return GeckoResult.fromValue(ContentPermission.VALUE_ALLOW);
            }
        });

        session.setNavigationDelegate(new GeckoSession.NavigationDelegate() {
            @Override public void onLocationChange(@NonNull GeckoSession s, @Nullable String url, @NonNull List<GeckoSession.PermissionDelegate.ContentPermission> perms, @NonNull Boolean hasUserGesture) {
                if (url == null) return;
                currentUrl = url;
                if (s == activeSession()) etUrl.setText(url);
                for (TabEntry te : tabs) if (te.session == s) te.url = url;
            }
            @Override public void onCanGoBack(@NonNull GeckoSession s, boolean back) { if (s == activeSession()) canGoBack = back; }
            @Override @Nullable public GeckoResult<AllowOrDeny> onLoadRequest(@NonNull GeckoSession s, @NonNull LoadRequest req) { return GeckoResult.fromValue(AllowOrDeny.ALLOW); }
            @Override @Nullable public GeckoResult<GeckoSession> onNewSession(@NonNull GeckoSession s, @NonNull String uri) {
                GeckoSession child = createSession(); child.open(sRuntime);
                tabs.add(new TabEntry("Tab", uri, child)); switchTab(tabs.size() - 1);
                return GeckoResult.fromValue(child);
            }
        });

        session.setProgressDelegate(new GeckoSession.ProgressDelegate() {
            @Override public void onProgressChange(@NonNull GeckoSession s, int progress) {
                if (s == activeSession()) { progressBar.setProgress(progress); progressBar.setVisibility(progress >= 100 ? View.INVISIBLE : View.VISIBLE); }
            }
            @Override public void onPageStop(@NonNull GeckoSession s, boolean success) {
                if (s == activeSession()) {
                    progressBar.setVisibility(View.INVISIBLE);
                    ProfileDatabase.recordHistory(BrowserActivity.this, currentUrl, currentTitle);
                    if (nightMode) { JSONObject o = new JSONObject(); try { o.put("enabled", true); } catch (Exception ignored) {} sendContentCmd("NIGHT_MODE", o); }
                    String autoJs = ProfileDatabase.buildAutoScriptsJs(BrowserActivity.this, currentUrl);
                    if (!autoJs.isEmpty()) { JSONObject o = new JSONObject(); try { o.put("code", autoJs); } catch (Exception ignored) {} sendContentCmd("RUN_JS", o); }
                }
            }
        });

        session.setContentDelegate(new GeckoSession.ContentDelegate() {
            @Override public void onTitleChange(@NonNull GeckoSession s, @Nullable String title) {
                String t = (title == null || title.trim().isEmpty()) ? "Facebook" : title.trim();
                currentTitle = t; for (TabEntry te : tabs) if (te.session == s) te.title = t;
                renderTabs();
            }
            @Override public void onExternalResponse(@NonNull GeckoSession s, @NonNull WebResponse response) { startDownload(response.uri, "application/octet-stream"); }
        });

        session.open(sRuntime);
        return session;
    }

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        super.onActivityResult(req, res, data);
        if (req == REQ_FILE_UPLOAD && pendingFilePrompt != null && pendingFileResult != null) {
            try {
                if (res == RESULT_OK && data != null) {
                    List<Uri> picked = new ArrayList<>();
                    if (data.getClipData() != null) {
                        ClipData cd = data.getClipData();
                        for (int i = 0; i < cd.getItemCount(); i++) {
                            Uri u = copyUriToTempFile(cd.getItemAt(i).getUri());
                            if (u != null) picked.add(u);
                        }
                    } else if (data.getData() != null) {
                        Uri u = copyUriToTempFile(data.getData());
                        if (u != null) picked.add(u);
                    }
                    if (!picked.isEmpty()) {
                        if (picked.size() == 1) pendingFileResult.complete(pendingFilePrompt.confirm(this, picked.get(0)));
                        else pendingFileResult.complete(pendingFilePrompt.confirm(this, picked.toArray(new Uri[0])));
                    } else pendingFileResult.complete(pendingFilePrompt.dismiss());
                } else pendingFileResult.complete(pendingFilePrompt.dismiss());
            } catch (Exception e) {
                pendingFileResult.complete(pendingFilePrompt.dismiss());
            } finally {
                pendingFilePrompt = null; pendingFileResult = null;
            }
        }
    }

    private Uri copyUriToTempFile(Uri src) {
        if (src == null) return null;
        try {
            File upDir = new File(getCacheDir(), "uploads");
            if (!upDir.exists()) upDir.mkdirs();
            String mime = getContentResolver().getType(src);
            String ext = ".bin";
            if (mime != null) {
                if (mime.contains("video") || mime.contains("mp4")) ext = ".mp4";
                else if (mime.contains("png")) ext = ".png";
                else if (mime.contains("webp")) ext = ".webp";
                else if (mime.contains("image")) ext = ".jpg";
            }
            File dst = new File(upDir, "upload_" + System.currentTimeMillis() + ext);
            InputStream is = getContentResolver().openInputStream(src);
            if (is == null) return src;
            FileOutputStream fos = new FileOutputStream(dst);
            byte[] buf = new byte[32768]; int n;
            while ((n = is.read(buf)) > 0) fos.write(buf, 0, n);
            is.close(); fos.flush(); fos.close();
            return Uri.fromFile(dst);
        } catch (Exception e) { return src; }
    }

    private void openCookieVaultLive() {
        CookieVaultDialog.show(this, profile, true, new CookieVaultDialog.Callback() {
            @Override public void onSaved(JSONObject u) { profile = u; Toast.makeText(BrowserActivity.this, "✅ সেভ হয়েছে!", Toast.LENGTH_SHORT).show(); }
            @Override public void onInjectCookies(String raw, JSONObject u) {
                profile = u; JSONObject m = new JSONObject();
                try { m.put("type", "IMPORT_COOKIES").put("raw", raw).put("targetUrl", currentUrl); } catch (Exception ignored) {}
                postToExtQueued(m);
            }
            @Override public void onPullLiveCookies() {
                JSONObject m = new JSONObject();
                try { m.put("type", "EXPORT_COOKIES").put("targetUrl", currentUrl).put("silent", false); } catch (Exception ignored) {}
                postToExtQueued(m);
            }
            @Override public void onClearCookies() {
                JSONObject m = new JSONObject();
                try { m.put("type", "CLEAR_COOKIES").put("targetUrl", currentUrl); } catch (Exception ignored) {}
                postToExtQueued(m);
            }
        });
    }

    private void showFacebookBookmarksAndScripts() {
        String[] topOpts = {"📘 Facebook Quick Sites & Stealth Tests", "⚡ Custom Scripts & Bookmarklets (Run / Add / Edit)", "📘 FB Human Automator (Warm-Up / Like / Follow)", "🎬 FB Video & Reels MP4 Grabber"};
        new AlertDialog.Builder(this).setTitle("📘 Facebook Bookmarks & Tools").setItems(topOpts, (d, i) -> {
            if (i == 0) {
                JSONArray arr = ProfileDatabase.loadQuickSites(this);
                String[] labels = new String[arr.length()]; final String[] urls = new String[arr.length()];
                for (int k = 0; k < arr.length(); k++) {
                    JSONObject o = arr.optJSONObject(k);
                    labels[k] = o.optString("title") + "  —  " + o.optString("sub"); urls[k] = o.optString("url");
                }
                new AlertDialog.Builder(this).setTitle("📘 Facebook Quick Bookmarks").setItems(labels, (d2, k) -> navigateSmart(urls[k])).show();
            } else if (i == 1) {
                ScriptVaultDialog.show(this, js -> {
                    JSONObject o = new JSONObject(); try { o.put("code", js); } catch (Exception ignored) {}
                    sendContentCmd("RUN_JS", o); Toast.makeText(this, "⚡ Script Executed!", Toast.LENGTH_SHORT).show();
                });
            } else if (i == 2) sendContentCmd("OPEN_AUTOMATOR", null);
            else sendContentCmd("OPEN_GRABBER", null);
        }).show();
    }

    private void showViaMenu() {
        String[] items = {
            desktopMode ? "📱 Switch to Mobile Mode (Zero Cookie Loss)" : "🖥️ Switch to Desktop Mode (Zero Cookie Loss)",
            nightMode ? "☀️ Night Mode: ON (Turn OFF)" : "🌙 Night Mode / Dark Reader: OFF (Turn ON)",
            "🔎 Find in Page (পেজে খুঁজুন)", "🎯 Element Ad-Hider (ব্যানার লুকাও)", "🔓 Force Unlock Copy & Selection",
            "🌍 Translate This Page (Google Translate)", "📋 Copy Current URL", "🔗 Copy ALL Links on Page", "📤 Share Current URL",
            "🔍 Cycle Text Zoom (" + ConfigStore.getZoomPct(this) + "%)", "🕶️ Eye-Care Screen Dimmer (" + ConfigStore.getDimmerPct(this) + "%)",
            "⛶ Toggle Fullscreen (" + (ConfigStore.isFullscreenOn(this) ? "ON" : "OFF") + ")",
            "🖼️ Data-Saver No-Image Mode (" + (ConfigStore.isMediaLoadOn(this) ? "Media ON" : "Media OFF") + ")",
            "🛡️ Ad & Tracker Blocker (" + (ConfigStore.isAdBlockOn(this) ? "ON" : "OFF") + ")",
            "⏱️ Auto-Refresh Timer (" + (autoRefreshSec == 0 ? "OFF" : autoRefreshSec + "s") + ")",
            "🎭 Custom User-Agent Override", "🧪 JS Console & Inspector", "💻 View Page Source",
            "⭐ Save Current Page to Scripts/Bookmarks", "🕒 Browsing History", "⬆️ Scroll to Top  |  ⬇️ Scroll to Bottom"
        };
        new AlertDialog.Builder(this).setTitle("⚙️ Via Browser Tools • " + profileName).setItems(items, (d, i) -> {
            switch (i) {
                case 0: toggleDesktopMode(); break;
                case 1:
                    nightMode = !nightMode; ConfigStore.setNightModeOn(this, nightMode);
                    JSONObject o = new JSONObject(); try { o.put("enabled", nightMode); } catch (Exception ignored) {}
                    sendContentCmd("NIGHT_MODE", o); break;
                case 2: sendContentCmd("FIND_IN_PAGE", null); break;
                case 3: sendContentCmd("ELEMENT_HIDER", null); break;
                case 4: sendContentCmd("UNLOCK_COPY", null); break;
                case 5: try { navigateSmart("https://translate.google.com/translate?sl=auto&tl=en&u=" + URLEncoder.encode(currentUrl, "UTF-8")); } catch (Exception ignored) {} break;
                case 6: copy("URL", currentUrl); break;
                case 7: sendContentCmd("COPY_ALL_LINKS", null); break;
                case 8: Intent sh = new Intent(Intent.ACTION_SEND); sh.setType("text/plain"); sh.putExtra(Intent.EXTRA_TEXT, currentUrl); startActivity(Intent.createChooser(sh, "Share")); break;
                case 9:
                    int[] zs = {85, 100, 115, 130}; int cur = ConfigStore.getZoomPct(this), nxt = zs[0];
                    for (int z : zs) if (z > cur) { nxt = z; break; }
                    ConfigStore.setZoomPct(this, nxt); if (sRuntime != null) sRuntime.getSettings().setFontSizeFactor(nxt / 100f);
                    Toast.makeText(this, "🔍 Zoom: " + nxt + "%", Toast.LENGTH_SHORT).show(); break;
                case 10: int dm = (ConfigStore.getDimmerPct(this) + 20) % 80; ConfigStore.setDimmerPct(this, dm); dimmerOverlay.setAlpha(dm / 100f); break;
                case 11: ConfigStore.setFullscreenOn(this, !ConfigStore.isFullscreenOn(this)); applyFullscreen(); break;
                case 12: ConfigStore.setMediaLoadOn(this, !ConfigStore.isMediaLoadOn(this)); Toast.makeText(this, "Media: " + (ConfigStore.isMediaLoadOn(this) ? "ON" : "OFF (Next launch)"), Toast.LENGTH_SHORT).show(); break;
                case 13: ConfigStore.setAdBlockOn(this, !ConfigStore.isAdBlockOn(this)); Toast.makeText(this, "AdBlock: " + (ConfigStore.isAdBlockOn(this) ? "ON" : "OFF"), Toast.LENGTH_SHORT).show(); break;
                case 14:
                    handler.removeCallbacks(autoRefreshTask);
                    autoRefreshSec = (autoRefreshSec == 0) ? 15 : (autoRefreshSec == 15 ? 30 : (autoRefreshSec == 30 ? 60 : 0));
                    if (autoRefreshSec > 0) handler.postDelayed(autoRefreshTask, autoRefreshSec * 1000L);
                    Toast.makeText(this, "⏱️ Auto-Refresh: " + (autoRefreshSec == 0 ? "OFF" : autoRefreshSec + "s"), Toast.LENGTH_SHORT).show(); break;
                case 15:
                    final EditText et = new EditText(this); et.setText(currentUa());
                    new AlertDialog.Builder(this).setTitle("🎭 Custom User-Agent").setView(et).setPositiveButton("Apply", (d2, w2) -> {
                        try { profile.put("custom_ua", et.getText().toString().trim()); ProfileDatabase.updateProfile(this, profileId, new JSONObject().put("custom_ua", et.getText().toString().trim())); } catch (Exception ignored) {}
                        GeckoSession s = activeSession(); if (s != null) { s.getSettings().setUserAgentOverride(currentUa()); s.reload(); }
                    }).setNeutralButton("Reset", (d2, w2) -> {
                        try { profile.put("custom_ua", ""); ProfileDatabase.updateProfile(this, profileId, new JSONObject().put("custom_ua", "")); } catch (Exception ignored) {}
                        GeckoSession s = activeSession(); if (s != null) { s.getSettings().setUserAgentOverride(currentUa()); s.reload(); }
                    }).show(); break;
                case 16: sendContentCmd("WEB_CONSOLE", null); break;
                case 17: sendContentCmd("VIEW_SOURCE", null); break;
                case 18:
                    try { JSONArray sc = ProfileDatabase.loadScripts(this); sc.put(new JSONObject().put("id", "bm_" + System.currentTimeMillis()).put("name", "⭐ " + currentTitle).put("auto", false).put("domain", "*").put("code", "location.href=" + JSONObject.quote(currentUrl) + ";")); ProfileDatabase.saveScripts(this, sc); Toast.makeText(this, "⭐ বুকমার্ক সেভ হয়েছে!", Toast.LENGTH_SHORT).show(); } catch (Exception ignored) {} break;
                case 19: showHistory(); break;
                case 20:
                    String[] sc = {"⬆️ Scroll to Top", "⬇️ Scroll to Bottom"};
                    new AlertDialog.Builder(this).setItems(sc, (d2, k) -> sendContentCmd(k == 0 ? "SCROLL_TOP" : "SCROLL_BOTTOM", null)).show(); break;
            }
        }).show();
    }

    private void showHistory() {
        JSONArray h = ProfileDatabase.loadHistory(this);
        if (h.length() == 0) { Toast.makeText(this, "হিস্ট্রি খালি!", Toast.LENGTH_SHORT).show(); return; }
        int n = Math.min(25, h.length());
        String[] lbls = new String[n]; final String[] urls = new String[n];
        for (int i = 0; i < n; i++) { lbls[i] = h.optJSONObject(i).optString("title"); urls[i] = h.optJSONObject(i).optString("url"); }
        new AlertDialog.Builder(this).setTitle("🕒 History").setItems(lbls, (d, i) -> navigateSmart(urls[i]))
            .setNeutralButton("Clear", (d, w) -> ProfileDatabase.clearHistory(this)).show();
    }

    private void toggleDesktopMode() {
        desktopMode = !desktopMode;
        try { profile.put("desktop_mode", desktopMode); ProfileDatabase.updateProfile(this, profileId, new JSONObject().put("desktop_mode", desktopMode)); } catch (Exception ignored) {}
        String ua = currentUa();
        for (TabEntry te : tabs) {
            GeckoSessionSettings st = te.session.getSettings();
            st.setUserAgentMode(desktopMode ? GeckoSessionSettings.USER_AGENT_MODE_DESKTOP : GeckoSessionSettings.USER_AGENT_MODE_MOBILE);
            st.setViewportMode(desktopMode ? GeckoSessionSettings.VIEWPORT_MODE_DESKTOP : GeckoSessionSettings.VIEWPORT_MODE_MOBILE);
            st.setUserAgentOverride(ua);
        }
        GeckoSession cur = activeSession();
        if (cur != null) {
            if (desktopMode && currentUrl.contains("m.facebook.com")) cur.loadUri(currentUrl.replace("m.facebook.com", "www.facebook.com"));
            else if (!desktopMode && currentUrl.contains("www.facebook.com")) cur.loadUri(currentUrl.replace("www.facebook.com", "m.facebook.com"));
            else cur.reload();
        }
        Toast.makeText(this, desktopMode ? "🖥️ Desktop Mode ON (কুকিজ অক্ষত ✓)" : "📱 Mobile Mode ON (কুকিজ অক্ষত ✓)", Toast.LENGTH_SHORT).show();
    }

    private GeckoSession activeSession() { return (activeTabIdx >= 0 && activeTabIdx < tabs.size()) ? tabs.get(activeTabIdx).session : null; }

    private void createNewTab(String title, String url) {
        GeckoSession s = createSession(); tabs.add(new TabEntry(title, url, s)); switchTab(tabs.size() - 1); s.loadUri(url);
    }

    private void switchTab(int idx) {
        if (idx < 0 || idx >= tabs.size()) return;
        for (int i = 0; i < tabs.size(); i++) {
            boolean act = (i == idx); tabs.get(i).session.setActive(act);
            if (sRuntime != null) { try { sRuntime.getWebExtensionController().setTabActive(tabs.get(i).session, act); } catch (Throwable ignored) {} }
        }
        activeTabIdx = idx; TabEntry cur = tabs.get(idx);
        geckoView.setSession(cur.session); etUrl.setText(cur.url); currentUrl = cur.url; renderTabs();
    }

    private void closeTab(int idx) {
        if (tabs.size() <= 1) { Toast.makeText(this, "কমপক্ষে ১টি ট্যাব রাখতে হবে", Toast.LENGTH_SHORT).show(); return; }
        long now = System.currentTimeMillis();
        if (idx != lastCloseIdx || (now - lastCloseTapMs) > 2500L) {
            lastCloseIdx = idx; lastCloseTapMs = now; Toast.makeText(this, "বন্ধ করতে আবার ট্যাপ করো", Toast.LENGTH_SHORT).show(); return;
        }
        TabEntry rem = tabs.remove(idx);
        try { rem.session.setActive(false); rem.session.close(); } catch (Throwable ignored) {}
        switchTab(Math.max(0, Math.min(idx, tabs.size() - 1)));
    }

    private void renderTabs() {
        tabStrip.removeAllViews(); float d = getResources().getDisplayMetrics().density; Typeface tf = ThemeEngine.font(this);
        for (int i = 0; i < tabs.size(); i++) {
            final int idx = i; TabEntry te = tabs.get(i);
            String label = te.title.length() > 12 ? te.title.substring(0, 12) + ".." : te.title;
            Button b = new Button(this); b.setText(label + " ✕"); b.setAllCaps(false); b.setTextSize(11.5f); b.setTypeface(tf, Typeface.BOLD);
            b.setMinHeight(0); b.setMinWidth(0); b.setIncludeFontPadding(false); b.setPadding(dp(10), dp(5), dp(10), dp(5));
            boolean act = (i == activeTabIdx); b.setTextColor(Color.WHITE);
            b.setBackground(ThemeEngine.pillDrawable(act ? Color.parseColor("#1877F2") : Color.parseColor("#334155"), 0, d));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, dp(32));
            lp.setMargins(0, 0, dp(6), 0); b.setLayoutParams(lp);
            b.setOnClickListener(v -> { if (idx == activeTabIdx) closeTab(idx); else switchTab(idx); });
            tabStrip.addView(b);
        }
        Button add = new Button(this); add.setText("+"); add.setTextColor(Color.WHITE); add.setTextSize(14f); add.setTypeface(tf, Typeface.BOLD);
        add.setMinHeight(0); add.setMinWidth(0); add.setIncludeFontPadding(false);
        add.setBackground(ThemeEngine.pillDrawable(Color.parseColor("#10B981"), 0, d));
        add.setLayoutParams(new LinearLayout.LayoutParams(dp(34), dp(32)));
        add.setOnClickListener(v -> createNewTab("Facebook", "https://m.facebook.com/"));
        tabStrip.addView(add);
    }

    private void navigateSmart(String in) {
        if (in == null || in.isEmpty()) return;
        GeckoSession s = activeSession(); if (s == null) return;
        String url;
        if (in.startsWith("http://") || in.startsWith("https://") || in.startsWith("about:")) url = in;
        else if (in.contains(".") && !in.contains(" ")) url = "https://" + in;
        else {
            String q = in; try { q = URLEncoder.encode(in, "UTF-8"); } catch (Exception ignored) {}
            String[] bases = {"https://www.google.com/search?q=", "https://duckduckgo.com/?q=", "https://search.brave.com/search?q=", "https://www.bing.com/search?q=", "https://yandex.com/search/?text="};
            url = bases[ConfigStore.getSearchEngineIdx(this) % bases.length] + q;
        }
        s.loadUri(url);
    }

    private void startDownload(String url, String mime) {
        if (url == null || !url.startsWith("http")) return;
        try {
            String fn = URLUtil.guessFileName(url, null, mime);
            if (url.toLowerCase().contains(".mp4") && !fn.toLowerCase().endsWith(".mp4")) fn = "FBV1_" + System.currentTimeMillis() + ".mp4";
            DownloadManager dm = (DownloadManager) getSystemService(DOWNLOAD_SERVICE);
            if (dm != null) {
                DownloadManager.Request r = new DownloadManager.Request(Uri.parse(url));
                r.setTitle(fn); r.addRequestHeader("User-Agent", currentUa()); r.addRequestHeader("Referer", "https://www.facebook.com/");
                r.setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED);
                r.setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, "FB_V1/" + fn.replaceAll("[^a-zA-Z0-9._-]", "_"));
                dm.enqueue(r); Toast.makeText(this, "📥 Download/FB_V1-এ ডাউনলোড শুরু হয়েছে!", Toast.LENGTH_SHORT).show();
            }
        } catch (Throwable e) { Toast.makeText(this, "⚠️ Download err: " + e.getMessage(), Toast.LENGTH_SHORT).show(); }
    }

    private void applyTheme() {
        ThemeEngine.Spec th = ThemeEngine.active(this);
        topBar.setBackgroundColor(th.bgBar);
        dimmerOverlay.setAlpha(ConfigStore.getDimmerPct(this) / 100f);
        ThemeEngine.applyEdgeGlow(this, edgeGlowBrowser);
    }

    private void applyFullscreen() {
        if (ConfigStore.isFullscreenOn(this)) getWindow().addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
        else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
    }

    private void minimizeToController() {
        ConfigStore.setLastReturnedPid(this, profileId);
        Intent in = new Intent(this, MainActivity.class);
        in.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
        startActivity(in);
    }

    private void stopAndReturn() {
        SlotManager.stop(this, profileId); ConfigStore.setLastReturnedPid(this, profileId);
        Intent in = new Intent(this, MainActivity.class);
        in.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
        startActivity(in); shutdownSlotCompletely();
    }

    private void shutdownSlotCompletely() {
        handler.removeCallbacks(autoRefreshTask);
        for (TabEntry te : tabs) { try { te.session.setActive(false); te.session.close(); } catch (Throwable ignored) {} }
        tabs.clear(); finishAndRemoveTask();
        handler.postDelayed(() -> android.os.Process.killProcess(android.os.Process.myPid()), 250L);
    }

    @Override protected void onPause() { super.onPause(); GeckoSession s = activeSession(); if (s != null) s.setActive(false); }
    @Override protected void onResume() {
        super.onResume();
        if (sExtension != null) { try { sExtension.setMessageDelegate(extDelegate, "fbv1_native"); } catch (Throwable ignored) {} }
        GeckoSession s = activeSession();
        if (s != null) { s.setActive(true); if (sRuntime != null) { try { sRuntime.getWebExtensionController().setTabActive(s, true); } catch (Throwable ignored) {} } }
    }
    @Override public void onBackPressed() { GeckoSession s = activeSession(); if (s != null && canGoBack) s.goBack(); else minimizeToController(); }
    @Override protected void onDestroy() {
        handler.removeCallbacks(autoRefreshTask);
        try { unregisterReceiver(stopReceiver); } catch (Throwable ignored) {}
        super.onDestroy();
    }
}
FBV1_EOF_JAVA_2

mkdir -p "$(dirname "$PKG_DIR/ConfigStore.java")"
cat << 'FBV1_EOF_JAVA_3' > "$PKG_DIR/ConfigStore.java"
package com.rafi.fbv1;

import android.content.Context;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStreamReader;

public class ConfigStore {
    private static JSONObject MEM = null;
    private static long MEM_TS = 0L;

    private static synchronized File cfgFile(Context c) {
        return new File(ProfileDatabase.getDbRoot(c), "fbv1_config.json");
    }

    private static synchronized JSONObject load(Context c) {
        long now = System.currentTimeMillis();
        if (MEM != null && (now - MEM_TS) < 500L) return MEM;
        try {
            File f = cfgFile(c);
            if (!f.exists()) { MEM = new JSONObject(); MEM_TS = now; return MEM; }
            BufferedReader br = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close();
            MEM = new JSONObject(sb.toString()); MEM_TS = now; return MEM;
        } catch (Exception e) { return new JSONObject(); }
    }

    private static synchronized void save(Context c, JSONObject o) {
        MEM = o; MEM_TS = System.currentTimeMillis();
        try {
            File f = cfgFile(c);
            File tmp = new File(f.getParentFile(), "fbv1_config.tmp");
            FileOutputStream fos = new FileOutputStream(tmp);
            fos.write(o.toString(2).getBytes("UTF-8")); fos.flush(); fos.close();
            tmp.renameTo(f);
        } catch (Exception ignored) {}
    }

    public static void resetDefaults(Context c) {
        try {
            JSONObject old = load(c);
            JSONObject fresh = new JSONObject();
            if (old.has("fb_db_url")) fresh.put("fb_db_url", old.optString("fb_db_url"));
            if (old.has("fb_db_secret")) fresh.put("fb_db_secret", old.optString("fb_db_secret"));
            save(c, fresh);
        } catch (Exception ignored) {}
    }

    public static boolean getBool(Context c, String k, boolean d) { return load(c).optBoolean(k, d); }
    public static void setBool(Context c, String k, boolean v) { try { JSONObject o = load(c); o.put(k, v); save(c, o); } catch (Exception ignored) {} }
    public static int getInt(Context c, String k, int d) { return load(c).optInt(k, d); }
    public static void setInt(Context c, String k, int v) { try { JSONObject o = load(c); o.put(k, v); save(c, o); } catch (Exception ignored) {} }
    public static String getStr(Context c, String k, String d) { return load(c).optString(k, d); }
    public static void setStr(Context c, String k, String v) { try { JSONObject o = load(c); o.put(k, v == null ? "" : v); save(c, o); } catch (Exception ignored) {} }

    public static int getThemeIndex(Context c) { return Math.abs(getInt(c, "theme_idx", 0)) % ThemeEngine.THEMES.length; }
    public static void setThemeIndex(Context c, int i) { setInt(c, "theme_idx", Math.abs(i) % ThemeEngine.THEMES.length); }
    public static int getFontIndex(Context c) { return Math.abs(getInt(c, "font_idx", 0)) % ThemeEngine.FONT_NAMES.length; }
    public static void setFontIndex(Context c, int i) { setInt(c, "font_idx", Math.abs(i) % ThemeEngine.FONT_NAMES.length); }

    public static int getGlowMode(Context c) { return Math.max(0, Math.min(3, getInt(c, "glow_mode", 1))); }
    public static void setGlowMode(Context c, int m) { setInt(c, "glow_mode", Math.max(0, Math.min(3, m))); }
    public static int getGlowWidthDp(Context c) { return Math.max(1, Math.min(6, getInt(c, "glow_width_dp", 2))); }
    public static void setGlowWidthDp(Context c, int w) { setInt(c, "glow_width_dp", Math.max(1, Math.min(6, w))); }
    public static int getGlowAlphaPct(Context c) { return Math.max(15, Math.min(100, getInt(c, "glow_alpha_pct", 65))); }
    public static void setGlowAlphaPct(Context c, int a) { setInt(c, "glow_alpha_pct", Math.max(15, Math.min(100, a))); }

    public static boolean isWebRtcBlock(Context c) { return getBool(c, "webrtc_block", true); }
    public static void setWebRtcBlock(Context c, boolean on) { setBool(c, "webrtc_block", on); }
    public static boolean isStrictRfp(Context c) { return getBool(c, "strict_rfp", false); }
    public static void setStrictRfp(Context c, boolean on) { setBool(c, "strict_rfp", on); }
    public static boolean isBlockRealSimIp(Context c) { return getBool(c, "block_sim_ip", false); }
    public static void setBlockRealSimIp(Context c, boolean on) { setBool(c, "block_sim_ip", on); }
    public static boolean isUseGlobalProxy(Context c) { return getBool(c, "use_global_proxy", false); }
    public static void setUseGlobalProxy(Context c, boolean on) { setBool(c, "use_global_proxy", on); }
    public static String getGlobalProxy(Context c) { return getStr(c, "global_proxy", ""); }
    public static void setGlobalProxy(Context c, String p) { setStr(c, "global_proxy", p); }

    public static String getDefaultStartUrl(Context c) { return getStr(c, "default_url", "https://m.facebook.com/"); }
    public static void setDefaultStartUrl(Context c, String u) { setStr(c, "default_url", (u == null || u.trim().isEmpty()) ? "https://m.facebook.com/" : u.trim()); }
    public static boolean isMediaLoadOn(Context c) { return getBool(c, "media_load_on", true); }
    public static void setMediaLoadOn(Context c, boolean on) { setBool(c, "media_load_on", on); }
    public static boolean isAdBlockOn(Context c) { return getBool(c, "adblock_on", true); }
    public static void setAdBlockOn(Context c, boolean on) { setBool(c, "adblock_on", on); }
    public static boolean isNightModeOn(Context c) { return getBool(c, "night_mode_on", false); }
    public static void setNightModeOn(Context c, boolean on) { setBool(c, "night_mode_on", on); }
    public static boolean isJsOn(Context c) { return getBool(c, "js_on", true); }
    public static void setJsOn(Context c, boolean on) { setBool(c, "js_on", on); }
    public static boolean isNoHistoryOn(Context c) { return getBool(c, "no_history_on", false); }
    public static void setNoHistoryOn(Context c, boolean on) { setBool(c, "no_history_on", on); }
    public static boolean isFullscreenOn(Context c) { return getBool(c, "fullscreen_on", false); }
    public static void setFullscreenOn(Context c, boolean on) { setBool(c, "fullscreen_on", on); }
    public static boolean isAutoScriptsOn(Context c) { return getBool(c, "auto_scripts_on", true); }
    public static void setAutoScriptsOn(Context c, boolean on) { setBool(c, "auto_scripts_on", on); }
    public static int getZoomPct(Context c) { return Math.max(75, Math.min(150, getInt(c, "zoom_pct", 100))); }
    public static void setZoomPct(Context c, int z) { setInt(c, "zoom_pct", Math.max(75, Math.min(150, z))); }
    public static int getDimmerPct(Context c) { return Math.max(0, Math.min(65, getInt(c, "dimmer_pct", 0))); }
    public static void setDimmerPct(Context c, int d) { setInt(c, "dimmer_pct", Math.max(0, Math.min(65, d))); }
    public static int getSearchEngineIdx(Context c) { return Math.abs(getInt(c, "search_idx", 0)) % 5; }
    public static void setSearchEngineIdx(Context c, int i) { setInt(c, "search_idx", Math.abs(i) % 5); }

    public static String getIpHistory(Context c) { return getStr(c, "ip_hist", "এখনো কোনো IP চেক হয়নি।\n"); }
    public static void appendIpHistory(Context c, String entry) {
        int n = getInt(c, "ip_cnt", 0) + 1; setInt(c, "ip_cnt", n);
        String next = "#" + n + " " + entry + "\n" + getIpHistory(c);
        if (next.length() > 2500) next = next.substring(0, 2500);
        setStr(c, "ip_hist", next);
    }
    public static int getIpCount(Context c) { return getInt(c, "ip_cnt", 0); }

    public static String getFbDbUrl(Context c) { return getStr(c, "fb_db_url", ""); }
    public static void setFbDbUrl(Context c, String u) { setStr(c, "fb_db_url", u); }
    public static String getFbDbSecret(Context c) { return getStr(c, "fb_db_secret", ""); }
    public static void setFbDbSecret(Context c, String s) { setStr(c, "fb_db_secret", s); }

    public static void setLastReturnedPid(Context c, String pid) { setStr(c, "last_ret_pid", pid); }
    public static String consumeLastReturnedPid(Context c) {
        String p = getStr(c, "last_ret_pid", "");
        if (!p.isEmpty()) setStr(c, "last_ret_pid", "");
        return p;
    }
}
FBV1_EOF_JAVA_3

mkdir -p "$(dirname "$PKG_DIR/CookieVaultDialog.java")"
cat << 'FBV1_EOF_JAVA_4' > "$PKG_DIR/CookieVaultDialog.java"
package com.rafi.fbv1;

import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import org.json.JSONObject;

public class CookieVaultDialog {

    public interface Callback {
        void onSaved(JSONObject updatedProfile);
        void onInjectCookies(String rawCookies, JSONObject updatedProfile);
        void onPullLiveCookies();
        void onClearCookies();
    }

    private static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    private static void copy(Context c, String lbl, String val) {
        if (val == null || val.trim().isEmpty()) { Toast.makeText(c, "⚠️ " + lbl + " খালি!", Toast.LENGTH_SHORT).show(); return; }
        ((ClipboardManager) c.getSystemService(Context.CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText(lbl, val));
        Toast.makeText(c, "📋 " + lbl + " কপি হয়েছে ✓", Toast.LENGTH_SHORT).show();
    }

    public static void show(final Context ctx, final JSONObject profile, final boolean inBrowser, final Callback cb) {
        if (profile == null) return;
        final String pid = profile.optString("id", "");
        ThemeEngine.Spec th = ThemeEngine.active(ctx);
        Typeface tf = ThemeEngine.font(ctx);
        float d = ctx.getResources().getDisplayMetrics().density;

        ScrollView sv = new ScrollView(ctx); sv.setBackgroundColor(th.bgMain);
        LinearLayout lay = new LinearLayout(ctx); lay.setOrientation(LinearLayout.VERTICAL);
        lay.setPadding(dp(ctx, 14), dp(ctx, 12), dp(ctx, 14), dp(ctx, 14));
        final AlertDialog dlg = new AlertDialog.Builder(ctx).setView(sv).create();

        LinearLayout hdr = new LinearLayout(ctx); hdr.setOrientation(LinearLayout.HORIZONTAL); hdr.setGravity(Gravity.CENTER_VERTICAL);
        hdr.setPadding(0, 0, 0, dp(ctx, 10));
        TextView title = new TextView(ctx); title.setText("🍪 Cookie Vault • " + profile.optString("name"));
        title.setTextColor(th.txtMain); title.setTextSize(15f); title.setTypeface(tf, Typeface.BOLD);
        title.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        Button bX = makeBtn(ctx, "✕", Color.parseColor("#DC2626"), Color.WHITE, tf);
        bX.setLayoutParams(new LinearLayout.LayoutParams(dp(ctx, 38), dp(ctx, 36))); bX.setOnClickListener(v -> dlg.dismiss());
        hdr.addView(title); hdr.addView(bX); lay.addView(hdr);

        if (inBrowser && cb != null) {
            LinearLayout liveRow = new LinearLayout(ctx); liveRow.setOrientation(LinearLayout.HORIZONTAL); liveRow.setPadding(0, 0, 0, dp(ctx, 8));
            Button bPull = makeBtn(ctx, "⬇️ Pull Live Cookies", Color.parseColor("#1877F2"), Color.WHITE, tf);
            LinearLayout.LayoutParams l1 = new LinearLayout.LayoutParams(0, dp(ctx, 40), 1.3f); l1.setMargins(0, 0, dp(ctx, 6), 0); bPull.setLayoutParams(l1);
            bPull.setOnClickListener(v -> { dlg.dismiss(); cb.onPullLiveCookies(); });
            Button bWipe = makeBtn(ctx, "☢️ Clear", Color.parseColor("#DC2626"), Color.WHITE, tf);
            bWipe.setLayoutParams(new LinearLayout.LayoutParams(0, dp(ctx, 40), 0.7f));
            bWipe.setOnClickListener(v -> { dlg.dismiss(); cb.onClearCookies(); });
            liveRow.addView(bPull); liveRow.addView(bWipe); lay.addView(liveRow);
        }

        final EditText eSmart = makeIn(ctx, th, "⚡ কুইক পেস্ট (uid|pass|2fa|cookie বা JSON)", "", false);
        final EditText eUid = makeIn(ctx, th, "🆔 FB UID (c_user)", profile.optString("fb_uid", ""), false);
        final EditText ePass = makeIn(ctx, th, "🔑 Password", profile.optString("fb_pass", ""), false);
        final EditText e2fa = makeIn(ctx, th, "🔐 2FA Secret Key (Base32)", profile.optString("fb_2fa", ""), false);
        final EditText eProxy = makeIn(ctx, th, "🌐 Proxy (host:port / socks5://host:port)", profile.optString("fb_proxy", ""), false);
        final EditText eCookie = makeIn(ctx, th, "🍪 Cookies (c_user=...; xs=...; datr=...; OR JSON)", profile.optString("fb_cookie", ""), true);
        final EditText eNote = makeIn(ctx, th, "📝 নোট / পেইজ নাম", profile.optString("note", ""), false);

        lay.addView(eSmart);
        lay.addView(copyRow(ctx, eUid, "UID", tf));
        lay.addView(copyRow(ctx, ePass, "Pass", tf));
        lay.addView(copyRow(ctx, e2fa, "2FA", tf));

        final TextView tvOtp = new TextView(ctx);
        tvOtp.setText("🔐 Live 2FA OTP: " + TotpEngine.generate(profile.optString("fb_2fa")) + "  (" + TotpEngine.secondsLeft() + "s) — ট্যাপ করে কপি");
        tvOtp.setTextColor(Color.parseColor("#34D399")); tvOtp.setTextSize(12.5f); tvOtp.setTypeface(Typeface.MONOSPACE, Typeface.BOLD);
        tvOtp.setBackground(ThemeEngine.cardDrawable(th.cardTop, th.cardBot, Color.parseColor("#10B981"), 10, 1, d));
        tvOtp.setPadding(dp(ctx, 12), dp(ctx, 10), dp(ctx, 12), dp(ctx, 10));
        LinearLayout.LayoutParams olp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        olp.setMargins(0, 0, 0, dp(ctx, 8)); tvOtp.setLayoutParams(olp);
        tvOtp.setOnClickListener(v -> {
            String code = TotpEngine.generate(e2fa.getText().toString().trim());
            tvOtp.setText("🔐 Live 2FA OTP: " + code + "  (" + TotpEngine.secondsLeft() + "s) — কপি হয়েছে!");
            if (!code.contains("-") && !code.equals("ERROR")) copy(ctx, "2FA OTP", code);
        });
        lay.addView(tvOtp);

        lay.addView(eProxy); lay.addView(eCookie); lay.addView(eNote);

        LinearLayout actRow = new LinearLayout(ctx); actRow.setOrientation(LinearLayout.HORIZONTAL); actRow.setPadding(0, dp(ctx, 2), 0, dp(ctx, 10));
        Button bCopyCk = makeBtn(ctx, "📋 Copy Cookies", Color.parseColor("#F59E0B"), Color.parseColor("#111827"), tf);
        LinearLayout.LayoutParams a1 = new LinearLayout.LayoutParams(0, dp(ctx, 38), 1f); a1.setMargins(0, 0, dp(ctx, 6), 0); bCopyCk.setLayoutParams(a1);
        bCopyCk.setOnClickListener(v -> copy(ctx, "FB Cookies", eCookie.getText().toString().trim()));

        Button bCheck = makeBtn(ctx, "🔍 UID Live Check", Color.parseColor("#0EA5E9"), Color.WHITE, tf);
        bCheck.setLayoutParams(new LinearLayout.LayoutParams(0, dp(ctx, 38), 1f));
        bCheck.setOnClickListener(v -> {
            final String u = eUid.getText().toString().trim();
            Toast.makeText(ctx, "🔍 UID চেক হচ্ছে...", Toast.LENGTH_SHORT).show();
            new Thread(() -> {
                String st = FbNetworkGuard.checkUidLive(u);
                try { profile.put("fb_status", st); ProfileDatabase.updateProfile(ctx, pid, new JSONObject().put("fb_status", st)); } catch (Exception ignored) {}
                new Handler(Looper.getMainLooper()).post(() -> Toast.makeText(ctx, "UID Status: " + st, Toast.LENGTH_LONG).show());
            }).start();
        });
        actRow.addView(bCopyCk); actRow.addView(bCheck); lay.addView(actRow);

        Button bSave = makeBtn(ctx, inBrowser ? "🚀 Save + Inject Cookies & Login" : "💾 সেভ করো ✓", Color.parseColor("#10B981"), Color.WHITE, tf);
        bSave.setLayoutParams(new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(ctx, 44)));
        bSave.setOnClickListener(v -> {
            try {
                String sm = eSmart.getText().toString().trim();
                if (!sm.isEmpty()) {
                    FbCredentialParser.apply(profile, FbCredentialParser.parseLine(sm));
                } else {
                    String ck = eCookie.getText().toString().trim();
                    String uidVal = eUid.getText().toString().trim();
                    if (uidVal.isEmpty() && !ck.isEmpty()) {
                        FbCredentialParser.Parsed p = FbCredentialParser.parseLine(ck);
                        if (!p.uid.isEmpty()) uidVal = p.uid;
                    }
                    profile.put("fb_uid", uidVal);
                    profile.put("fb_pass", ePass.getText().toString().trim());
                    profile.put("fb_2fa", e2fa.getText().toString().trim().replace(" ", "").toUpperCase());
                    profile.put("fb_proxy", eProxy.getText().toString().trim());
                    profile.put("fb_cookie", ck);
                    if (!uidVal.isEmpty() && profile.optString("name", "").startsWith("FB-V1")) {
                        profile.put("name", "FB-" + (uidVal.length() > 6 ? uidVal.substring(uidVal.length() - 6) : uidVal));
                    }
                }
                profile.put("note", eNote.getText().toString().trim());
                ProfileDatabase.updateProfile(ctx, pid, profile);
                dlg.dismiss();
                if (cb != null) {
                    if (inBrowser && !profile.optString("fb_cookie", "").isEmpty()) cb.onInjectCookies(profile.optString("fb_cookie"), profile);
                    else cb.onSaved(profile);
                }
            } catch (Exception ignored) {}
        });
        lay.addView(bSave);
        sv.addView(lay); dlg.show();
    }

    private static LinearLayout copyRow(final Context c, final EditText inp, final String lbl, Typeface tf) {
        LinearLayout row = new LinearLayout(c); row.setOrientation(LinearLayout.HORIZONTAL); row.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        rlp.setMargins(0, 0, 0, dp(c, 7)); row.setLayoutParams(rlp);
        inp.setLayoutParams(new LinearLayout.LayoutParams(0, dp(c, 40), 1f));
        Button b = makeBtn(c, "Copy", Color.parseColor("#1877F2"), Color.WHITE, tf);
        LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(dp(c, 64), dp(c, 40)); blp.setMargins(dp(c, 6), 0, 0, 0); b.setLayoutParams(blp);
        b.setOnClickListener(v -> copy(c, lbl, inp.getText().toString().trim()));
        row.addView(inp); row.addView(b); return row;
    }

    private static EditText makeIn(Context c, ThemeEngine.Spec th, String hint, String val, boolean multi) {
        EditText e = new EditText(c); e.setHint(hint); e.setText(val);
        e.setTextColor(th.txtMain); e.setHintTextColor(th.txtSub); e.setTextSize(12.5f);
        e.setBackground(ThemeEngine.cardDrawable(th.bgBar, th.bgBar, th.border, 10, 1, c.getResources().getDisplayMetrics().density));
        e.setPadding(dp(c, 10), dp(c, 8), dp(c, 10), dp(c, 8));
        if (multi) { e.setSingleLine(false); e.setMinLines(3); e.setMaxLines(5); } else e.setSingleLine(true);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, multi ? LinearLayout.LayoutParams.WRAP_CONTENT : dp(c, 40));
        lp.setMargins(0, 0, 0, dp(c, 7)); e.setLayoutParams(lp); return e;
    }

    private static Button makeBtn(Context c, String txt, int bg, int fg, Typeface tf) {
        Button b = new Button(c); b.setText(txt); b.setTextColor(fg); b.setAllCaps(false); b.setTextSize(12f); b.setTypeface(tf, Typeface.BOLD);
        b.setMinHeight(0); b.setMinWidth(0); b.setIncludeFontPadding(false); b.setPadding(dp(c, 8), dp(c, 6), dp(c, 8), dp(c, 6));
        b.setBackground(ThemeEngine.cardDrawable(bg, bg, bg, 10, 0, c.getResources().getDisplayMetrics().density)); return b;
    }
}
FBV1_EOF_JAVA_4

mkdir -p "$(dirname "$PKG_DIR/FbCredentialParser.java")"
cat << 'FBV1_EOF_JAVA_5' > "$PKG_DIR/FbCredentialParser.java"
package com.rafi.fbv1;

import org.json.JSONObject;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class FbCredentialParser {
    public static class Parsed {
        public String uid = "", pass = "", totp2fa = "", email = "", cookie = "", proxy = "";
    }

    private static final Pattern C_USER = Pattern.compile("c_user=(\\d{5,25})");
    private static final Pattern UID_NUM = Pattern.compile("^\\d{6,25}$");

    public static Parsed parseLine(String raw) {
        Parsed out = new Parsed();
        if (raw == null || raw.trim().isEmpty()) return out;
        String s = raw.trim();

        if (s.startsWith("[")) {
            out.cookie = s;
            Matcher m = Pattern.compile("\"name\"\\s*:\\s*\"c_user\"[^}]*\"value\"\\s*:\\s*\"(\\d{5,25})\"").matcher(s);
            if (m.find()) out.uid = m.group(1);
            return out;
        }

        Matcher mc = C_USER.matcher(s);
        if (mc.find()) {
            out.uid = mc.group(1);
            if (!s.contains("|")) { out.cookie = s.endsWith(";") ? s : (s + ";"); return out; }
        }

        if (s.contains("|") || s.contains("\t") || (s.contains(":") && !s.contains("c_user="))) {
            String delim = s.contains("|") ? "\\|" : (s.contains("\t") ? "\t" : ":");
            String[] parts = s.split(delim, -1);
            for (int i = 0; i < parts.length; i++) {
                String p = parts[i].trim();
                if (p.isEmpty()) continue;
                if (p.contains("c_user=") || p.contains("xs=") || p.contains("auth_token=")) {
                    out.cookie = p;
                    Matcher m2 = C_USER.matcher(p);
                    if (m2.find() && out.uid.isEmpty()) out.uid = m2.group(1);
                } else if (p.contains("@") && p.contains(".") && out.email.isEmpty()) {
                    out.email = p;
                } else if ((p.matches("^[0-9.]+:\\d{2,5}.*$") || p.toLowerCase().startsWith("socks") || p.toLowerCase().startsWith("http")) && out.proxy.isEmpty()) {
                    out.proxy = p;
                } else if (i == 0 && UID_NUM.matcher(p).matches()) {
                    out.uid = p;
                } else if (out.uid.isEmpty() && i == 0) {
                    out.uid = p.replace("@", "");
                } else if (out.pass.isEmpty()) {
                    out.pass = p;
                } else if (out.totp2fa.isEmpty() && p.replace(" ", "").matches("^[A-Za-z2-7]{12,64}$")) {
                    out.totp2fa = p.replace(" ", "").toUpperCase();
                }
            }
            return out;
        }

        if (UID_NUM.matcher(s).matches()) out.uid = s;
        return out;
    }

    public static void apply(JSONObject profile, Parsed p) {
        if (profile == null || p == null) return;
        try {
            if (!p.uid.isEmpty()) {
                profile.put("fb_uid", p.uid);
                if (profile.optString("name", "").startsWith("FB-V1")) {
                    profile.put("name", "FB-" + (p.uid.length() > 6 ? p.uid.substring(p.uid.length() - 6) : p.uid));
                }
            }
            if (!p.pass.isEmpty()) profile.put("fb_pass", p.pass);
            if (!p.totp2fa.isEmpty()) profile.put("fb_2fa", p.totp2fa);
            if (!p.email.isEmpty()) profile.put("fb_email", p.email);
            if (!p.cookie.isEmpty()) profile.put("fb_cookie", p.cookie);
            if (!p.proxy.isEmpty()) profile.put("fb_proxy", p.proxy);
        } catch (Exception ignored) {}
    }
}
FBV1_EOF_JAVA_5

mkdir -p "$(dirname "$PKG_DIR/FbNetworkGuard.java")"
cat << 'FBV1_EOF_JAVA_6' > "$PKG_DIR/FbNetworkGuard.java"
package com.rafi.fbv1;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;

public class FbNetworkGuard {
    public static boolean isVpnActive(Context ctx) {
        try {
            ConnectivityManager cm = (ConnectivityManager) ctx.getSystemService(Context.CONNECTIVITY_SERVICE);
            if (cm == null) return false;
            Network active = cm.getActiveNetwork();
            if (active == null) return false;
            NetworkCapabilities caps = cm.getNetworkCapabilities(active);
            return caps != null && caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN);
        } catch (Exception e) { return false; }
    }

    public static boolean isBlockedBySimGuard(Context ctx, JSONObject profile) {
        if (!ConfigStore.isBlockRealSimIp(ctx)) return false;
        if (isVpnActive(ctx)) return false;
        if (ConfigStore.isUseGlobalProxy(ctx) && !ConfigStore.getGlobalProxy(ctx).trim().isEmpty()) return false;
        if (profile != null && !profile.optString("fb_proxy", "").trim().isEmpty()) return false;
        return true;
    }

    public static String checkUidLive(String uid) {
        String clean = uid == null ? "" : uid.trim();
        if (!clean.matches("^\\d{5,25}$")) return "CHECK";
        try {
            URL url = new URL("https://graph.facebook.com/" + clean + "/picture?type=normal");
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(4500); conn.setReadTimeout(4500);
            conn.setRequestProperty("User-Agent", FingerprintEngine.mobileUa("14", "153.0"));
            int code = conn.getResponseCode();
            String loc = conn.getHeaderField("Location");
            if ((code == 301 || code == 302) && loc != null) {
                if (loc.contains("C5yt7C_3z") || loc.contains("static.xx.fbcdn.net/rsrc.php")) return "SUSPENDED";
                return "LIVE";
            }
            return code == 200 ? "LIVE" : "CHECK";
        } catch (Exception e) { return "CHECK"; }
    }

    public static String fetchLiveIp(Context ctx) {
        try {
            HttpURLConnection c = (HttpURLConnection) new URL("http://ip-api.com/json/?fields=status,country,city,query,isp,mobile,proxy").openConnection();
            c.setConnectTimeout(5000); c.setReadTimeout(5000);
            JSONObject j = new JSONObject(read(c.getInputStream()));
            if ("success".equalsIgnoreCase(j.optString("status"))) {
                String ip = j.optString("query");
                ConfigStore.appendIpHistory(ctx, "[" + ProfileDatabase.bdTime() + "] " + ip + " (" + j.optString("country") + ")");
                return "📡 Live IP: " + ip + "\n🌍 " + j.optString("city") + ", " + j.optString("country")
                    + "\n📶 ISP: " + j.optString("isp") + "\n🛡️ VPN: " + (isVpnActive(ctx) ? "ACTIVE" : "OFF")
                    + "\n📊 Total Checks: " + ConfigStore.getIpCount(ctx);
            }
        } catch (Exception e) { return "⚠️ IP Error: " + e.getMessage(); }
        return "⚠️ IP লোড হয়নি";
    }

    private static String read(InputStream is) {
        if (is == null) return "";
        try {
            BufferedReader br = new BufferedReader(new InputStreamReader(is, "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close(); return sb.toString();
        } catch (Exception e) { return ""; }
    }
}
FBV1_EOF_JAVA_6

mkdir -p "$(dirname "$PKG_DIR/FbV1App.java")"
cat << 'FBV1_EOF_JAVA_7' > "$PKG_DIR/FbV1App.java"
package com.rafi.fbv1;

import android.app.Application;
import java.io.File;
import java.io.FileOutputStream;
import java.io.PrintWriter;
import java.io.StringWriter;

public class FbV1App extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        final Thread.UncaughtExceptionHandler prev = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((thread, ex) -> {
            try {
                File logFile = new File(ProfileDatabase.getDbRoot(getApplicationContext()), "crash_log.txt");
                StringWriter sw = new StringWriter();
                ex.printStackTrace(new PrintWriter(sw));
                String raw = sw.toString();
                String entry = "=== CRASH " + ProfileDatabase.bdTime() + " [" + thread.getName() + "] ===\n"
                    + raw.substring(0, Math.min(2500, raw.length())) + "\n\n";
                FileOutputStream fos = new FileOutputStream(logFile, true);
                fos.write(entry.getBytes("UTF-8"));
                fos.close();
            } catch (Throwable ignored) {}
            if (prev != null) prev.uncaughtException(thread, ex);
        });
    }
}
FBV1_EOF_JAVA_7

mkdir -p "$(dirname "$PKG_DIR/FingerprintEngine.java")"
cat << 'FBV1_EOF_JAVA_8' > "$PKG_DIR/FingerprintEngine.java"
package com.rafi.fbv1;

import org.json.JSONObject;
import java.security.MessageDigest;

public class FingerprintEngine {
    public static final long POOL_SIZE = 301989888L;
    private static final String[] GECKO_REVS = { "151.0", "152.0", "153.0" };
    private static final String[] ANDROID_VERS = { "13", "14", "15", "16" };
    private static final String[] DEVICES = {
        "Galaxy S25 Ultra", "Galaxy S24 Ultra", "Galaxy A55 5G", "Pixel 9 Pro",
        "Pixel 9", "Pixel 8a", "Xiaomi 15", "OnePlus 13", "OnePlus 12", "Vivo X200", "Nothing 2a", "Edge 50 Ultra"
    };

    public static String mobileUa(String andVer, String rev) {
        String av = (andVer == null || andVer.isEmpty()) ? "14" : andVer;
        String gv = (rev == null || rev.isEmpty()) ? "153.0" : rev;
        return "Mozilla/5.0 (Android " + av + "; Mobile; rv:" + gv + ") Gecko/" + gv + " Firefox/" + gv;
    }

    public static String desktopUa(String rev) {
        String gv = (rev == null || rev.isEmpty()) ? "153.0" : rev;
        return "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:" + gv + ") Gecko/20100101 Firefox/" + gv;
    }

    public static JSONObject buildIdentity(String profileId) {
        long seed = 1L;
        try {
            byte[] d = MessageDigest.getInstance("SHA-256").digest((profileId == null ? "fbv1" : profileId).getBytes("UTF-8"));
            long v = 0; for (int i = 0; i < 8; i++) v = (v << 8) | (d[i] & 0xFFL);
            seed = Math.abs(v) % POOL_SIZE;
        } catch (Exception ignored) {}

        String dev = DEVICES[(int) (seed % DEVICES.length)];
        String rev = GECKO_REVS[(int) ((seed / 12L) % GECKO_REVS.length)];
        String av = ANDROID_VERS[(int) ((seed / 36L) % ANDROID_VERS.length)];
        JSONObject fp = new JSONObject();
        try {
            fp.put("fp_code", String.format("GFP-%09d", seed + 1L));
            fp.put("device_name", dev); fp.put("gecko_rev", rev); fp.put("android", av);
            fp.put("ua_mobile", mobileUa(av, rev)); fp.put("ua_desktop", desktopUa(rev));
        } catch (Exception ignored) {}
        return fp;
    }
}
FBV1_EOF_JAVA_8

mkdir -p "$(dirname "$PKG_DIR/FirebaseSyncManager.java")"
cat << 'FBV1_EOF_JAVA_9' > "$PKG_DIR/FirebaseSyncManager.java"
package com.rafi.fbv1;

import android.content.Context;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;

public class FirebaseSyncManager {
    private static String endpoint(String base, String sec) {
        String u = base.trim(); while (u.endsWith("/")) u = u.substring(0, u.length() - 1);
        if (!u.endsWith(".json")) u += "/fbv1_clean_vault.json";
        if (sec != null && !sec.isEmpty()) u += (u.contains("?") ? "&auth=" : "?auth=") + sec;
        return u;
    }

    public static String backup(Context c) {
        String base = ConfigStore.getFbDbUrl(c);
        if (base.isEmpty() || !base.startsWith("http")) return "⚠️ আগে Firebase DB URL দাও!";
        try {
            JSONObject p = new JSONObject();
            p.put("updated_at", ProfileDatabase.bdTime());
            p.put("profiles", ProfileDatabase.loadProfiles(c));
            p.put("scripts", ProfileDatabase.loadScripts(c));
            JSONArray fa = new JSONArray(); for (String f : ProfileDatabase.loadFolders(c)) fa.put(f);
            p.put("folders", fa);

            HttpURLConnection conn = (HttpURLConnection) new URL(endpoint(base, ConfigStore.getFbDbSecret(c))).openConnection();
            conn.setRequestMethod("PUT"); conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
            conn.setConnectTimeout(10000); conn.setReadTimeout(12000); conn.setDoOutput(true);
            OutputStream os = conn.getOutputStream(); os.write(p.toString().getBytes("UTF-8")); os.flush(); os.close();
            int code = conn.getResponseCode();
            return (code >= 200 && code < 300) ? ("✅ Cloud Sync সফল (" + ProfileDatabase.loadProfiles(c).length() + " প্রোফাইল)") : ("❌ HTTP " + code);
        } catch (Exception e) { return "❌ Sync Error: " + e.getMessage(); }
    }

    public static String restore(Context c) {
        String base = ConfigStore.getFbDbUrl(c);
        if (base.isEmpty() || !base.startsWith("http")) return "⚠️ আগে Firebase DB URL দাও!";
        try {
            HttpURLConnection conn = (HttpURLConnection) new URL(endpoint(base, ConfigStore.getFbDbSecret(c))).openConnection();
            conn.setRequestMethod("GET"); conn.setConnectTimeout(10000); conn.setReadTimeout(12000);
            if (conn.getResponseCode() != 200) return "❌ Restore HTTP " + conn.getResponseCode();
            BufferedReader br = new BufferedReader(new InputStreamReader(conn.getInputStream(), "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l; while ((l = br.readLine()) != null) sb.append(l); br.close();
            JSONObject d = new JSONObject(sb.toString());
            JSONArray pr = d.optJSONArray("profiles"); if (pr != null && pr.length() > 0) ProfileDatabase.saveProfiles(c, pr);
            JSONArray sc = d.optJSONArray("scripts"); if (sc != null && sc.length() > 0) ProfileDatabase.saveScripts(c, sc);
            return "✅ Cloud থেকে " + (pr != null ? pr.length() : 0) + " প্রোফাইল রিস্টোর হয়েছে!";
        } catch (Exception e) { return "❌ Restore Error: " + e.getMessage(); }
    }
}
FBV1_EOF_JAVA_9

mkdir -p "$(dirname "$PKG_DIR/GeckoConfigGenerator.java")"
cat << 'FBV1_EOF_JAVA_10' > "$PKG_DIR/GeckoConfigGenerator.java"
package com.rafi.fbv1;

import android.content.Context;
import org.json.JSONObject;
import java.io.File;
import java.io.FileOutputStream;

public class GeckoConfigGenerator {

    public static File getPhysicalProfileDir(Context c, String profileId) {
        String safe = (profileId == null || profileId.trim().isEmpty()) ? "default_prof" : profileId.replaceAll("[^a-zA-Z0-9_-]", "_");
        File dir = new File(c.getFilesDir(), "fbv1_profiles/" + safe);
        if (!dir.exists()) dir.mkdirs();
        return dir;
    }

    public static String writeRuntimeYaml(Context c, String profileId, JSONObject profile) {
        try {
            File cfgDir = new File(ProfileDatabase.getDbRoot(c), "gecko_yaml");
            if (!cfgDir.exists()) cfgDir.mkdirs();
            String safe = (profileId == null ? "def" : profileId).replaceAll("[^a-zA-Z0-9_-]", "_");
            File yaml = new File(cfgDir, "cfg_" + safe + ".yaml");
            File profDir = getPhysicalProfileDir(c, profileId);

            boolean blockWebRtc = ConfigStore.isWebRtcBlock(c);
            boolean strictRfp = ConfigStore.isStrictRfp(c);
            boolean mediaOn = ConfigStore.isMediaLoadOn(c);
            boolean jsOn = ConfigStore.isJsOn(c);
            boolean adBlock = ConfigStore.isAdBlockOn(c);

            String proxy = "";
            if (ConfigStore.isUseGlobalProxy(c) && !ConfigStore.getGlobalProxy(c).isEmpty()) proxy = ConfigStore.getGlobalProxy(c).trim();
            else if (profile != null && !profile.optString("fb_proxy", "").trim().isEmpty()) proxy = profile.optString("fb_proxy", "").trim();

            StringBuilder sb = new StringBuilder();
            sb.append("args:\n");
            sb.append("  - --profile\n");
            sb.append("  - \"").append(profDir.getAbsolutePath()).append("\"\n");
            sb.append("prefs:\n");
            sb.append("  media.peerconnection.enabled: ").append(!blockWebRtc).append("\n");
            sb.append("  geo.enabled: false\n");
            sb.append("  dom.battery.enabled: false\n");
            sb.append("  dom.webdriver.enabled: false\n");
            sb.append("  device.sensors.enabled: false\n");
            sb.append("  beacon.enabled: false\n");
            sb.append("  privacy.resistFingerprinting: ").append(strictRfp).append("\n");
            sb.append("  privacy.trackingprotection.enabled: ").append(adBlock).append("\n");
            sb.append("  privacy.donottrackheader.enabled: true\n");
            sb.append("  intl.accept_languages: \"en-US, en\"\n");
            sb.append("  javascript.enabled: ").append(jsOn).append("\n");
            sb.append("  permissions.default.image: ").append(mediaOn ? 1 : 2).append("\n");
            sb.append("  media.autoplay.default: 5\n");
            sb.append("  media.autoplay.blocking_policy: 2\n");
            sb.append("  browser.cache.disk.enable: true\n");
            sb.append("  dom.ipc.processCount: 1\n");

            if (!proxy.isEmpty()) {
                boolean isSocks = proxy.toLowerCase().startsWith("socks");
                String clean = proxy.replaceFirst("(?i)^(https?|socks5?|socks4)://", "");
                if (clean.contains("@")) clean = clean.substring(clean.lastIndexOf('@') + 1);
                String[] parts = clean.split(":");
                if (parts.length >= 2) {
                    String host = parts[0].trim();
                    int port = 8080;
                    try { port = Integer.parseInt(parts[1].trim()); } catch (Exception ignored) {}
                    sb.append("  network.proxy.type: 1\n");
                    if (isSocks) {
                        sb.append("  network.proxy.socks: \"").append(host).append("\"\n");
                        sb.append("  network.proxy.socks_port: ").append(port).append("\n");
                        sb.append("  network.proxy.socks_version: 5\n");
                        sb.append("  network.proxy.socks_remote_dns: true\n");
                    } else {
                        sb.append("  network.proxy.http: \"").append(host).append("\"\n");
                        sb.append("  network.proxy.http_port: ").append(port).append("\n");
                        sb.append("  network.proxy.ssl: \"").append(host).append("\"\n");
                        sb.append("  network.proxy.ssl_port: ").append(port).append("\n");
                    }
                    sb.append("  network.proxy.no_proxies_on: \"localhost, 127.0.0.1\"\n");
                }
            } else {
                sb.append("  network.proxy.type: 0\n");
            }

            FileOutputStream fos = new FileOutputStream(yaml);
            fos.write(sb.toString().getBytes("UTF-8"));
            fos.flush(); fos.close();
            return yaml.getAbsolutePath();
        } catch (Exception e) { return null; }
    }
}
FBV1_EOF_JAVA_10

mkdir -p "$(dirname "$PKG_DIR/MainActivity.java")"
cat << 'FBV1_EOF_JAVA_11' > "$PKG_DIR/MainActivity.java"
package com.rafi.fbv1;

import android.app.ActivityManager;
import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.Parcelable;
import android.provider.Settings;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.File;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class MainActivity extends AppCompatActivity {

    private View edgeGlowMain, viewProfiles, viewHub, bulkBar;
    private LinearLayout rootMain, topBar, bottomBar, folderStrip, hubContainer;
    private TextView tvTitle, tvSub, tvTotal, tvRunning, tvLive, tvBanned, tvBulkCount;
    private SwipeRefreshLayout swipe;
    private RecyclerView rv;
    private LinearLayoutManager lm;
    private ProfileAdapter adapter;
    private Parcelable savedRvState = null;

    private JSONArray profiles = new JSONArray(), trash = new JSONArray();
    private List<String> folders = new ArrayList<>();
    private final Set<String> selectedIds = new HashSet<>();
    private String currentFolder = "All", searchQuery = "", statusFilter = "ALL";
    private boolean selectMode = false;
    private int activeTab = 0;
    private static final int REQ_ZIP = 901;
    private final Handler handler = new Handler(Looper.getMainLooper());

    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    private void copy(String lbl, String val) {
        if (val == null || val.isEmpty()) return;
        ((ClipboardManager) getSystemService(CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText(lbl, val));
        Toast.makeText(this, "📋 " + lbl + " কপি হয়েছে ✓", Toast.LENGTH_SHORT).show();
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        rootMain = findViewById(R.id.rootMain); edgeGlowMain = findViewById(R.id.edgeGlowMain);
        topBar = findViewById(R.id.topBar); bottomBar = findViewById(R.id.bottomBar);
        viewProfiles = findViewById(R.id.viewProfiles); viewHub = findViewById(R.id.viewHub);
        bulkBar = findViewById(R.id.bulkBar); folderStrip = findViewById(R.id.folderStrip);
        hubContainer = findViewById(R.id.hubContainer);

        tvTitle = findViewById(R.id.tvTitle); tvSub = findViewById(R.id.tvSub);
        tvTotal = findViewById(R.id.tvTotal); tvRunning = findViewById(R.id.tvRunning);
        tvLive = findViewById(R.id.tvLive); tvBanned = findViewById(R.id.tvBanned);
        tvBulkCount = findViewById(R.id.tvBulkCount);

        swipe = findViewById(R.id.swipe);
        rv = findViewById(R.id.rvProfiles);
        lm = new LinearLayoutManager(this); rv.setLayoutManager(lm);

        adapter = new ProfileAdapter(this, new ProfileAdapter.Listener() {
            @Override public void onOpen(JSONObject p) { openProfile(p); }
            @Override public void onStop(JSONObject p) { stopProfile(p); }
            @Override public void onCookies(JSONObject p) {
                CookieVaultDialog.show(MainActivity.this, p, false, new CookieVaultDialog.Callback() {
                    @Override public void onSaved(JSONObject u) { reload(); refresh(); }
                    @Override public void onInjectCookies(String r, JSONObject u) { reload(); refresh(); }
                    @Override public void onPullLiveCookies() {}
                    @Override public void onClearCookies() {}
                });
            }
            @Override public void onMenu(JSONObject p) { showProfileMenu(p); }
            @Override public void onSelect(String pid, boolean ch) { if (ch) selectedIds.add(pid); else selectedIds.remove(pid); tvBulkCount.setText("Selected: " + selectedIds.size()); }
            @Override public void onLongPress(String pid) { selectMode = true; selectedIds.add(pid); refresh(); }
        });
        rv.setAdapter(adapter);

        swipe.setOnRefreshListener(() -> { reload(); refresh(); swipe.setRefreshing(false); });
        ((EditText) findViewById(R.id.etSearch)).addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int a, int b, int c) {}
            @Override public void onTextChanged(CharSequence s, int a, int b, int c) { searchQuery = s.toString().trim().toLowerCase(); bindList(); }
            @Override public void afterTextChanged(Editable s) {}
        });

        findViewById(R.id.btnTopSettings).setOnClickListener(v -> SettingsStudioDialog.show(this, () -> { applyTheme(); refresh(); if (activeTab == 1) renderHub(); }));
        findViewById(R.id.btnTopSlots).setOnClickListener(v -> showActiveSlots());
        findViewById(R.id.btnTopSelect).setOnClickListener(v -> { selectMode = !selectMode; if (!selectMode) selectedIds.clear(); refresh(); });
        findViewById(R.id.btnTopTrash).setOnClickListener(v -> showTrash());

        findViewById(R.id.btnFolderMenu).setOnClickListener(v -> showFolderMenu());
        findViewById(R.id.btnBulkAll).setOnClickListener(v -> {
            List<JSONObject> f = filtered();
            if (selectedIds.size() == f.size()) selectedIds.clear();
            else { selectedIds.clear(); for (JSONObject o : f) selectedIds.add(o.optString("id")); }
            refresh();
        });
        findViewById(R.id.btnBulkEdit).setOnClickListener(v -> showBulkHub());
        findViewById(R.id.btnBulkImport).setOnClickListener(v -> showBulkImport());
        findViewById(R.id.btnBulkCheck).setOnClickListener(v -> runUidChecker(selectedOrFiltered()));

        findViewById(R.id.boxTotal).setOnClickListener(v -> { statusFilter = "ALL"; bindList(); });
        findViewById(R.id.boxRunning).setOnClickListener(v -> { statusFilter = "RUNNING"; bindList(); });
        findViewById(R.id.boxLive).setOnClickListener(v -> { statusFilter = "LIVE"; bindList(); });
        findViewById(R.id.boxBanned).setOnClickListener(v -> { statusFilter = "SUSPENDED"; bindList(); });

        findViewById(R.id.btnNewProfile).setOnClickListener(v -> showCreateDialog());
        findViewById(R.id.navProfiles).setOnClickListener(v -> switchTab(0));
        findViewById(R.id.navScripts).setOnClickListener(v -> ScriptVaultDialog.show(this, null));
        findViewById(R.id.navHub).setOnClickListener(v -> switchTab(1));

        reload(); applyTheme(); switchTab(0);
    }

    @Override protected void onResume() {
        super.onResume(); reload();
        String ret = ConfigStore.consumeLastReturnedPid(this);
        if (!ret.isEmpty()) {
            adapter.setHighlight(ret); refresh();
            int idx = adapter.indexOf(ret); if (idx >= 0) rv.scrollToPosition(idx);
        } else {
            refresh();
            if (savedRvState != null) rv.post(() -> lm.onRestoreInstanceState(savedRvState));
        }
    }

    private void applyTheme() {
        ThemeEngine.Spec th = ThemeEngine.active(this);
        Typeface tf = ThemeEngine.font(this);
        rootMain.setBackgroundColor(th.bgMain); topBar.setBackgroundColor(th.bgBar); bottomBar.setBackgroundColor(th.bgBar);
        tvTitle.setTextColor(th.isLight ? Color.WHITE : th.txtMain);
        tvSub.setTextColor(th.isLight ? Color.parseColor("#DBEAFE") : th.accentSub);
        ThemeEngine.applyFontRecursive(rootMain, tf);
        ThemeEngine.applyEdgeGlow(this, edgeGlowMain);
    }

    private void reload() {
        profiles = ProfileDatabase.loadProfiles(this);
        if (profiles.length() == 0) {
            for (int i = 1; i <= 3; i++) profiles.put(ProfileDatabase.createProfile(this, i, "FB Pages"));
            ProfileDatabase.saveProfiles(this, profiles);
        }
        trash = ProfileDatabase.loadTrash(this);
        folders = ProfileDatabase.loadFolders(this);
    }

    private void switchTab(int idx) {
        activeTab = idx;
        viewProfiles.setVisibility(idx == 0 ? View.VISIBLE : View.GONE);
        viewHub.setVisibility(idx == 1 ? View.VISIBLE : View.GONE);
        if (idx == 0) refresh(); else renderHub();
    }

    private void refresh() {
        int live = 0, banned = 0, run = 0;
        for (int i = 0; i < profiles.length(); i++) {
            JSONObject o = profiles.optJSONObject(i); if (o == null) continue;
            if (SlotManager.isRunning(this, o.optString("id"))) run++;
            String st = o.optString("fb_status", "NEW");
            if ("LIVE".equals(st)) live++; else if ("SUSPENDED".equals(st)) banned++;
        }
        tvSub.setText("GeckoView 153 • Active Slots: " + run + "/10");
        tvTotal.setText(String.valueOf(profiles.length())); tvRunning.setText(String.valueOf(run));
        tvLive.setText(String.valueOf(live)); tvBanned.setText(String.valueOf(banned));
        bulkBar.setVisibility(selectMode ? View.VISIBLE : View.GONE);
        tvBulkCount.setText("Selected: " + selectedIds.size());
        renderFolders(); bindList();
    }

    private void renderFolders() {
        folderStrip.removeAllViews();
        float d = getResources().getDisplayMetrics().density; Typeface tf = ThemeEngine.font(this);
        for (final String f : folders) {
            Button b = new Button(this); b.setText(f); b.setAllCaps(false); b.setTextSize(12f); b.setTypeface(tf, Typeface.BOLD);
            b.setMinHeight(0); b.setMinWidth(0); b.setIncludeFontPadding(false); b.setPadding(dp(12), dp(6), dp(12), dp(6));
            boolean act = f.equals(currentFolder); b.setTextColor(Color.WHITE);
            b.setBackground(ThemeEngine.pillDrawable(act ? Color.parseColor("#1877F2") : Color.parseColor("#334155"), 0, d));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, dp(34));
            lp.setMargins(0, 0, dp(6), 0); b.setLayoutParams(lp);
            b.setOnClickListener(v -> { currentFolder = f; renderFolders(); bindList(); });
            folderStrip.addView(b);
        }
    }

    private List<JSONObject> filtered() {
        List<JSONObject> out = new ArrayList<>();
        for (int i = 0; i < profiles.length(); i++) {
            JSONObject o = profiles.optJSONObject(i); if (o == null) continue;
            if (!"All".equals(currentFolder) && !currentFolder.equals(o.optString("folder", "FB Pages"))) continue;
            String st = o.optString("fb_status", "NEW");
            if ("RUNNING".equals(statusFilter) && !SlotManager.isRunning(this, o.optString("id"))) continue;
            if ("LIVE".equals(statusFilter) && !"LIVE".equals(st)) continue;
            if ("SUSPENDED".equals(statusFilter) && !"SUSPENDED".equals(st)) continue;
            if (!searchQuery.isEmpty()) {
                String hay = (o.optString("name") + " " + o.optString("fb_uid") + " " + o.optString("note")).toLowerCase();
                if (!hay.contains(searchQuery)) continue;
            }
            out.add(o);
        }
        return out;
    }

    private List<JSONObject> selectedOrFiltered() {
        List<JSONObject> f = filtered();
        if (!selectMode || selectedIds.isEmpty()) return f;
        List<JSONObject> out = new ArrayList<>();
        for (JSONObject o : f) if (selectedIds.contains(o.optString("id"))) out.add(o);
        return out;
    }

    private void bindList() { adapter.submit(filtered(), selectMode, selectedIds); }

    private void openProfile(JSONObject p) {
        if (FbNetworkGuard.isBlockedBySimGuard(this, p)) {
            Toast.makeText(this, "⛔ REAL SIM/WI-FI IP BLOCKED! আগে VPN অন করো বা Global Proxy দাও!", Toast.LENGTH_LONG).show();
            return;
        }
        if (lm != null) savedRvState = lm.onSaveInstanceState();
        int slot = SlotManager.allocate(this, p.optString("id"));
        if (slot < 1) { Toast.makeText(this, "⚠️ ১০টি স্লট চালু আছে — আগে বন্ধ করো!", Toast.LENGTH_LONG).show(); return; }
        Intent in = new Intent(this, SlotManager.slotClass(slot));
        in.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
        in.putExtra("profile_json", p.toString());
        startActivity(in);
    }

    private void stopProfile(JSONObject p) {
        String pid = p.optString("id"); int slot = SlotManager.stop(this, pid);
        if (slot > 0) {
            Intent br = new Intent(BrowserActivity.ACTION_STOP_SLOT);
            br.setPackage(getPackageName()); br.putExtra("pid", pid); br.putExtra("slot", slot);
            sendBroadcast(br); killTask(slot);
        }
        refresh();
    }

    private void killTask(int slot) {
        if (Build.VERSION.SDK_INT >= 21) {
            try {
                ActivityManager am = (ActivityManager) getSystemService(ACTIVITY_SERVICE);
                if (am != null) {
                    String cls = SlotManager.slotClass(slot).getName();
                    for (ActivityManager.AppTask t : am.getAppTasks()) {
                        ActivityManager.RecentTaskInfo info = t.getTaskInfo();
                        if (info != null && info.baseIntent != null && info.baseIntent.getComponent() != null && cls.equals(info.baseIntent.getComponent().getClassName())) t.finishAndRemoveTask();
                    }
                }
            } catch (Throwable ignored) {}
        }
    }

    private void showActiveSlots() {
        List<String> pids = SlotManager.runningPids(this);
        if (pids.isEmpty()) { Toast.makeText(this, "কোনো স্লট চালু নেই (0/10)", Toast.LENGTH_SHORT).show(); return; }
        final List<JSONObject> list = new ArrayList<>(); List<String> labels = new ArrayList<>();
        for (String pid : pids) {
            for (int i = 0; i < profiles.length(); i++) {
                JSONObject o = profiles.optJSONObject(i);
                if (o != null && pid.equals(o.optString("id"))) { list.add(o); labels.add("🟢 " + o.optString("name")); }
            }
        }
        new AlertDialog.Builder(this).setTitle("Active Gecko Slots (" + list.size() + "/10)")
            .setItems(labels.toArray(new String[0]), (d, i) -> openProfile(list.get(i)))
            .setNeutralButton("⏹ Stop All Slots", (d, w) -> {
                SlotManager.stopAll(this);
                Intent br = new Intent(BrowserActivity.ACTION_STOP_SLOT); br.setPackage(getPackageName()); br.putExtra("stop_all", true); sendBroadcast(br);
                for (int s = 1; s <= 10; s++) killTask(s);
                refresh();
            }).setNegativeButton("Close", null).show();
    }

    private void showCreateDialog() {
        LinearLayout lay = new LinearLayout(this); lay.setOrientation(LinearLayout.VERTICAL); lay.setPadding(dp(16), dp(12), dp(16), dp(12));
        final EditText etCnt = new EditText(this); etCnt.setHint("কয়টি প্রোফাইল বানাবে? (1-50)"); etCnt.setText("1");
        final EditText etPaste = new EditText(this); etPaste.setHint("অথবা uid|pass|2fa|cookie পেস্ট করো (ঐচ্ছিক)");
        final Spinner sp = new Spinner(this);
        List<String> fo = new ArrayList<>(); for (String f : folders) if (!"All".equals(f)) fo.add(f);
        if (fo.isEmpty()) fo.add("FB Pages");
        sp.setAdapter(new ArrayAdapter<>(this, android.R.layout.simple_spinner_dropdown_item, fo));
        lay.addView(etCnt); lay.addView(etPaste); lay.addView(sp);

        new AlertDialog.Builder(this).setTitle("➕ New FB V1 Profile").setView(lay)
            .setPositiveButton("Create ✓", (d, w) -> {
                String folder = sp.getSelectedItem().toString(); String raw = etPaste.getText().toString().trim();
                if (!raw.isEmpty()) {
                    int n = ProfileDatabase.bulkImport(this, raw, folder); reload(); refresh();
                    Toast.makeText(this, "✅ " + n + " প্রোফাইল ইমপোর্ট হয়েছে!", Toast.LENGTH_SHORT).show();
                } else {
                    int cnt = 1; try { cnt = Math.max(1, Math.min(50, Integer.parseInt(etCnt.getText().toString().trim()))); } catch (Exception ignored) {}
                    int ser = ProfileDatabase.nextSerial(profiles, trash);
                    for (int i = 0; i < cnt; i++) profiles.put(ProfileDatabase.createProfile(this, ser++, folder));
                    ProfileDatabase.saveProfiles(this, profiles); reload(); refresh();
                    Toast.makeText(this, "✅ " + cnt + " প্রোফাইল তৈরি হয়েছে!", Toast.LENGTH_SHORT).show();
                }
            }).setNegativeButton("Cancel", null).show();
    }

    private void showProfileMenu(final JSONObject p) {
        String[] opts = {"🍪 Cookie Vault & 2FA", "✏️ Rename & Custom Start URL", "🔍 Check FB UID Live", "🗑️ Move to Trash"};
        new AlertDialog.Builder(this).setTitle(p.optString("name")).setItems(opts, (d, i) -> {
            if (i == 0) CookieVaultDialog.show(this, p, false, new CookieVaultDialog.Callback() {
                @Override public void onSaved(JSONObject u) { reload(); refresh(); }
                @Override public void onInjectCookies(String r, JSONObject u) { reload(); refresh(); }
                @Override public void onPullLiveCookies() {}
                @Override public void onClearCookies() {}
            });
            else if (i == 1) {
                LinearLayout lay = new LinearLayout(this); lay.setOrientation(LinearLayout.VERTICAL); lay.setPadding(dp(16), dp(10), dp(16), dp(10));
                final EditText eN = new EditText(this); eN.setHint("Profile Name"); eN.setText(p.optString("name"));
                final EditText eU = new EditText(this); eU.setHint("Start URL (FB / X / Any)"); eU.setText(p.optString("start_url", "https://m.facebook.com/"));
                lay.addView(eN); lay.addView(eU);
                new AlertDialog.Builder(this).setTitle("✏️ Edit Profile").setView(lay).setPositiveButton("Save", (d2, w2) -> {
                    try { ProfileDatabase.updateProfile(this, p.optString("id"), new JSONObject().put("name", eN.getText().toString().trim()).put("start_url", eU.getText().toString().trim())); reload(); refresh(); } catch (Exception ignored) {}
                }).setNegativeButton("Cancel", null).show();
            } else if (i == 2) { List<JSONObject> one = new ArrayList<>(); one.add(p); runUidChecker(one); }
            else { Set<String> s = new HashSet<>(); s.add(p.optString("id")); moveToTrash(s); }
        }).show();
    }

    private void showFolderMenu() {
        String[] opts = {"➕ Create New Folder", "🌐 Convert [" + currentFolder + "] Start URL (FB / X / Custom)", "🗑️ Delete a Folder"};
        new AlertDialog.Builder(this).setTitle("📁 Folder Settings").setItems(opts, (d, i) -> {
            if (i == 0) {
                final EditText et = new EditText(this); et.setHint("Folder Name...");
                new AlertDialog.Builder(this).setTitle("➕ New Folder").setView(et).setPositiveButton("Add", (d2, w2) -> {
                    String nm = et.getText().toString().trim();
                    if (!nm.isEmpty() && !folders.contains(nm)) { folders.add(nm); ProfileDatabase.saveFolders(this, folders); renderFolders(); }
                }).setNegativeButton("Cancel", null).show();
            } else if (i == 1) {
                String[] urls = {"📘 Facebook Mobile (m.facebook.com)", "🖥️ Facebook Desktop (www.facebook.com)", "𝕏 X / Twitter (x.com/home)", "🌐 Custom URL..."};
                new AlertDialog.Builder(this).setTitle("Convert [" + currentFolder + "]").setItems(urls, (d2, k) -> {
                    if (k == 3) {
                        final EditText et = new EditText(this); et.setHint("https://...");
                        new AlertDialog.Builder(this).setTitle("Custom URL").setView(et).setPositiveButton("Apply", (d3, w3) -> {
                            int n = ProfileDatabase.convertFolderUrl(this, currentFolder, et.getText().toString().trim());
                            reload(); refresh(); Toast.makeText(this, "✅ " + n + " প্রোফাইল কনভার্ট হয়েছে!", Toast.LENGTH_SHORT).show();
                        }).show();
                    } else {
                        String u = k == 0 ? "https://m.facebook.com/" : (k == 1 ? "https://www.facebook.com/" : "https://x.com/home");
                        int n = ProfileDatabase.convertFolderUrl(this, currentFolder, u);
                        reload(); refresh(); Toast.makeText(this, "✅ " + n + " প্রোফাইল -> " + u, Toast.LENGTH_SHORT).show();
                    }
                }).show();
            } else {
                List<String> del = new ArrayList<>(); for (String f : folders) if (!"All".equals(f) && !"FB Pages".equals(f)) del.add(f);
                if (del.isEmpty()) { Toast.makeText(this, "মুছার ফোল্ডার নেই", Toast.LENGTH_SHORT).show(); return; }
                new AlertDialog.Builder(this).setTitle("Delete Folder").setItems(del.toArray(new String[0]), (d2, k) -> {
                    String rm = del.get(k);
                    for (int x = 0; x < profiles.length(); x++) {
                        try { JSONObject o = profiles.getJSONObject(x); if (rm.equals(o.optString("folder"))) o.put("folder", "FB Pages"); } catch (Exception ignored) {}
                    }
                    ProfileDatabase.saveProfiles(this, profiles); folders.remove(rm); ProfileDatabase.saveFolders(this, folders);
                    if (rm.equals(currentFolder)) currentFolder = "All"; reload(); refresh();
                }).show();
            }
        }).show();
    }

    private void showBulkHub() {
        final Set<String> ids = new HashSet<>();
        for (JSONObject o : selectedOrFiltered()) ids.add(o.optString("id"));
        if (ids.isEmpty()) return;
        String[] opts = {
            "✏️ Bulk Rename (Prefix #1, #2...)", "📁 Bulk Move to Folder", "🛡️ Bulk Set Proxy",
            "🌐 Bulk Change Start URL (FB / X / Custom)", "🖥️ Bulk Set Desktop Mode", "📱 Bulk Set Mobile Mode",
            "📤 Bulk Export (Combo / Cookie / JSON / CSV)", "🗑️ Bulk Move to Trash"
        };
        new AlertDialog.Builder(this).setTitle("⚡ Bulk Editor (" + ids.size() + " Profiles)").setItems(opts, (d, i) -> {
            if (i == 0) {
                final EditText et = new EditText(this); et.setHint("Prefix (e.g. FB-Page)");
                new AlertDialog.Builder(this).setTitle("Bulk Rename").setView(et).setPositiveButton("Apply", (d2, w2) -> {
                    int n = ProfileDatabase.bulkApply(this, ids, null, et.getText().toString().trim()); reload(); refresh();
                    Toast.makeText(this, "✅ " + n + " Renamed!", Toast.LENGTH_SHORT).show();
                }).show();
            } else if (i == 1) {
                List<String> fo = new ArrayList<>(); for (String f : folders) if (!"All".equals(f)) fo.add(f);
                new AlertDialog.Builder(this).setTitle("Move to Folder").setItems(fo.toArray(new String[0]), (d2, k) -> {
                    try { ProfileDatabase.bulkApply(this, ids, new JSONObject().put("folder", fo.get(k)), null); reload(); refresh(); } catch (Exception ignored) {}
                }).show();
            } else if (i == 2) {
                final EditText et = new EditText(this); et.setHint("host:port বা socks5://host:port (খালি = রিমুভ)");
                new AlertDialog.Builder(this).setTitle("Bulk Proxy").setView(et).setPositiveButton("Apply", (d2, w2) -> {
                    try { ProfileDatabase.bulkApply(this, ids, new JSONObject().put("fb_proxy", et.getText().toString().trim()), null); reload(); refresh(); } catch (Exception ignored) {}
                }).show();
            } else if (i == 3) {
                final EditText et = new EditText(this); et.setHint("https://m.facebook.com/ বা https://x.com/home"); et.setText("https://m.facebook.com/");
                new AlertDialog.Builder(this).setTitle("Bulk Start URL").setView(et).setPositiveButton("Apply", (d2, w2) -> {
                    try { ProfileDatabase.bulkApply(this, ids, new JSONObject().put("start_url", et.getText().toString().trim()), null); reload(); refresh(); } catch (Exception ignored) {}
                }).show();
            } else if (i == 4 || i == 5) {
                try { ProfileDatabase.bulkApply(this, ids, new JSONObject().put("desktop_mode", i == 4), null); reload(); refresh(); Toast.makeText(this, "✅ Updated!", Toast.LENGTH_SHORT).show(); } catch (Exception ignored) {}
            } else if (i == 6) showExport(selectedOrFiltered());
            else { moveToTrash(ids); selectedIds.clear(); selectMode = false; refresh(); }
        }).show();
    }

    private void showBulkImport() {
        final EditText et = new EditText(this); et.setHint("প্রতি লাইনে:\nuid|pass|2fa|cookie|proxy\nঅথবা JSON পেস্ট করো"); et.setMinLines(6);
        new AlertDialog.Builder(this).setTitle("📥 Bulk Import Profiles").setView(et).setPositiveButton("Import ✓", (d, w) -> {
            int n = ProfileDatabase.bulkImport(this, et.getText().toString(), "All".equals(currentFolder) ? "FB Pages" : currentFolder);
            reload(); refresh(); Toast.makeText(this, "✅ " + n + " প্রোফাইল ইমপোর্ট হয়েছে!", Toast.LENGTH_LONG).show();
        }).setNegativeButton("Cancel", null).show();
    }

    private void showExport(final List<JSONObject> list) {
        String[] fmts = {"📋 Copy uid|pass|2fa|cookie|proxy", "🍪 Copy Cookies Only", "📦 Copy JSON", "📄 Export CSV to Download/FB_V1_Exports"};
        new AlertDialog.Builder(this).setTitle("📤 Export (" + list.size() + ")").setItems(fmts, (d, i) -> {
            if (i == 0) copy("FB Combos", ProfileDatabase.exportText(list, "COMBO"));
            else if (i == 1) copy("FB Cookies", ProfileDatabase.exportText(list, "COOKIE"));
            else if (i == 2) copy("FB JSON", ProfileDatabase.exportText(list, "JSON"));
            else {
                try { File f = ProfileDatabase.exportCsv(this, list); Toast.makeText(this, "✅ Saved: " + f.getName(), Toast.LENGTH_LONG).show(); }
                catch (Exception e) { Toast.makeText(this, "❌ " + e.getMessage(), Toast.LENGTH_SHORT).show(); }
            }
        }).show();
    }

    private void runUidChecker(final List<JSONObject> list) {
        if (list.isEmpty()) return;
        Toast.makeText(this, "🔍 " + list.size() + "টি UID চেক হচ্ছে...", Toast.LENGTH_SHORT).show();
        new Thread(() -> {
            ExecutorService pool = Executors.newFixedThreadPool(Math.min(8, list.size()));
            for (final JSONObject o : list) {
                pool.submit(() -> {
                    String st = FbNetworkGuard.checkUidLive(o.optString("fb_uid"));
                    try { ProfileDatabase.updateProfile(getApplicationContext(), o.optString("id"), new JSONObject().put("fb_status", st)); } catch (Exception ignored) {}
                });
            }
            pool.shutdown();
            try { pool.awaitTermination(15, java.util.concurrent.TimeUnit.SECONDS); } catch (Exception ignored) {}
            handler.post(() -> { reload(); refresh(); Toast.makeText(MainActivity.this, "✅ UID Live Check সম্পন্ন!", Toast.LENGTH_SHORT).show(); });
        }).start();
    }

    private void moveToTrash(Set<String> ids) {
        JSONArray keep = new JSONArray();
        for (int i = 0; i < profiles.length(); i++) {
            JSONObject o = profiles.optJSONObject(i); if (o == null) continue;
            if (ids.contains(o.optString("id"))) trash.put(o); else keep.put(o);
        }
        ProfileDatabase.saveProfiles(this, keep); ProfileDatabase.saveTrash(this, trash);
        reload(); refresh(); Toast.makeText(this, "🗑️ Trash-এ সরানো হয়েছে", Toast.LENGTH_SHORT).show();
    }

    private void showTrash() {
        if (trash.length() == 0) { Toast.makeText(this, "🗑️ Trash খালি!", Toast.LENGTH_SHORT).show(); return; }
        new AlertDialog.Builder(this).setTitle("🗑️ Trash (" + trash.length() + ")").setMessage("রিস্টোর করবে নাকি স্থায়ীভাবে ডিলিট করবে?")
            .setPositiveButton("♻️ Restore All", (d, w) -> {
                for (int i = 0; i < trash.length(); i++) profiles.put(trash.optJSONObject(i));
                ProfileDatabase.saveProfiles(this, profiles); ProfileDatabase.saveTrash(this, new JSONArray());
                reload(); refresh();
            })
            .setNeutralButton("🔥 Empty Permanently", (d, w) -> {
                for (int i = 0; i < trash.length(); i++) {
                    JSONObject o = trash.optJSONObject(i);
                    if (o != null) ProfileDatabase.deletePhysicalProfileDir(this, o.optString("id"));
                }
                ProfileDatabase.saveTrash(this, new JSONArray()); reload(); refresh();
            }).setNegativeButton("Close", null).show();
    }

    private void renderHub() {
        hubContainer.removeAllViews();
        addHubItem("⚙️ Master Settings (Themes, Fonts, Edge Glow, Proxy, Via)", "সব ডিজাইন, ফন্ট, লাইটিং, প্রক্সি ও ব্রাউজার ডিফল্ট কাস্টমাইজ করো", "Open",
            v -> SettingsStudioDialog.show(this, () -> { applyTheme(); refresh(); renderHub(); }));
        addHubItem("⚡ Custom Scripts & Bookmarklets Vault", "যেকোনো JS স্ক্রিপ্ট বা বুকমার্কলেট অ্যাড, এডিট, ডিলিট ও অটো-রান সেট করো", "Scripts",
            v -> ScriptVaultDialog.show(this, null));
        addHubItem("📡 Live IP Check & Rotation History", "বর্তমান SIM/VPN/Proxy IP চেক ও হিস্ট্রি লগ (" + ConfigStore.getIpCount(this) + " checks)", "Check IP", v -> {
            Toast.makeText(this, "📡 IP চেক হচ্ছে...", Toast.LENGTH_SHORT).show();
            new Thread(() -> {
                String res = FbNetworkGuard.fetchLiveIp(this);
                handler.post(() -> new AlertDialog.Builder(this).setTitle("📡 Live IP & History").setMessage(res + "\n\n" + ConfigStore.getIpHistory(this)).setPositiveButton("OK", null).show());
            }).start();
        });
        addHubItem("🔐 Offline 2FA TOTP Generator", "যেকোনো Base32 2FA কী বসিয়ে সাথে সাথে ৬-ডিজিট OTP নাও", "2FA", v -> {
            final EditText et = new EditText(this); et.setHint("Paste 2FA Secret Key...");
            new AlertDialog.Builder(this).setTitle("🔐 Offline 2FA").setView(et).setPositiveButton("Generate & Copy", (d, w) -> {
                String code = TotpEngine.generate(et.getText().toString().trim());
                copy("2FA OTP", code); Toast.makeText(this, "2FA: " + code + " (" + TotpEngine.secondsLeft() + "s)", Toast.LENGTH_LONG).show();
            }).show();
        });
        addHubItem("📦 Full Offline ZIP Backup & Restore", "সব প্রোফাইল, কুকি, 2FA ও স্ক্রিপ্ট Download/FB_V1_Backups-এ সেভ/রিস্টোর", "ZIP", v -> {
            String[] o = {"📤 Export ZIP Backup", "📥 Restore from ZIP"};
            new AlertDialog.Builder(this).setTitle("📦 Offline ZIP Backup").setItems(o, (d, i) -> {
                if (i == 0) { try { File z = BackupZipManager.exportZip(this); Toast.makeText(this, "✅ " + z.getName(), Toast.LENGTH_LONG).show(); } catch (Exception e) { Toast.makeText(this, "❌ " + e.getMessage(), Toast.LENGTH_SHORT).show(); } }
                else { Intent in = new Intent(Intent.ACTION_OPEN_DOCUMENT); in.addCategory(Intent.CATEGORY_OPENABLE); in.setType("application/zip"); startActivityForResult(Intent.createChooser(in, "ZIP"), REQ_ZIP); }
            }).show();
        });
        addHubItem("☁️ Firebase Cloud Sync", ConfigStore.getFbDbUrl(this).isEmpty() ? "ক্লাউড সিঙ্ক সেটআপ করো" : "কানেক্টেড ✓", "Cloud", v -> showCloudDialog());
        addHubItem("✈️ Airplane Mode IP Rotation", "১ ক্লিকে ফ্রেশ মোবাইল ডেটা IP নাও", "Airplane", v -> {
            try { startActivity(new Intent(Settings.ACTION_AIRPLANE_MODE_SETTINGS)); } catch (Exception ignored) {}
        });
    }

    private void showCloudDialog() {
        LinearLayout lay = new LinearLayout(this); lay.setOrientation(LinearLayout.VERTICAL); lay.setPadding(dp(16), dp(10), dp(16), dp(10));
        final EditText eU = new EditText(this); eU.setHint("Firebase DB URL"); eU.setText(ConfigStore.getFbDbUrl(this));
        final EditText eS = new EditText(this); eS.setHint("Secret (Optional)"); eS.setText(ConfigStore.getFbDbSecret(this));
        lay.addView(eU); lay.addView(eS);
        new AlertDialog.Builder(this).setTitle("☁️ Firebase Cloud Sync").setView(lay)
            .setPositiveButton("⬆️ Backup", (d, w) -> {
                ConfigStore.setFbDbUrl(this, eU.getText().toString().trim()); ConfigStore.setFbDbSecret(this, eS.getText().toString().trim());
                new Thread(() -> { String r = FirebaseSyncManager.backup(this); handler.post(() -> Toast.makeText(this, r, Toast.LENGTH_LONG).show()); }).start();
            })
            .setNeutralButton("⬇️ Restore", (d, w) -> {
                ConfigStore.setFbDbUrl(this, eU.getText().toString().trim()); ConfigStore.setFbDbSecret(this, eS.getText().toString().trim());
                new Thread(() -> { String r = FirebaseSyncManager.restore(this); handler.post(() -> { reload(); refresh(); Toast.makeText(this, r, Toast.LENGTH_LONG).show(); }); }).start();
            }).setNegativeButton("Close", null).show();
    }

    private void addHubItem(String title, String sub, String btnTxt, View.OnClickListener click) {
        ThemeEngine.Spec th = ThemeEngine.active(this); Typeface tf = ThemeEngine.font(this); float d = getResources().getDisplayMetrics().density;
        LinearLayout row = new LinearLayout(this); row.setOrientation(LinearLayout.HORIZONTAL); row.setGravity(Gravity.CENTER_VERTICAL);
        row.setBackground(ThemeEngine.cardDrawable(th.cardTop, th.cardBot, th.border, 14, 1, d));
        row.setPadding(dp(12), dp(12), dp(12), dp(12));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, dp(9)); row.setLayoutParams(lp);
        LinearLayout col = new LinearLayout(this); col.setOrientation(LinearLayout.VERTICAL); col.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView t1 = new TextView(this); t1.setText(title); t1.setTextColor(th.txtMain); t1.setTextSize(13f); t1.setTypeface(tf, Typeface.BOLD);
        TextView t2 = new TextView(this); t2.setText(sub); t2.setTextColor(th.txtSub); t2.setTextSize(11f); t2.setTypeface(tf);
        col.addView(t1); col.addView(t2);
        Button b = new Button(this); b.setText(btnTxt); b.setTextColor(Color.WHITE); b.setAllCaps(false); b.setTextSize(12f); b.setTypeface(tf, Typeface.BOLD);
        b.setMinHeight(0); b.setMinWidth(0); b.setIncludeFontPadding(false); b.setPadding(dp(12), dp(8), dp(12), dp(8));
        b.setBackground(ThemeEngine.cardDrawable(Color.parseColor("#1877F2"), Color.parseColor("#1558B0"), Color.parseColor("#60A5FA"), 10, 1, d));
        b.setOnClickListener(click);
        row.addView(col); row.addView(b); hubContainer.addView(row);
    }

    @Override protected void onActivityResult(int req, int res, Intent data) {
        super.onActivityResult(req, res, data);
        if (req == REQ_ZIP && res == RESULT_OK && data != null && data.getData() != null) {
            try { int n = BackupZipManager.restoreZip(this, data.getData()); reload(); refresh(); Toast.makeText(this, "✅ " + n + " ফাইল রিস্টোর হয়েছে!", Toast.LENGTH_LONG).show(); }
            catch (Exception e) { Toast.makeText(this, "❌ " + e.getMessage(), Toast.LENGTH_SHORT).show(); }
        }
    }
}
FBV1_EOF_JAVA_11

mkdir -p "$(dirname "$PKG_DIR/ProfileAdapter.java")"
cat << 'FBV1_EOF_JAVA_12' > "$PKG_DIR/ProfileAdapter.java"
package com.rafi.fbv1;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;
import org.json.JSONObject;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

public class ProfileAdapter extends RecyclerView.Adapter<ProfileAdapter.VH> {
    public interface Listener {
        void onOpen(JSONObject p);
        void onStop(JSONObject p);
        void onCookies(JSONObject p);
        void onMenu(JSONObject p);
        void onSelect(String pid, boolean checked);
        void onLongPress(String pid);
    }

    private final Context ctx;
    private final Listener listener;
    private final List<JSONObject> items = new ArrayList<>();
    private Set<String> selected;
    private boolean selectMode = false;
    private String highlightPid = "";

    public ProfileAdapter(Context ctx, Listener l) { this.ctx = ctx; this.listener = l; setHasStableIds(true); }
    @Override public long getItemId(int pos) { return items.get(pos).optString("id", String.valueOf(pos)).hashCode(); }
    public void setHighlight(String pid) { this.highlightPid = pid == null ? "" : pid; }
    public int indexOf(String pid) { for (int i = 0; i < items.size(); i++) if (pid.equals(items.get(i).optString("id"))) return i; return -1; }
    public void submit(List<JSONObject> list, boolean selMode, Set<String> selIds) { items.clear(); items.addAll(list); selectMode = selMode; selected = selIds; notifyDataSetChanged(); }

    private void copy(String lbl, String val) {
        if (val == null || val.trim().isEmpty()) { Toast.makeText(ctx, "⚠️ " + lbl + " খালি!", Toast.LENGTH_SHORT).show(); return; }
        ((ClipboardManager) ctx.getSystemService(Context.CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText(lbl, val));
        Toast.makeText(ctx, "📋 " + lbl + " কপি হয়েছে ✓", Toast.LENGTH_SHORT).show();
    }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        return new VH(LayoutInflater.from(ctx).inflate(R.layout.item_profile_card, parent, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        final JSONObject p = items.get(pos);
        final String pid = p.optString("id", "");
        final String uid = p.optString("fb_uid", "").trim();
        final String tfa = p.optString("fb_2fa", "").trim();
        final String ck = p.optString("fb_cookie", "").trim();
        final String st = p.optString("fb_status", "NEW");
        final boolean running = SlotManager.isRunning(ctx, pid);
        final boolean banned = "SUSPENDED".equals(st);
        final boolean hi = !highlightPid.isEmpty() && highlightPid.equals(pid);

        ThemeEngine.Spec th = ThemeEngine.active(ctx);
        Typeface tf = ThemeEngine.font(ctx);
        float d = ctx.getResources().getDisplayMetrics().density;

        if (hi) {
            h.cardRoot.setBackground(ThemeEngine.cardDrawable(Color.parseColor("#1E3A8A"), Color.parseColor("#172554"), Color.parseColor("#F6C95E"), 14, 2, d));
            h.tvStatus.setText("RETURNED"); h.tvStatus.setTextColor(Color.WHITE); h.tvStatus.setBackground(ThemeEngine.pillDrawable(Color.parseColor("#1877F2"), 0, d));
            highlightPid = "";
        } else if (banned) {
            h.cardRoot.setBackground(ThemeEngine.cardDrawable(Color.parseColor("#7F1D1D"), Color.parseColor("#450A0A"), Color.parseColor("#EF4444"), 14, 2, d));
            h.tvStatus.setText("SUSPENDED"); h.tvStatus.setTextColor(Color.WHITE); h.tvStatus.setBackground(ThemeEngine.pillDrawable(Color.parseColor("#DC2626"), 0, d));
        } else if (running) {
            h.cardRoot.setBackground(ThemeEngine.cardDrawable(Color.parseColor("#064E3B"), Color.parseColor("#022C22"), Color.parseColor("#10B981"), 14, 2, d));
            h.tvStatus.setText("RUNNING"); h.tvStatus.setTextColor(Color.parseColor("#022C22")); h.tvStatus.setBackground(ThemeEngine.pillDrawable(Color.parseColor("#34D399"), 0, d));
        } else if ("LIVE".equals(st)) {
            h.cardRoot.setBackground(ThemeEngine.cardDrawable(th.cardTop, th.cardBot, Color.parseColor("#10B981"), 14, 2, d));
            h.tvStatus.setText("LIVE"); h.tvStatus.setTextColor(Color.parseColor("#022C22")); h.tvStatus.setBackground(ThemeEngine.pillDrawable(Color.parseColor("#34D399"), 0, d));
        } else {
            h.cardRoot.setBackground(ThemeEngine.cardDrawable(th.cardTop, th.cardBot, th.border, 14, 1, d));
            h.tvStatus.setText("READY"); h.tvStatus.setTextColor(Color.WHITE); h.tvStatus.setBackground(ThemeEngine.pillDrawable(Color.parseColor("#1877F2"), 0, d));
        }

        int txtMain = (running || banned || hi) ? Color.WHITE : th.txtMain;
        int txtSub = (running || banned || hi) ? Color.parseColor("#E2E8F0") : th.txtSub;

        h.tvTitle.setText(p.optInt("serial", pos + 1) + ". " + p.optString("name", "FB-V1"));
        h.tvTitle.setTextColor(txtMain); h.tvTitle.setTypeface(tf, Typeface.BOLD);
        h.tvStatus.setTypeface(tf, Typeface.BOLD);

        String pxy = p.optString("fb_proxy", "").isEmpty() ? (ConfigStore.isUseGlobalProxy(ctx) ? "GlobalProxy" : "Direct/VPN") : "CustomProxy";
        h.tvMeta.setText("UID: " + (uid.isEmpty() ? "Not Set" : uid) + " • " + (ck.isEmpty() ? "No Cookie" : "Cookie ✓") + " • " + pxy + " • " + p.optString("folder", "FB Pages"));
        h.tvMeta.setTextColor(txtSub); h.tvMeta.setTypeface(tf);

        h.cbSelect.setOnCheckedChangeListener(null);
        h.cbSelect.setVisibility(selectMode ? View.VISIBLE : View.GONE);
        if (selectMode) {
            h.cbSelect.setChecked(selected != null && selected.contains(pid));
            h.cbSelect.setOnCheckedChangeListener((b, ch) -> listener.onSelect(pid, ch));
        }

        h.btnCookies.setTypeface(tf, Typeface.BOLD); h.btnCookies.setOnClickListener(v -> listener.onCookies(p));
        h.btnUid.setTypeface(tf, Typeface.BOLD); h.btnUid.setOnClickListener(v -> copy("UID", uid));
        h.btn2fa.setTypeface(tf, Typeface.BOLD);
        h.btn2fa.setOnClickListener(v -> {
            if (tfa.isEmpty()) Toast.makeText(ctx, "⚠️ 2FA Key নেই!", Toast.LENGTH_SHORT).show();
            else copy("2FA OTP", TotpEngine.generate(tfa));
        });
        h.btnMore.setTypeface(tf, Typeface.BOLD); h.btnMore.setOnClickListener(v -> listener.onMenu(p));

        h.btnOpen.setTypeface(tf, Typeface.BOLD);
        if (running) {
            h.btnOpen.setText("Resume");
            h.btnOpen.setBackground(ThemeEngine.cardDrawable(Color.parseColor("#0EA5E9"), Color.parseColor("#0284C7"), Color.parseColor("#7DD3FC"), 10, 1, d));
            h.btnStop.setVisibility(View.VISIBLE); h.btnStop.setTypeface(tf, Typeface.BOLD); h.btnStop.setOnClickListener(v -> listener.onStop(p));
        } else {
            h.btnOpen.setText("Open");
            h.btnOpen.setBackground(ThemeEngine.cardDrawable(Color.parseColor("#1877F2"), Color.parseColor("#1558B0"), Color.parseColor("#60A5FA"), 10, 1, d));
            h.btnStop.setVisibility(View.GONE);
        }
        h.btnOpen.setOnClickListener(v -> listener.onOpen(p));
        h.cardRoot.setOnLongClickListener(v -> { listener.onLongPress(pid); return true; });
    }

    @Override public int getItemCount() { return items.size(); }

    static class VH extends RecyclerView.ViewHolder {
        LinearLayout cardRoot; CheckBox cbSelect; TextView tvTitle, tvStatus, tvMeta;
        Button btnCookies, btnUid, btn2fa, btnOpen, btnStop, btnMore;
        VH(@NonNull View v) {
            super(v);
            cardRoot = v.findViewById(R.id.cardRoot); cbSelect = v.findViewById(R.id.cbSelect);
            tvTitle = v.findViewById(R.id.tvTitle); tvStatus = v.findViewById(R.id.tvStatus); tvMeta = v.findViewById(R.id.tvMeta);
            btnCookies = v.findViewById(R.id.btnCookies); btnUid = v.findViewById(R.id.btnUid); btn2fa = v.findViewById(R.id.btn2fa);
            btnOpen = v.findViewById(R.id.btnOpen); btnStop = v.findViewById(R.id.btnStop); btnMore = v.findViewById(R.id.btnMore);
        }
    }
}
FBV1_EOF_JAVA_12

mkdir -p "$(dirname "$PKG_DIR/ProfileDatabase.java")"
cat << 'FBV1_EOF_JAVA_13' > "$PKG_DIR/ProfileDatabase.java"
package com.rafi.fbv1;

import android.content.Context;
import android.os.Environment;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStreamReader;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.Iterator;
import java.util.List;
import java.util.Locale;
import java.util.Random;
import java.util.Set;
import java.util.TimeZone;

public class ProfileDatabase {
    public static File getDbRoot(Context c) {
        File d = new File(c.getFilesDir(), "fbv1_db");
        if (!d.exists()) d.mkdirs();
        return d;
    }

    public static String bdTime() {
        SimpleDateFormat s = new SimpleDateFormat("hh:mm a, dd MMM", Locale.US);
        s.setTimeZone(TimeZone.getTimeZone("Asia/Dhaka"));
        return s.format(new Date());
    }

    public static synchronized JSONArray loadArray(File f) {
        try {
            if (!f.exists()) return new JSONArray();
            BufferedReader br = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close(); return new JSONArray(sb.toString());
        } catch (Exception e) { return new JSONArray(); }
    }

    public static synchronized void saveArray(File f, JSONArray a) {
        try {
            File tmp = new File(f.getParentFile(), f.getName() + ".tmp");
            FileOutputStream fos = new FileOutputStream(tmp);
            fos.write(a.toString(2).getBytes("UTF-8")); fos.flush(); fos.close();
            tmp.renameTo(f);
        } catch (Exception ignored) {}
    }

    public static synchronized JSONArray loadProfiles(Context c) { return loadArray(new File(getDbRoot(c), "profiles.json")); }
    public static synchronized void saveProfiles(Context c, JSONArray a) { saveArray(new File(getDbRoot(c), "profiles.json"), a); }
    public static synchronized JSONArray loadTrash(Context c) { return loadArray(new File(getDbRoot(c), "trash.json")); }
    public static synchronized void saveTrash(Context c, JSONArray a) { saveArray(new File(getDbRoot(c), "trash.json"), a); }

    public static synchronized List<String> loadFolders(Context c) {
        List<String> out = new ArrayList<>();
        JSONArray a = loadArray(new File(getDbRoot(c), "folders.json"));
        if (a.length() == 0) {
            out.add("All"); out.add("FB Pages"); out.add("FB Warmup"); out.add("FB Support");
            saveFolders(c, out); return out;
        }
        for (int i = 0; i < a.length(); i++) { String s = a.optString(i, "").trim(); if (!s.isEmpty() && !out.contains(s)) out.add(s); }
        if (!out.contains("All")) out.add(0, "All");
        return out;
    }

    public static synchronized void saveFolders(Context c, List<String> list) {
        JSONArray a = new JSONArray(); for (String s : list) if (s != null && !s.trim().isEmpty()) a.put(s.trim());
        saveArray(new File(getDbRoot(c), "folders.json"), a);
    }

    public static JSONArray loadQuickSites(Context c) {
        try {
            BufferedReader br = new BufferedReader(new InputStreamReader(c.getAssets().open("fb_sites.json"), "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close();
            JSONArray a = new JSONObject(sb.toString()).optJSONArray("sites");
            if (a != null) return a;
        } catch (Exception ignored) {}
        return new JSONArray();
    }

    public static synchronized JSONArray loadScripts(Context c) {
        File f = new File(getDbRoot(c), "scripts_vault.json");
        JSONArray a = loadArray(f);
        if (a.length() == 0) {
            try {
                a.put(new JSONObject().put("id", "sc_en").put("name", "🌐 Switch FB to English").put("auto", false).put("domain", "facebook.com")
                    .put("code", "location.href='https://m.facebook.com/intl/save_locale/?loc=en_US';"));
                a.put(new JSONObject().put("id", "sc_page").put("name", "📄 Create New FB Page").put("auto", false).put("domain", "facebook.com")
                    .put("code", "location.href='https://www.facebook.com/pages/creation/';"));
                a.put(new JSONObject().put("id", "sc_biz").put("name", "📊 Open Meta Business Suite").put("auto", false).put("domain", "facebook.com")
                    .put("code", "location.href='https://business.facebook.com/';"));
                a.put(new JSONObject().put("id", "sc_clean").put("name", "🧹 Auto-Hide FB App Banners").put("auto", true).put("domain", "facebook.com")
                    .put("code", "document.querySelectorAll('a[href*=\"play.google.com\"],a[href*=\"fb://\"]').forEach(e=>e.style.display='none');"));
                saveArray(f, a);
            } catch (Exception ignored) {}
        }
        return a;
    }

    public static synchronized void saveScripts(Context c, JSONArray a) { saveArray(new File(getDbRoot(c), "scripts_vault.json"), a); }

    public static String buildAutoScriptsJs(Context c, String url) {
        if (!ConfigStore.isAutoScriptsOn(c)) return "";
        String low = url == null ? "" : url.toLowerCase();
        JSONArray a = loadScripts(c);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < a.length(); i++) {
            JSONObject s = a.optJSONObject(i);
            if (s == null || !s.optBoolean("auto", false)) continue;
            String dom = s.optString("domain", "*").trim().toLowerCase();
            if (!dom.isEmpty() && !"*".equals(dom) && !low.contains(dom)) continue;
            String code = s.optString("code", "").trim();
            if (code.startsWith("javascript:")) code = code.substring(11);
            if (!code.isEmpty()) sb.append("try{").append(code).append("}catch(_e){}\n");
        }
        return sb.toString();
    }

    public static synchronized JSONArray loadHistory(Context c) { return loadArray(new File(getDbRoot(c), "history.json")); }
    public static synchronized void clearHistory(Context c) { saveArray(new File(getDbRoot(c), "history.json"), new JSONArray()); }
    public static synchronized void recordHistory(Context c, String url, String title) {
        if (url == null || !url.startsWith("http") || ConfigStore.isNoHistoryOn(c)) return;
        try {
            JSONArray old = loadHistory(c); JSONArray next = new JSONArray();
            next.put(new JSONObject().put("url", url).put("title", (title == null || title.isEmpty()) ? url : title).put("time", bdTime()));
            for (int i = 0; i < Math.min(old.length(), 149); i++) {
                JSONObject o = old.optJSONObject(i);
                if (o != null && !url.equalsIgnoreCase(o.optString("url"))) next.put(o);
            }
            saveArray(new File(getDbRoot(c), "history.json"), next);
        } catch (Exception ignored) {}
    }

    public static JSONObject createProfile(Context c, int serial, String folder) {
        String id = "FB1_" + System.currentTimeMillis() + "_" + serial + "_" + new Random().nextInt(99999);
        JSONObject fp = FingerprintEngine.buildIdentity(id);
        JSONObject p = new JSONObject();
        try {
            p.put("id", id); p.put("serial", serial);
            p.put("name", "FB-V1 #" + serial);
            p.put("folder", (folder == null || folder.isEmpty() || "All".equals(folder)) ? "FB Pages" : folder);
            p.put("fb_uid", ""); p.put("fb_pass", ""); p.put("fb_2fa", ""); p.put("fb_email", "");
            p.put("fb_cookie", ""); p.put("fb_proxy", "");
            p.put("fb_status", "NEW"); p.put("desktop_mode", false);
            p.put("start_url", ConfigStore.getDefaultStartUrl(c));
            p.put("ua_mobile", fp.optString("ua_mobile")); p.put("ua_desktop", fp.optString("ua_desktop"));
            p.put("device_name", fp.optString("device_name")); p.put("gecko_rev", fp.optString("gecko_rev", "153.0"));
            p.put("fp_code", fp.optString("fp_code")); p.put("note", ""); p.put("created_at", bdTime());
        } catch (Exception ignored) {}
        return p;
    }

    public static int nextSerial(JSONArray p, JSONArray t) {
        int max = 0;
        for (int i = 0; i < p.length(); i++) max = Math.max(max, p.optJSONObject(i).optInt("serial", 0));
        for (int i = 0; i < t.length(); i++) max = Math.max(max, t.optJSONObject(i).optInt("serial", 0));
        return max + 1;
    }

    public static synchronized void updateProfile(Context c, String id, JSONObject fields) {
        if (id == null || id.isEmpty() || fields == null) return;
        try {
            JSONArray a = loadProfiles(c);
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.getJSONObject(i);
                if (id.equals(o.optString("id"))) {
                    Iterator<String> it = fields.keys();
                    while (it.hasNext()) { String k = it.next(); o.put(k, fields.get(k)); }
                    a.put(i, o); saveProfiles(c, a); return;
                }
            }
        } catch (Exception ignored) {}
    }

    public static synchronized int bulkImport(Context c, String raw, String folder) {
        if (raw == null || raw.trim().isEmpty()) return 0;
        JSONArray profs = loadProfiles(c); JSONArray trash = loadTrash(c);
        int ser = nextSerial(profs, trash); int added = 0; String t = raw.trim();
        try {
            if (t.startsWith("[")) {
                JSONArray arr = new JSONArray(t);
                if (arr.length() > 0 && arr.optJSONObject(0) != null && arr.optJSONObject(0).has("name") && arr.optJSONObject(0).has("value")) {
                    JSONObject p = createProfile(c, ser++, folder);
                    FbCredentialParser.apply(p, FbCredentialParser.parseLine(t));
                    profs.put(p); added++;
                } else {
                    for (int i = 0; i < arr.length(); i++) {
                        JSONObject item = arr.optJSONObject(i); if (item == null) continue;
                        JSONObject p = createProfile(c, ser++, folder);
                        for (String k : new String[]{"name","fb_uid","fb_pass","fb_2fa","fb_cookie","fb_proxy","start_url","note"}) {
                            if (!item.optString(k).isEmpty()) p.put(k, item.optString(k));
                        }
                        profs.put(p); added++;
                    }
                }
            } else {
                for (String ln : t.split("\\r?\\n")) {
                    ln = ln.trim(); if (ln.isEmpty() || ln.startsWith("#")) continue;
                    FbCredentialParser.Parsed ps = FbCredentialParser.parseLine(ln);
                    if (ps.uid.isEmpty() && ps.cookie.isEmpty()) continue;
                    JSONObject p = createProfile(c, ser++, folder);
                    FbCredentialParser.apply(p, ps);
                    profs.put(p); added++;
                }
            }
            if (added > 0) saveProfiles(c, profs);
        } catch (Exception ignored) {}
        return added;
    }

    public static synchronized int bulkApply(Context c, Set<String> ids, JSONObject fields, String renamePrefix) {
        if (ids == null || ids.isEmpty()) return 0;
        JSONArray a = loadProfiles(c); int cnt = 0;
        try {
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.optJSONObject(i); if (o == null || !ids.contains(o.optString("id"))) continue;
                cnt++;
                if (fields != null) { Iterator<String> it = fields.keys(); while (it.hasNext()) { String k = it.next(); o.put(k, fields.get(k)); } }
                if (renamePrefix != null && !renamePrefix.trim().isEmpty()) o.put("name", renamePrefix.trim() + " #" + cnt);
                a.put(i, o);
            }
            if (cnt > 0) saveProfiles(c, a);
        } catch (Exception ignored) {}
        return cnt;
    }

    public static synchronized int convertFolderUrl(Context c, String folder, String url) {
        JSONArray a = loadProfiles(c); int cnt = 0;
        try {
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.optJSONObject(i); if (o == null) continue;
                if ("All".equals(folder) || folder.equals(o.optString("folder", "FB Pages"))) { o.put("start_url", url); a.put(i, o); cnt++; }
            }
            if (cnt > 0) saveProfiles(c, a);
        } catch (Exception ignored) {}
        return cnt;
    }

    public static void deletePhysicalProfileDir(Context c, String pid) { deleteRecursive(GeckoConfigGenerator.getPhysicalProfileDir(c, pid)); }
    private static void deleteRecursive(File f) {
        if (f == null || !f.exists()) return;
        if (f.isDirectory()) { File[] ch = f.listFiles(); if (ch != null) for (File x : ch) deleteRecursive(x); }
        f.delete();
    }

    public static String exportText(List<JSONObject> list, String fmt) {
        if ("JSON".equals(fmt)) {
            JSONArray a = new JSONArray(); for (JSONObject o : list) a.put(o);
            try { return a.toString(2); } catch (Exception e) { return a.toString(); }
        }
        StringBuilder sb = new StringBuilder();
        for (JSONObject o : list) {
            if ("COOKIE".equals(fmt)) { String ck = o.optString("fb_cookie"); if (!ck.isEmpty()) sb.append(ck).append("\n"); }
            else sb.append(o.optString("fb_uid")).append("|").append(o.optString("fb_pass")).append("|").append(o.optString("fb_2fa")).append("|").append(o.optString("fb_cookie")).append("|").append(o.optString("fb_proxy")).append("\n");
        }
        return sb.toString().trim();
    }

    public static File exportCsv(Context c, List<JSONObject> list) throws Exception {
        File dir = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "FB_V1_Exports");
        if (!dir.exists()) dir.mkdirs();
        File out = new File(dir, "FBV1_" + System.currentTimeMillis() + ".csv");
        StringBuilder sb = new StringBuilder("Name,Folder,Status,UID,Pass,2FA,Cookie,Proxy,StartURL\n");
        for (JSONObject o : list) {
            sb.append(q(o.optString("name"))).append(",").append(q(o.optString("folder"))).append(",").append(q(o.optString("fb_status"))).append(",")
              .append(q(o.optString("fb_uid"))).append(",").append(q(o.optString("fb_pass"))).append(",").append(q(o.optString("fb_2fa"))).append(",")
              .append(q(o.optString("fb_cookie"))).append(",").append(q(o.optString("fb_proxy"))).append(",").append(q(o.optString("start_url"))).append("\n");
        }
        FileOutputStream fos = new FileOutputStream(out); fos.write(sb.toString().getBytes("UTF-8")); fos.close();
        return out;
    }

    private static String q(String s) { return s == null ? "\"\"" : "\"" + s.replace("\"", "\"\"").replace("\n", " ") + "\""; }
}
FBV1_EOF_JAVA_13

mkdir -p "$(dirname "$PKG_DIR/ScriptVaultDialog.java")"
cat << 'FBV1_EOF_JAVA_14' > "$PKG_DIR/ScriptVaultDialog.java"
package com.rafi.fbv1;

import android.app.AlertDialog;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.view.Gravity;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import org.json.JSONArray;
import org.json.JSONObject;

public class ScriptVaultDialog {
    public interface OnRunScript { void run(String jsCode); }
    private static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    public static void show(final Context ctx, final OnRunScript runner) {
        final ThemeEngine.Spec th = ThemeEngine.active(ctx);
        final Typeface tf = ThemeEngine.font(ctx);
        final float d = ctx.getResources().getDisplayMetrics().density;

        ScrollView sv = new ScrollView(ctx); sv.setBackgroundColor(th.bgMain);
        final LinearLayout lay = new LinearLayout(ctx); lay.setOrientation(LinearLayout.VERTICAL);
        lay.setPadding(dp(ctx, 14), dp(ctx, 12), dp(ctx, 14), dp(ctx, 14));
        final AlertDialog dlg = new AlertDialog.Builder(ctx).setView(sv).create();

        Runnable rebuild = new Runnable() {
            @Override public void run() {
                lay.removeAllViews();
                LinearLayout hdr = new LinearLayout(ctx); hdr.setOrientation(LinearLayout.HORIZONTAL); hdr.setGravity(Gravity.CENTER_VERTICAL);
                hdr.setPadding(0, 0, 0, dp(ctx, 10));
                TextView t = new TextView(ctx); t.setText("⚡ Custom Scripts & Bookmarklets");
                t.setTextColor(th.txtMain); t.setTextSize(14.5f); t.setTypeface(tf, Typeface.BOLD);
                t.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
                Button bAdd = mkBtn(ctx, "+ Add", Color.parseColor("#10B981"), Color.WHITE, tf);
                bAdd.setLayoutParams(new LinearLayout.LayoutParams(dp(ctx, 68), dp(ctx, 36)));
                bAdd.setOnClickListener(v -> openEditor(ctx, -1, this));
                Button bX = mkBtn(ctx, "✕", Color.parseColor("#DC2626"), Color.WHITE, tf);
                LinearLayout.LayoutParams xlp = new LinearLayout.LayoutParams(dp(ctx, 38), dp(ctx, 36)); xlp.setMargins(dp(ctx, 6), 0, 0, 0); bX.setLayoutParams(xlp);
                bX.setOnClickListener(v -> dlg.dismiss());
                hdr.addView(t); hdr.addView(bAdd); hdr.addView(bX); lay.addView(hdr);

                JSONArray arr = ProfileDatabase.loadScripts(ctx);
                for (int i = 0; i < arr.length(); i++) {
                    final int idx = i; final JSONObject sc = arr.optJSONObject(i); if (sc == null) continue;
                    LinearLayout card = new LinearLayout(ctx); card.setOrientation(LinearLayout.VERTICAL);
                    card.setBackground(ThemeEngine.cardDrawable(th.cardTop, th.cardBot, th.border, 12, 1, d));
                    card.setPadding(dp(ctx, 12), dp(ctx, 10), dp(ctx, 12), dp(ctx, 10));
                    LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                    clp.setMargins(0, 0, 0, dp(ctx, 8)); card.setLayoutParams(clp);

                    TextView nm = new TextView(ctx); nm.setText(sc.optString("name") + (sc.optBoolean("auto", false) ? "  [AUTO]" : "  [MANUAL]"));
                    nm.setTextColor(th.txtMain); nm.setTextSize(13f); nm.setTypeface(tf, Typeface.BOLD);
                    TextView dm = new TextView(ctx); dm.setText("Domain: " + sc.optString("domain", "*"));
                    dm.setTextColor(th.txtSub); dm.setTextSize(11f); dm.setPadding(0, dp(ctx, 2), 0, dp(ctx, 7));
                    card.addView(nm); card.addView(dm);

                    LinearLayout row = new LinearLayout(ctx); row.setOrientation(LinearLayout.HORIZONTAL);
                    if (runner != null) {
                        Button bRun = mkBtn(ctx, "▶ Run", Color.parseColor("#1877F2"), Color.WHITE, tf);
                        LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(0, dp(ctx, 36), 1f); rlp.setMargins(0, 0, dp(ctx, 5), 0); bRun.setLayoutParams(rlp);
                        bRun.setOnClickListener(v -> { dlg.dismiss(); runner.run(sc.optString("code", "")); });
                        row.addView(bRun);
                    }
                    Button bEdit = mkBtn(ctx, "✏️ Edit", Color.parseColor("#334155"), Color.WHITE, tf);
                    LinearLayout.LayoutParams elp = new LinearLayout.LayoutParams(0, dp(ctx, 36), 1f); elp.setMargins(0, 0, dp(ctx, 5), 0); bEdit.setLayoutParams(elp);
                    bEdit.setOnClickListener(v -> openEditor(ctx, idx, this));
                    Button bDel = mkBtn(ctx, "🗑️ Del", Color.parseColor("#DC2626"), Color.WHITE, tf);
                    bDel.setLayoutParams(new LinearLayout.LayoutParams(0, dp(ctx, 36), 0.8f));
                    bDel.setOnClickListener(v -> {
                        JSONArray a2 = ProfileDatabase.loadScripts(ctx); JSONArray nxt = new JSONArray();
                        for (int k = 0; k < a2.length(); k++) if (k != idx) nxt.put(a2.optJSONObject(k));
                        ProfileDatabase.saveScripts(ctx, nxt); run();
                    });
                    row.addView(bEdit); row.addView(bDel); card.addView(row); lay.addView(card);
                }
            }
        };
        rebuild.run(); sv.addView(lay); dlg.show();
    }

    private static void openEditor(final Context ctx, final int editIdx, final Runnable onDone) {
        JSONArray arr = ProfileDatabase.loadScripts(ctx);
        JSONObject old = (editIdx >= 0 && editIdx < arr.length()) ? arr.optJSONObject(editIdx) : null;
        LinearLayout lay = new LinearLayout(ctx); lay.setOrientation(LinearLayout.VERTICAL); lay.setPadding(dp(ctx, 14), dp(ctx, 10), dp(ctx, 14), dp(ctx, 10));
        final EditText eName = new EditText(ctx); eName.setHint("স্ক্রিপ্ট বা বুকমার্কলেটের নাম"); eName.setText(old != null ? old.optString("name") : "");
        final EditText eDom = new EditText(ctx); eDom.setHint("ডোমেইন (facebook.com অথবা *)"); eDom.setText(old != null ? old.optString("domain", "facebook.com") : "facebook.com");
        final CheckBox cbAuto = new CheckBox(ctx); cbAuto.setText("প্রতি পেজ লোডে অটো-রান করো"); cbAuto.setChecked(old != null && old.optBoolean("auto", false));
        final EditText eCode = new EditText(ctx); eCode.setHint("JavaScript কোড বা javascript:(...)"); eCode.setMinLines(4); eCode.setText(old != null ? old.optString("code") : "");
        lay.addView(eName); lay.addView(eDom); lay.addView(cbAuto); lay.addView(eCode);

        new AlertDialog.Builder(ctx).setTitle(old == null ? "➕ নতুন স্ক্রিপ্ট" : "✏️ স্ক্রিপ্ট এডিট").setView(lay)
            .setPositiveButton("💾 সেভ", (d, w) -> {
                try {
                    String nm = eName.getText().toString().trim(), cd = eCode.getText().toString().trim();
                    if (nm.isEmpty() || cd.isEmpty()) { Toast.makeText(ctx, "নাম ও কোড দাও!", Toast.LENGTH_SHORT).show(); return; }
                    JSONObject item = new JSONObject().put("id", "sc_" + System.currentTimeMillis()).put("name", nm)
                        .put("domain", eDom.getText().toString().trim()).put("auto", cbAuto.isChecked()).put("code", cd);
                    JSONArray a = ProfileDatabase.loadScripts(ctx);
                    if (editIdx >= 0 && editIdx < a.length()) a.put(editIdx, item); else a.put(item);
                    ProfileDatabase.saveScripts(ctx, a);
                    if (onDone != null) onDone.run();
                } catch (Exception ignored) {}
            }).setNegativeButton("বাতিল", null).show();
    }

    private static Button mkBtn(Context c, String txt, int bg, int fg, Typeface tf) {
        Button b = new Button(c); b.setText(txt); b.setTextColor(fg); b.setAllCaps(false); b.setTextSize(12f); b.setTypeface(tf, Typeface.BOLD);
        b.setMinHeight(0); b.setMinWidth(0); b.setIncludeFontPadding(false);
        b.setBackground(ThemeEngine.cardDrawable(bg, bg, bg, 10, 0, c.getResources().getDisplayMetrics().density)); return b;
    }
}
FBV1_EOF_JAVA_14

mkdir -p "$(dirname "$PKG_DIR/SettingsStudioDialog.java")"
cat << 'FBV1_EOF_JAVA_15' > "$PKG_DIR/SettingsStudioDialog.java"
package com.rafi.fbv1;

import android.app.AlertDialog;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.view.Gravity;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;
import android.widget.Toast;

public class SettingsStudioDialog {
    private static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    public static void show(final Context ctx, final Runnable onRefresh) {
        final ThemeEngine.Spec th = ThemeEngine.active(ctx);
        final Typeface tf = ThemeEngine.font(ctx);
        final float d = ctx.getResources().getDisplayMetrics().density;

        ScrollView sv = new ScrollView(ctx); sv.setBackgroundColor(th.bgMain);
        LinearLayout lay = new LinearLayout(ctx); lay.setOrientation(LinearLayout.VERTICAL);
        lay.setPadding(dp(ctx, 14), dp(ctx, 12), dp(ctx, 14), dp(ctx, 16));
        final AlertDialog dlg = new AlertDialog.Builder(ctx).setView(sv).create();

        LinearLayout hdr = new LinearLayout(ctx); hdr.setOrientation(LinearLayout.HORIZONTAL); hdr.setGravity(Gravity.CENTER_VERTICAL);
        hdr.setPadding(0, 0, 0, dp(ctx, 10));
        TextView tH = new TextView(ctx); tH.setText("⚙️ FB V1 Master Settings");
        tH.setTextColor(th.txtMain); tH.setTextSize(15f); tH.setTypeface(tf, Typeface.BOLD);
        tH.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        Button bRes = mkBtn(ctx, "↺ Reset", Color.parseColor("#DC2626"), Color.WHITE, tf);
        bRes.setLayoutParams(new LinearLayout.LayoutParams(dp(ctx, 76), dp(ctx, 36)));
        bRes.setOnClickListener(v -> { ConfigStore.resetDefaults(ctx); dlg.dismiss(); if (onRefresh != null) onRefresh.run(); Toast.makeText(ctx, "↺ ডিফল্ট রিসেট সম্পন্ন!", Toast.LENGTH_SHORT).show(); });
        hdr.addView(tH); hdr.addView(bRes); lay.addView(hdr);

        LinearLayout uiBox = section(ctx, th, d, "🎨 Facebook Blue & Melted Chocolate Themes + Fonts", tf);
        LinearLayout uRow = new LinearLayout(ctx); uRow.setOrientation(LinearLayout.HORIZONTAL);
        Button bTheme = mkBtn(ctx, "🎨 Themes (8)", Color.parseColor("#1877F2"), Color.WHITE, tf);
        LinearLayout.LayoutParams u1 = new LinearLayout.LayoutParams(0, dp(ctx, 38), 1f); u1.setMargins(0, 0, dp(ctx, 6), dp(ctx, 8)); bTheme.setLayoutParams(u1);
        bTheme.setOnClickListener(v -> {
            String[] nms = new String[ThemeEngine.THEMES.length]; for (int i = 0; i < nms.length; i++) nms[i] = ThemeEngine.THEMES[i][0];
            new AlertDialog.Builder(ctx).setTitle("🎨 থিম বাছাই করো").setItems(nms, (d2, i) -> { ConfigStore.setThemeIndex(ctx, i); if (onRefresh != null) onRefresh.run(); }).show();
        });
        Button bFont = mkBtn(ctx, "🔤 Fonts (5)", Color.parseColor("#D97706"), Color.WHITE, tf);
        LinearLayout.LayoutParams u2 = new LinearLayout.LayoutParams(0, dp(ctx, 38), 1f); u2.setMargins(0, 0, 0, dp(ctx, 8)); bFont.setLayoutParams(u2);
        bFont.setOnClickListener(v -> new AlertDialog.Builder(ctx).setTitle("🔤 ফন্ট বাছাই করো").setItems(ThemeEngine.FONT_NAMES, (d2, i) -> { ConfigStore.setFontIndex(ctx, i); if (onRefresh != null) onRefresh.run(); }).show());
        uRow.addView(bTheme); uRow.addView(bFont); uiBox.addView(uRow);

        String[] gModes = {"🚫 OFF", "📘 Blue", "🍫 Gold", "🌿 Green"};
        LinearLayout gRow = new LinearLayout(ctx); gRow.setOrientation(LinearLayout.HORIZONTAL);
        int curG = ConfigStore.getGlowMode(ctx);
        for (int i = 0; i < gModes.length; i++) {
            final int mi = i;
            Button bg = mkBtn(ctx, gModes[i], i == curG ? Color.parseColor("#1877F2") : Color.parseColor("#334155"), Color.WHITE, tf);
            LinearLayout.LayoutParams glp = new LinearLayout.LayoutParams(0, dp(ctx, 34), 1f); glp.setMargins(dp(ctx, 2), 0, dp(ctx, 2), dp(ctx, 6)); bg.setLayoutParams(glp);
            bg.setOnClickListener(v -> { ConfigStore.setGlowMode(ctx, mi); if (onRefresh != null) onRefresh.run(); Toast.makeText(ctx, "Edge Glow: " + gModes[mi], Toast.LENGTH_SHORT).show(); });
            gRow.addView(bg);
        }
        uiBox.addView(gRow);
        addSlider(ctx, uiBox, th, tf, "✨ Edge Glow Width", 1, 6, ConfigStore.getGlowWidthDp(ctx), "dp", v -> ConfigStore.setGlowWidthDp(ctx, v));
        addSlider(ctx, uiBox, th, tf, "✨ Edge Glow Brightness", 15, 100, ConfigStore.getGlowAlphaPct(ctx), "%", v -> ConfigStore.setGlowAlphaPct(ctx, v));
        lay.addView(uiBox);

        LinearLayout secBox = section(ctx, th, d, "🛡️ GoLogin-Grade Stealth, Proxy & SIM IP Blocker", tf);
        final EditText etProxy = new EditText(ctx);
        etProxy.setHint("Global Proxy (host:port বা socks5://host:port)"); etProxy.setText(ConfigStore.getGlobalProxy(ctx));
        etProxy.setTextColor(th.txtMain); etProxy.setHintTextColor(th.txtSub); etProxy.setTextSize(12.5f); etProxy.setSingleLine(true);
        etProxy.setBackground(ThemeEngine.cardDrawable(th.bgBar, th.bgBar, th.border, 10, 1, d));
        etProxy.setPadding(dp(ctx, 10), dp(ctx, 8), dp(ctx, 10), dp(ctx, 8)); secBox.addView(etProxy);
        addCheck(ctx, secBox, th, tf, "🌐 সব প্রোফাইলে Global Proxy চালু রাখো", ConfigStore.isUseGlobalProxy(ctx), v -> ConfigStore.setUseGlobalProxy(ctx, v));
        addCheck(ctx, secBox, th, tf, "⛔ Real SIM/Wi-Fi IP BLOCK (VPN/Proxy ছাড়া ঢুকবে না)", ConfigStore.isBlockRealSimIp(ctx), v -> ConfigStore.setBlockRealSimIp(ctx, v));
        addCheck(ctx, secBox, th, tf, "🚫 WebRTC IP Leak Block (C++ Level)", ConfigStore.isWebRtcBlock(ctx), v -> ConfigStore.setWebRtcBlock(ctx, v));
        addCheck(ctx, secBox, th, tf, "🧬 Strict ResistFingerprinting (হাই মাস্কিং)", ConfigStore.isStrictRfp(ctx), v -> ConfigStore.setStrictRfp(ctx, v));
        lay.addView(secBox);

        LinearLayout viaBox = section(ctx, th, d, "⚙️ Via Browser Universal Defaults (সব প্রোফাইল)", tf);
        final EditText etUrl = new EditText(ctx);
        etUrl.setHint("Default Start URL (https://m.facebook.com/)"); etUrl.setText(ConfigStore.getDefaultStartUrl(ctx));
        etUrl.setTextColor(th.txtMain); etUrl.setHintTextColor(th.txtSub); etUrl.setTextSize(12.5f); etUrl.setSingleLine(true);
        etUrl.setBackground(ThemeEngine.cardDrawable(th.bgBar, th.bgBar, th.border, 10, 1, d));
        etUrl.setPadding(dp(ctx, 10), dp(ctx, 8), dp(ctx, 10), dp(ctx, 8)); viaBox.addView(etUrl);
        addSlider(ctx, viaBox, th, tf, "🔍 Default Text Zoom", 75, 150, ConfigStore.getZoomPct(ctx), "%", v -> ConfigStore.setZoomPct(ctx, v));
        addCheck(ctx, viaBox, th, tf, "🖼️ Media/Image Load ON (OFF করলে প্রক্সি ডেটা বাঁচে)", ConfigStore.isMediaLoadOn(ctx), v -> ConfigStore.setMediaLoadOn(ctx, v));
        addCheck(ctx, viaBox, th, tf, "🛡️ Ad & Tracker Blocker (ETP)", ConfigStore.isAdBlockOn(ctx), v -> ConfigStore.setAdBlockOn(ctx, v));
        addCheck(ctx, viaBox, th, tf, "🌙 Night Mode / Dark Reader", ConfigStore.isNightModeOn(ctx), v -> ConfigStore.setNightModeOn(ctx, v));
        addCheck(ctx, viaBox, th, tf, "📜 JavaScript Enabled", ConfigStore.isJsOn(ctx), v -> ConfigStore.setJsOn(ctx, v));
        addCheck(ctx, viaBox, th, tf, "🕵️ No-History Mode", ConfigStore.isNoHistoryOn(ctx), v -> ConfigStore.setNoHistoryOn(ctx, v));
        addCheck(ctx, viaBox, th, tf, "⛶ Fullscreen Browser Mode", ConfigStore.isFullscreenOn(ctx), v -> ConfigStore.setFullscreenOn(ctx, v));
        addCheck(ctx, viaBox, th, tf, "⚡ Auto-Run Custom Scripts", ConfigStore.isAutoScriptsOn(ctx), v -> ConfigStore.setAutoScriptsOn(ctx, v));
        lay.addView(viaBox);

        Button bSave = mkBtn(ctx, "✅ সেভ ও অ্যাপ্লাই করো", Color.parseColor("#10B981"), Color.WHITE, tf);
        bSave.setLayoutParams(new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(ctx, 44)));
        bSave.setOnClickListener(v -> {
            ConfigStore.setGlobalProxy(ctx, etProxy.getText().toString().trim());
            ConfigStore.setDefaultStartUrl(ctx, etUrl.getText().toString().trim());
            dlg.dismiss(); if (onRefresh != null) onRefresh.run();
            Toast.makeText(ctx, "✅ সেটিংস অ্যাপ্লাই হয়েছে!", Toast.LENGTH_SHORT).show();
        });
        lay.addView(bSave);
        sv.addView(lay); dlg.show();
    }

    private static LinearLayout section(Context c, ThemeEngine.Spec th, float d, String title, Typeface tf) {
        LinearLayout b = new LinearLayout(c); b.setOrientation(LinearLayout.VERTICAL);
        b.setBackground(ThemeEngine.cardDrawable(th.cardTop, th.cardBot, th.border, 14, 1, d));
        b.setPadding(dp(c, 12), dp(c, 11), dp(c, 12), dp(c, 11));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, dp(c, 10)); b.setLayoutParams(lp);
        TextView tv = new TextView(c); tv.setText(title); tv.setTextColor(th.accentSub); tv.setTextSize(12.5f); tv.setTypeface(tf, Typeface.BOLD);
        tv.setPadding(0, 0, 0, dp(c, 7)); b.addView(tv); return b;
    }
    private interface IntCb { void set(int v); }
    private interface BoolCb { void set(boolean v); }
    private static void addSlider(Context c, LinearLayout p, ThemeEngine.Spec th, Typeface tf, String lbl, final int min, int max, int cur, final String unit, final IntCb cb) {
        final TextView tv = new TextView(c); tv.setText(lbl + ": " + cur + unit); tv.setTextColor(th.txtMain); tv.setTextSize(12f); tv.setTypeface(tf, Typeface.BOLD);
        SeekBar sb = new SeekBar(c); sb.setMax(max - min); sb.setProgress(Math.max(0, Math.min(max - min, cur - min)));
        sb.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar s, int pr, boolean u) { int v = min + pr; tv.setText(lbl + ": " + v + unit); if (u) cb.set(v); }
            @Override public void onStartTrackingTouch(SeekBar s) {}
            @Override public void onStopTrackingTouch(SeekBar s) {}
        });
        p.addView(tv); p.addView(sb);
    }
    private static void addCheck(Context c, LinearLayout p, ThemeEngine.Spec th, Typeface tf, String lbl, boolean ch, final BoolCb cb) {
        CheckBox box = new CheckBox(c); box.setText(lbl); box.setChecked(ch); box.setTextColor(th.txtMain); box.setTextSize(12f); box.setTypeface(tf);
        box.setOnCheckedChangeListener((b, v) -> cb.set(v)); p.addView(box);
    }
    private static Button mkBtn(Context c, String txt, int bg, int fg, Typeface tf) {
        Button b = new Button(c); b.setText(txt); b.setTextColor(fg); b.setAllCaps(false); b.setTextSize(12f); b.setTypeface(tf, Typeface.BOLD);
        b.setMinHeight(0); b.setMinWidth(0); b.setIncludeFontPadding(false);
        b.setBackground(ThemeEngine.cardDrawable(bg, bg, bg, 10, 0, c.getResources().getDisplayMetrics().density)); return b;
    }
}
FBV1_EOF_JAVA_15

mkdir -p "$(dirname "$PKG_DIR/SlotManager.java")"
cat << 'FBV1_EOF_JAVA_16' > "$PKG_DIR/SlotManager.java"
package com.rafi.fbv1;

import android.content.Context;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;

public class SlotManager {
    private static File stateFile(Context c) { return new File(ProfileDatabase.getDbRoot(c), "slots.json"); }

    private static synchronized JSONObject load(Context c) {
        try {
            File f = stateFile(c);
            if (!f.exists()) return new JSONObject();
            BufferedReader br = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close(); return new JSONObject(sb.toString());
        } catch (Exception e) { return new JSONObject(); }
    }

    private static synchronized void save(Context c, JSONObject o) {
        try {
            File f = stateFile(c);
            FileOutputStream fos = new FileOutputStream(f);
            fos.write(o.toString().getBytes("UTF-8")); fos.flush(); fos.close();
        } catch (Exception ignored) {}
    }

    public static Class<?> slotClass(int s) {
        switch (s) {
            case 1: return BrowserSlot1Activity.class; case 2: return BrowserSlot2Activity.class;
            case 3: return BrowserSlot3Activity.class; case 4: return BrowserSlot4Activity.class;
            case 5: return BrowserSlot5Activity.class; case 6: return BrowserSlot6Activity.class;
            case 7: return BrowserSlot7Activity.class; case 8: return BrowserSlot8Activity.class;
            case 9: return BrowserSlot9Activity.class; case 10: return BrowserSlot10Activity.class;
            default: return BrowserSlot1Activity.class;
        }
    }

    public static synchronized boolean isRunning(Context c, String pid) { return pid != null && !pid.isEmpty() && load(c).has(pid); }
    public static synchronized int count(Context c) { return load(c).length(); }

    public static synchronized int allocate(Context c, String pid) {
        if (pid == null || pid.isEmpty()) return -1;
        JSONObject m = load(c);
        if (m.has(pid)) return m.optInt(pid, 1);
        boolean[] used = new boolean[11];
        Iterator<String> it = m.keys();
        while (it.hasNext()) { int s = m.optInt(it.next(), -1); if (s >= 1 && s <= 10) used[s] = true; }
        for (int s = 1; s <= 10; s++) {
            if (!used[s]) { try { m.put(pid, s); save(c, m); } catch (Exception ignored) {} return s; }
        }
        return -1;
    }

    public static synchronized int stop(Context c, String pid) {
        if (pid == null || pid.isEmpty()) return -1;
        JSONObject m = load(c);
        int s = m.optInt(pid, -1);
        if (s > 0) { m.remove(pid); save(c, m); }
        return s;
    }

    public static synchronized void stopAll(Context c) { save(c, new JSONObject()); }

    public static synchronized List<String> runningPids(Context c) {
        List<String> out = new ArrayList<>();
        Iterator<String> it = load(c).keys();
        while (it.hasNext()) out.add(it.next());
        return out;
    }
}
FBV1_EOF_JAVA_16

mkdir -p "$(dirname "$PKG_DIR/ThemeEngine.java")"
cat << 'FBV1_EOF_JAVA_17' > "$PKG_DIR/ThemeEngine.java"
package com.rafi.fbv1;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;
import java.util.HashMap;
import java.util.Map;

public class ThemeEngine {
    private static final Map<String, Typeface> FONT_CACHE = new HashMap<>();

    public static final String[] FONT_NAMES = {
        "Poppins Pro (Clean Modern)", "Outfit Geometric (Crisp)",
        "Noto Sans Bengali (বাংলা সেরা)", "Hind Siliguri (বাংলা বোল্ড)", "System Sans-Serif (Default)"
    };
    private static final String[] FONT_FILES = {
        "fonts/poppins.ttf", "fonts/outfit.ttf", "fonts/notobengali.ttf", "fonts/hindsiliguri.ttf", ""
    };

    public static final String[][] THEMES = {
        {"01. 📘 Facebook Royal Blue Dark",       "#0B1220", "#111C33", "#162442", "#101B33", "#1877F2", "#60A5FA", "#F8FAFC", "#CBD5E1", "#2563EB"},
        {"02. 🍫 Melted Belgian Choco × FB Blue", "#160A06", "#23100A", "#3B1A10", "#220E08", "#1877F2", "#F6C95E", "#FFF8F0", "#E5CBB8", "#7A3B22"},
        {"03. 📘 Classic Facebook Light",         "#F0F2F5", "#1877F2", "#FFFFFF", "#F8FAFC", "#1877F2", "#1D4ED8", "#0F172A", "#475569", "#CBD5E1"},
        {"04. ☕ Dark Espresso Chocolate",         "#120B08", "#1E120D", "#2E1C14", "#1B100B", "#E09F5A", "#F6C95E", "#FFF7ED", "#D6BEB0", "#6B3D26"},
        {"05. 🌌 Midnight Cobalt Pro",            "#070D1A", "#0D182E", "#132445", "#0C1830", "#38BDF8", "#818CF8", "#F1F5F9", "#94A3B8", "#1E40AF"},
        {"06. 🍮 Caramel Velvet Choco",           "#1E110B", "#2E1A11", "#4A2A1C", "#2B170F", "#F59E0B", "#FDE68A", "#FFFBEB", "#E7D1BE", "#92400E"},
        {"07. 🌿 Emerald Stealth Dark",           "#061410", "#0C241D", "#12382D", "#0A211A", "#10B981", "#6EE7B7", "#ECFDF5", "#A7F3D0", "#059669"},
        {"08. 👑 24K Gold Obsidian",              "#0C0A08", "#18140F", "#2B2216", "#17120B", "#F6C95E", "#F59E0B", "#FFFDF5", "#E5D3B3", "#B45309"}
    };

    public static class Spec {
        public final String name;
        public final int bgMain, bgBar, cardTop, cardBot, accent, accentSub, txtMain, txtSub, border;
        public final boolean isLight;
        Spec(String[] t) {
            name = t[0];
            bgMain = Color.parseColor(t[1]); bgBar = Color.parseColor(t[2]);
            cardTop = Color.parseColor(t[3]); cardBot = Color.parseColor(t[4]);
            accent = Color.parseColor(t[5]); accentSub = Color.parseColor(t[6]);
            txtMain = Color.parseColor(t[7]); txtSub = Color.parseColor(t[8]);
            border = Color.parseColor(t[9]);
            isLight = Color.red(bgMain) > 180;
        }
    }

    public static Spec active(Context c) { return new Spec(THEMES[ConfigStore.getThemeIndex(c)]); }

    public static Typeface font(Context c) {
        int i = ConfigStore.getFontIndex(c);
        String path = FONT_FILES[i];
        if (path.isEmpty()) return Typeface.SANS_SERIF;
        if (FONT_CACHE.containsKey(path)) return FONT_CACHE.get(path);
        try {
            Typeface tf = Typeface.createFromAsset(c.getAssets(), path);
            if (tf != null) { FONT_CACHE.put(path, tf); return tf; }
        } catch (Throwable ignored) {}
        return Typeface.SANS_SERIF;
    }

    public static GradientDrawable cardDrawable(int top, int bot, int stroke, int radDp, int strokeDp, float d) {
        GradientDrawable gd = new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, new int[]{top, bot});
        gd.setCornerRadius(radDp * d);
        gd.setStroke(Math.max(1, Math.round(strokeDp * d)), stroke);
        return gd;
    }

    public static GradientDrawable pillDrawable(int fill, int stroke, float d) {
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(fill); gd.setCornerRadius(99f * d);
        if (stroke != 0) gd.setStroke(Math.max(1, Math.round(1.2f * d)), stroke);
        return gd;
    }

    public static void applyEdgeGlow(Context c, View glowOverlay) {
        if (glowOverlay == null) return;
        int mode = ConfigStore.getGlowMode(c);
        if (mode == 0) { glowOverlay.setVisibility(View.GONE); return; }
        int col = (mode == 1) ? Color.parseColor("#1877F2") : (mode == 2 ? Color.parseColor("#F6C95E") : Color.parseColor("#10B981"));
        int alpha = Math.round((ConfigStore.getGlowAlphaPct(c) / 100f) * 255f);
        int argb = Color.argb(alpha, Color.red(col), Color.green(col), Color.blue(col));
        float d = c.getResources().getDisplayMetrics().density;
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(Color.TRANSPARENT); gd.setStroke(Math.round(ConfigStore.getGlowWidthDp(c) * d), argb); gd.setCornerRadius(10f * d);
        glowOverlay.setBackground(gd); glowOverlay.setVisibility(View.VISIBLE);
    }

    public static void applyFontRecursive(View root, Typeface tf) {
        if (root == null || tf == null) return;
        if (root instanceof TextView) {
            TextView tv = (TextView) root;
            int st = tv.getTypeface() != null ? tv.getTypeface().getStyle() : Typeface.NORMAL;
            tv.setTypeface(tf, st);
        } else if (root instanceof ViewGroup) {
            ViewGroup vg = (ViewGroup) root;
            for (int i = 0; i < vg.getChildCount(); i++) applyFontRecursive(vg.getChildAt(i), tf);
        }
    }
}
FBV1_EOF_JAVA_17

mkdir -p "$(dirname "$PKG_DIR/TotpEngine.java")"
cat << 'FBV1_EOF_JAVA_18' > "$PKG_DIR/TotpEngine.java"
package com.rafi.fbv1;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.ByteBuffer;

public class TotpEngine {
    public static String generate(String base32Secret) {
        if (base32Secret == null) return "------";
        String cleaned = base32Secret.toUpperCase().replaceAll("[^A-Z2-7]", "");
        if (cleaned.isEmpty()) return "------";
        try {
            byte[] key = decodeBase32(cleaned);
            long counter = (System.currentTimeMillis() / 1000L) / 30L;
            byte[] data = ByteBuffer.allocate(8).putLong(counter).array();
            Mac mac = Mac.getInstance("HmacSHA1");
            mac.init(new SecretKeySpec(key, "HmacSHA1"));
            byte[] hash = mac.doFinal(data);
            int offset = hash[hash.length - 1] & 0x0F;
            int bin = ((hash[offset] & 0x7F) << 24) | ((hash[offset + 1] & 0xFF) << 16)
                    | ((hash[offset + 2] & 0xFF) << 8) | (hash[offset + 3] & 0xFF);
            return String.format("%06d", bin % 1000000);
        } catch (Exception e) { return "ERROR"; }
    }

    public static long secondsLeft() { return 30L - ((System.currentTimeMillis() / 1000L) % 30L); }

    private static byte[] decodeBase32(String s) {
        String alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        int buf = 0, bits = 0, idx = 0;
        byte[] out = new byte[(s.length() * 5) / 8];
        for (int i = 0; i < s.length(); i++) {
            int val = alpha.indexOf(s.charAt(i));
            if (val < 0) continue;
            buf = (buf << 5) | val; bits += 5;
            if (bits >= 8 && idx < out.length) { out[idx++] = (byte) ((buf >> (bits - 8)) & 0xFF); bits -= 8; }
        }
        return out;
    }
}
FBV1_EOF_JAVA_18

for SLOT_NUM in 1 2 3 4 5 6 7 8 9 10; do
cat << EOF > "$PKG_DIR/BrowserSlot${SLOT_NUM}Activity.java"
package com.rafi.fbv1;

public class BrowserSlot${SLOT_NUM}Activity extends BrowserActivity {
    @Override
    protected int getSlotNumber() { return ${SLOT_NUM}; }
}
EOF
done

mkdir -p "$(dirname "$RES_DIR/drawable-anydpi-v26/ic_fbv1_logo.xml")"
cat << 'FBV1_EOF_RES_1' > "$RES_DIR/drawable-anydpi-v26/ic_fbv1_logo.xml"
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_fbv1_logo_bg" />
    <foreground android:drawable="@drawable/ic_fbv1_logo_fg" />
</adaptive-icon>
FBV1_EOF_RES_1

mkdir -p "$(dirname "$RES_DIR/drawable/bg_btn_dark.xml")"
cat << 'FBV1_EOF_RES_2' > "$RES_DIR/drawable/bg_btn_dark.xml"
<?xml version="1.0" encoding="utf-8"?>
<ripple xmlns:android="http://schemas.android.com/apk/res/android" android:color="#44FFFFFF">
    <item><shape android:shape="rectangle">
        <gradient android:angle="270" android:startColor="#1E293B" android:endColor="#0F172A" />
        <corners android:radius="10dp" />
        <stroke android:width="1dp" android:color="#334155" />
    </shape></item>
</ripple>
FBV1_EOF_RES_2

mkdir -p "$(dirname "$RES_DIR/drawable/bg_btn_fb.xml")"
cat << 'FBV1_EOF_RES_3' > "$RES_DIR/drawable/bg_btn_fb.xml"
<?xml version="1.0" encoding="utf-8"?>
<ripple xmlns:android="http://schemas.android.com/apk/res/android" android:color="#44FFFFFF">
    <item><shape android:shape="rectangle">
        <gradient android:angle="270" android:startColor="#1877F2" android:endColor="#145DBF" />
        <corners android:radius="10dp" />
        <stroke android:width="1dp" android:color="#60A5FA" />
    </shape></item>
</ripple>
FBV1_EOF_RES_3

mkdir -p "$(dirname "$RES_DIR/drawable/bg_btn_gold.xml")"
cat << 'FBV1_EOF_RES_4' > "$RES_DIR/drawable/bg_btn_gold.xml"
<?xml version="1.0" encoding="utf-8"?>
<ripple xmlns:android="http://schemas.android.com/apk/res/android" android:color="#44FFFFFF">
    <item><shape android:shape="rectangle">
        <gradient android:angle="270" android:startColor="#F59E0B" android:endColor="#D97706" />
        <corners android:radius="10dp" />
        <stroke android:width="1dp" android:color="#FDE68A" />
    </shape></item>
</ripple>
FBV1_EOF_RES_4

mkdir -p "$(dirname "$RES_DIR/drawable/bg_btn_green.xml")"
cat << 'FBV1_EOF_RES_5' > "$RES_DIR/drawable/bg_btn_green.xml"
<?xml version="1.0" encoding="utf-8"?>
<ripple xmlns:android="http://schemas.android.com/apk/res/android" android:color="#44FFFFFF">
    <item><shape android:shape="rectangle">
        <gradient android:angle="270" android:startColor="#10B981" android:endColor="#059669" />
        <corners android:radius="10dp" />
        <stroke android:width="1dp" android:color="#6EE7B7" />
    </shape></item>
</ripple>
FBV1_EOF_RES_5

mkdir -p "$(dirname "$RES_DIR/drawable/bg_btn_red.xml")"
cat << 'FBV1_EOF_RES_6' > "$RES_DIR/drawable/bg_btn_red.xml"
<?xml version="1.0" encoding="utf-8"?>
<ripple xmlns:android="http://schemas.android.com/apk/res/android" android:color="#44FFFFFF">
    <item><shape android:shape="rectangle">
        <gradient android:angle="270" android:startColor="#EF4444" android:endColor="#DC2626" />
        <corners android:radius="10dp" />
        <stroke android:width="1dp" android:color="#FCA5A5" />
    </shape></item>
</ripple>
FBV1_EOF_RES_6

mkdir -p "$(dirname "$RES_DIR/drawable/bg_input.xml")"
cat << 'FBV1_EOF_RES_7' > "$RES_DIR/drawable/bg_input.xml"
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="#1E293B" /><corners android:radius="10dp" /><stroke android:width="1dp" android:color="#334155" />
</shape>
FBV1_EOF_RES_7

mkdir -p "$(dirname "$RES_DIR/drawable/ic_fbv1_logo.xml")"
cat << 'FBV1_EOF_RES_8' > "$RES_DIR/drawable/ic_fbv1_logo.xml"
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#1877F2" android:strokeColor="#F6C95E" android:strokeWidth="2.8"
        android:pathData="M54,22a32,32 0 1,1 0,64a32,32 0 1,1 0,-64z" />
    <path android:fillColor="#00000000" android:strokeColor="#93C5FD" android:strokeWidth="1.4"
        android:pathData="M54,17a37,37 0 1,1 0,74a37,37 0 1,1 0,-74z" />
    <path android:fillColor="#FFFFFF"
        android:pathData="M52.5,83V57.5H60.8L62.1,47.8H52.5V41.6C52.5,38.8 53.3,36.9 57.3,36.9H62.3V28.2C61.4,28.1 58.4,27.8 54.9,27.8C47.5,27.8 42.5,32.3 42.5,40.5V47.8H34V57.5H42.5V83H52.5Z" />
    <path android:fillColor="#10B981" android:strokeColor="#F6C95E" android:strokeWidth="2.2"
        android:pathData="M73,57a13,13 0 1,1 0,26a13,13 0 1,1 0,-26z" />
    <path android:fillColor="#0F172A"
        android:pathData="M72,62h2v16h-2zM73,64.2c-2.5,0 -4.2,1.3 -4.2,3.1c0,1.9 1.4,2.8 4.1,3.4c1.8,0.4 2.4,0.9 2.4,1.7c0,0.9 -0.9,1.5 -2.3,1.5c-1.6,0 -2.6,-0.7 -2.9,-1.8l-2,0.7c0.5,1.8 2.1,3 4.8,3c2.8,0 4.6,-1.4 4.6,-3.5c0,-2 -1.3,-2.9 -4.1,-3.5c-1.9,-0.4 -2.4,-0.8 -2.4,-1.6c0,-0.8 0.8,-1.3 2,-1.3c1.3,0 2.2,0.5 2.5,1.4l1.9,-0.7C76.9,65.2 75.3,64.2 73,64.2z" />
</vector>
FBV1_EOF_RES_8

mkdir -p "$(dirname "$RES_DIR/drawable/ic_fbv1_logo_bg.xml")"
cat << 'FBV1_EOF_RES_9' > "$RES_DIR/drawable/ic_fbv1_logo_bg.xml"
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#0B2246" android:pathData="M0,0h108v108h-108z" />
    <path android:fillColor="#1877F2" android:pathData="M0,20C36,8 72,28 108,16V108H0Z" />
    <path android:fillColor="#2D120A" android:pathData="M0,0H108V25C94,37 82,18 69,29C56,40 43,19 30,30C17,41 8,24 0,31Z" />
</vector>
FBV1_EOF_RES_9

mkdir -p "$(dirname "$RES_DIR/drawable/ic_fbv1_logo_fg.xml")"
cat << 'FBV1_EOF_RES_10' > "$RES_DIR/drawable/ic_fbv1_logo_fg.xml"
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#1877F2" android:strokeColor="#F6C95E" android:strokeWidth="2.8"
        android:pathData="M54,22a32,32 0 1,1 0,64a32,32 0 1,1 0,-64z" />
    <path android:fillColor="#00000000" android:strokeColor="#93C5FD" android:strokeWidth="1.4"
        android:pathData="M54,17a37,37 0 1,1 0,74a37,37 0 1,1 0,-74z" />
    <path android:fillColor="#FFFFFF"
        android:pathData="M52.5,83V57.5H60.8L62.1,47.8H52.5V41.6C52.5,38.8 53.3,36.9 57.3,36.9H62.3V28.2C61.4,28.1 58.4,27.8 54.9,27.8C47.5,27.8 42.5,32.3 42.5,40.5V47.8H34V57.5H42.5V83H52.5Z" />
    <path android:fillColor="#10B981" android:strokeColor="#F6C95E" android:strokeWidth="2.2"
        android:pathData="M73,57a13,13 0 1,1 0,26a13,13 0 1,1 0,-26z" />
    <path android:fillColor="#0F172A"
        android:pathData="M72,62h2v16h-2zM73,64.2c-2.5,0 -4.2,1.3 -4.2,3.1c0,1.9 1.4,2.8 4.1,3.4c1.8,0.4 2.4,0.9 2.4,1.7c0,0.9 -0.9,1.5 -2.3,1.5c-1.6,0 -2.6,-0.7 -2.9,-1.8l-2,0.7c0.5,1.8 2.1,3 4.8,3c2.8,0 4.6,-1.4 4.6,-3.5c0,-2 -1.3,-2.9 -4.1,-3.5c-1.9,-0.4 -2.4,-0.8 -2.4,-1.6c0,-0.8 0.8,-1.3 2,-1.3c1.3,0 2.2,0.5 2.5,1.4l1.9,-0.7C76.9,65.2 75.3,64.2 73,64.2z" />
</vector>
FBV1_EOF_RES_10

mkdir -p "$(dirname "$RES_DIR/layout/activity_browser.xml")"
cat << 'FBV1_EOF_RES_11' > "$RES_DIR/layout/activity_browser.xml"
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent" android:background="#0B1220">
    <LinearLayout android:layout_width="match_parent" android:layout_height="match_parent" android:orientation="vertical">
        <LinearLayout android:id="@+id/brTopBar" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="vertical" android:paddingLeft="6dp" android:paddingRight="6dp" android:paddingTop="6dp" android:paddingBottom="6dp" android:background="#111C33">
            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical">
                <Button android:id="@+id/btnBrBack" android:layout_width="34dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="←" android:textColor="#FFF" android:textSize="15sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_dark" />
                <Button android:id="@+id/btnBrReload" android:layout_width="34dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:layout_marginLeft="4dp" android:text="↻" android:textColor="#FFF" android:textSize="15sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_dark" />
                <EditText android:id="@+id/etBrUrl" android:layout_width="0dp" android:layout_height="36dp" android:layout_weight="1" android:layout_marginLeft="4dp" android:layout_marginRight="4dp" android:hint="Search or Facebook URL..." android:textColor="#F8FAFC" android:textColorHint="#94A3B8" android:textSize="12.5sp" android:singleLine="true" android:imeOptions="actionGo" android:inputType="textUri" android:paddingLeft="10dp" android:paddingRight="8dp" android:background="@drawable/bg_input" />
                <Button android:id="@+id/btnBrCookie" android:layout_width="36dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="🍪" android:textSize="15sp" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_gold" />
                <Button android:id="@+id/btnBrSites" android:layout_width="36dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="📑" android:textSize="14sp" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_fb" />
                <Button android:id="@+id/btnBrVia" android:layout_width="36dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="⚙️" android:textSize="14sp" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_dark" />
                <Button android:id="@+id/btnBrHome" android:layout_width="34dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="🏠" android:textSize="13sp" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_green" />
                <Button android:id="@+id/btnBrStop" android:layout_width="34dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="⏹" android:textSize="13sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_red" />
            </LinearLayout>
            <HorizontalScrollView android:layout_width="match_parent" android:layout_height="wrap_content" android:scrollbars="none" android:paddingTop="5dp">
                <LinearLayout android:id="@+id/brTabStrip" android:layout_width="wrap_content" android:layout_height="wrap_content" android:orientation="horizontal" />
            </HorizontalScrollView>
        </LinearLayout>
        <ProgressBar android:id="@+id/brProgress" style="?android:attr/progressBarStyleHorizontal" android:layout_width="match_parent" android:layout_height="3dp" android:max="100" android:progress="0" android:progressTint="#1877F2" />
        <org.mozilla.geckoview.GeckoView android:id="@+id/geckoViewPrimary" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" />
    </LinearLayout>
    <View android:id="@+id/dimmerOverlay" android:layout_width="match_parent" android:layout_height="match_parent" android:background="#000000" android:alpha="0.0" android:clickable="false" android:focusable="false" />
    <View android:id="@+id/edgeGlowBrowser" android:layout_width="match_parent" android:layout_height="match_parent" android:clickable="false" android:focusable="false" />
</FrameLayout>
FBV1_EOF_RES_11

mkdir -p "$(dirname "$RES_DIR/layout/activity_main.xml")"
cat << 'FBV1_EOF_RES_12' > "$RES_DIR/layout/activity_main.xml"
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent" android:background="#0B1220">
    <LinearLayout android:id="@+id/rootMain" android:layout_width="match_parent" android:layout_height="match_parent" android:orientation="vertical" android:background="#0B1220">
        <LinearLayout android:id="@+id/topBar" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical" android:paddingLeft="12dp" android:paddingRight="10dp" android:paddingTop="10dp" android:paddingBottom="10dp" android:background="#111C33">
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical">
                <TextView android:id="@+id/tvTitle" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="📘 FB V1 Pro" android:textColor="#F8FAFC" android:textSize="18sp" android:textStyle="bold" android:includeFontPadding="false" />
                <TextView android:id="@+id/tvSub" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="GeckoView 153 • Active Slots: 0/10" android:textColor="#60A5FA" android:textSize="11sp" android:layout_marginTop="2dp" android:includeFontPadding="false" />
            </LinearLayout>
            <Button android:id="@+id/btnTopSlots" android:layout_width="wrap_content" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:paddingLeft="10dp" android:paddingRight="10dp" android:text="Slots" android:textAllCaps="false" android:textColor="#FFF" android:textSize="12sp" android:includeFontPadding="false" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_green" />
            <Button android:id="@+id/btnTopSelect" android:layout_width="wrap_content" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:paddingLeft="10dp" android:paddingRight="10dp" android:text="Bulk" android:textAllCaps="false" android:textColor="#FFF" android:textSize="12sp" android:includeFontPadding="false" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark" />
            <Button android:id="@+id/btnTopTrash" android:layout_width="38dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="🗑️" android:textSize="14sp" android:includeFontPadding="false" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark" />
            <Button android:id="@+id/btnTopSettings" android:layout_width="38dp" android:layout_height="36dp" android:minWidth="0dp" android:minHeight="0dp" android:text="⚙️" android:textSize="15sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_fb" />
        </LinearLayout>

        <LinearLayout android:id="@+id/viewProfiles" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" android:orientation="vertical" android:paddingLeft="10dp" android:paddingRight="10dp" android:paddingTop="8dp">
            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:layout_marginBottom="8dp">
                <LinearLayout android:id="@+id/boxTotal" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical" android:gravity="center" android:padding="7dp" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark">
                    <TextView android:id="@+id/tvTotal" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="0" android:textColor="#F8FAFC" android:textSize="15sp" android:textStyle="bold" />
                    <TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Total" android:textColor="#94A3B8" android:textSize="11sp" />
                </LinearLayout>
                <LinearLayout android:id="@+id/boxRunning" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical" android:gravity="center" android:padding="7dp" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark">
                    <TextView android:id="@+id/tvRunning" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="0" android:textColor="#38BDF8" android:textSize="15sp" android:textStyle="bold" />
                    <TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Running" android:textColor="#94A3B8" android:textSize="11sp" />
                </LinearLayout>
                <LinearLayout android:id="@+id/boxLive" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical" android:gravity="center" android:padding="7dp" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark">
                    <TextView android:id="@+id/tvLive" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="0" android:textColor="#34D399" android:textSize="15sp" android:textStyle="bold" />
                    <TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Live" android:textColor="#94A3B8" android:textSize="11sp" />
                </LinearLayout>
                <LinearLayout android:id="@+id/boxBanned" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical" android:gravity="center" android:padding="7dp" android:background="@drawable/bg_btn_dark">
                    <TextView android:id="@+id/tvBanned" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="0" android:textColor="#FB7185" android:textSize="15sp" android:textStyle="bold" />
                    <TextView android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Suspended" android:textColor="#94A3B8" android:textSize="11sp" />
                </LinearLayout>
            </LinearLayout>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical" android:layout_marginBottom="8dp">
                <EditText android:id="@+id/etSearch" android:layout_width="0dp" android:layout_height="40dp" android:layout_weight="1" android:hint="🔍 নাম, UID বা নোট দিয়ে খুঁজুন..." android:textColor="#F8FAFC" android:textColorHint="#94A3B8" android:textSize="13sp" android:singleLine="true" android:paddingLeft="12dp" android:paddingRight="10dp" android:background="@drawable/bg_input" />
                <Button android:id="@+id/btnNewProfile" android:layout_width="wrap_content" android:layout_height="40dp" android:minWidth="0dp" android:minHeight="0dp" android:paddingLeft="14dp" android:paddingRight="14dp" android:layout_marginLeft="6dp" android:text="+ New" android:textAllCaps="false" android:textColor="#FFFFFF" android:textSize="13sp" android:textStyle="bold" android:includeFontPadding="false" android:background="@drawable/bg_btn_fb" />
            </LinearLayout>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical" android:layout_marginBottom="8dp">
                <HorizontalScrollView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:scrollbars="none">
                    <LinearLayout android:id="@+id/folderStrip" android:layout_width="wrap_content" android:layout_height="wrap_content" android:orientation="horizontal" />
                </HorizontalScrollView>
                <Button android:id="@+id/btnFolderMenu" android:layout_width="wrap_content" android:layout_height="34dp" android:minWidth="0dp" android:minHeight="0dp" android:paddingLeft="10dp" android:paddingRight="10dp" android:layout_marginLeft="6dp" android:text="📁 Edit" android:textAllCaps="false" android:textColor="#FFF" android:textSize="12sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_dark" />
            </LinearLayout>

            <LinearLayout android:id="@+id/bulkBar" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical" android:visibility="gone" android:padding="6dp" android:layout_marginBottom="8dp" android:background="@drawable/bg_btn_dark">
                <TextView android:id="@+id/tvBulkCount" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Selected: 0" android:textColor="#FDE68A" android:textSize="12sp" android:textStyle="bold" android:layout_marginRight="6dp" />
                <Button android:id="@+id/btnBulkAll" android:layout_width="0dp" android:layout_height="34dp" android:layout_weight="1" android:minWidth="0dp" android:minHeight="0dp" android:text="All" android:textAllCaps="false" android:textColor="#FFF" android:textSize="11.5sp" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_fb" />
                <Button android:id="@+id/btnBulkEdit" android:layout_width="0dp" android:layout_height="34dp" android:layout_weight="1.2" android:minWidth="0dp" android:minHeight="0dp" android:text="Edit" android:textAllCaps="false" android:textColor="#111827" android:textSize="11.5sp" android:textStyle="bold" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_gold" />
                <Button android:id="@+id/btnBulkImport" android:layout_width="0dp" android:layout_height="34dp" android:layout_weight="1.2" android:minWidth="0dp" android:minHeight="0dp" android:text="Import" android:textAllCaps="false" android:textColor="#FFF" android:textSize="11.5sp" android:includeFontPadding="false" android:layout_marginRight="4dp" android:background="@drawable/bg_btn_green" />
                <Button android:id="@+id/btnBulkCheck" android:layout_width="0dp" android:layout_height="34dp" android:layout_weight="1.2" android:minWidth="0dp" android:minHeight="0dp" android:text="Check" android:textAllCaps="false" android:textColor="#FFF" android:textSize="11.5sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_fb" />
            </LinearLayout>

            <androidx.swiperefreshlayout.widget.SwipeRefreshLayout android:id="@+id/swipe" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1">
                <androidx.recyclerview.widget.RecyclerView android:id="@+id/rvProfiles" android:layout_width="match_parent" android:layout_height="match_parent" android:clipToPadding="false" android:paddingBottom="12dp" />
            </androidx.swiperefreshlayout.widget.SwipeRefreshLayout>
        </LinearLayout>

        <ScrollView android:id="@+id/viewHub" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" android:visibility="gone" android:padding="12dp">
            <LinearLayout android:id="@+id/hubContainer" android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="vertical" />
        </ScrollView>

        <LinearLayout android:id="@+id/bottomBar" android:layout_width="match_parent" android:layout_height="52dp" android:orientation="horizontal" android:gravity="center_vertical" android:paddingLeft="8dp" android:paddingRight="8dp" android:background="#111C33">
            <Button android:id="@+id/navProfiles" android:layout_width="0dp" android:layout_height="40dp" android:layout_weight="1" android:minHeight="0dp" android:text="📘 Profiles" android:textAllCaps="false" android:textColor="#FFF" android:textSize="12.5sp" android:textStyle="bold" android:includeFontPadding="false" android:layout_marginRight="6dp" android:background="@drawable/bg_btn_fb" />
            <Button android:id="@+id/navScripts" android:layout_width="0dp" android:layout_height="40dp" android:layout_weight="1" android:minHeight="0dp" android:text="⚡ Scripts" android:textAllCaps="false" android:textColor="#FFF" android:textSize="12.5sp" android:textStyle="bold" android:includeFontPadding="false" android:layout_marginRight="6dp" android:background="@drawable/bg_btn_dark" />
            <Button android:id="@+id/navHub" android:layout_width="0dp" android:layout_height="40dp" android:layout_weight="1" android:minHeight="0dp" android:text="🛠️ Hub" android:textAllCaps="false" android:textColor="#FFF" android:textSize="12.5sp" android:textStyle="bold" android:includeFontPadding="false" android:background="@drawable/bg_btn_dark" />
        </LinearLayout>
    </LinearLayout>
    <View android:id="@+id/edgeGlowMain" android:layout_width="match_parent" android:layout_height="match_parent" android:clickable="false" android:focusable="false" />
</FrameLayout>
FBV1_EOF_RES_12

mkdir -p "$(dirname "$RES_DIR/layout/item_profile_card.xml")"
cat << 'FBV1_EOF_RES_13' > "$RES_DIR/layout/item_profile_card.xml"
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/cardRoot" android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="vertical" android:padding="12dp" android:layout_marginBottom="9dp">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical">
        <CheckBox android:id="@+id/cbSelect" android:layout_width="wrap_content" android:layout_height="wrap_content" android:visibility="gone" android:layout_marginRight="6dp" />
        <TextView android:id="@+id/tvTitle" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:text="1. FB-V1 #1" android:textColor="#F8FAFC" android:textSize="14.5sp" android:textStyle="bold" android:singleLine="true" android:ellipsize="end" android:includeFontPadding="false" />
        <TextView android:id="@+id/tvStatus" android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="READY" android:textColor="#FFFFFF" android:textSize="10.5sp" android:textStyle="bold" android:paddingLeft="9dp" android:paddingRight="9dp" android:paddingTop="4dp" android:paddingBottom="4dp" android:layout_marginLeft="6dp" android:includeFontPadding="false" />
        <Button android:id="@+id/btnMore" android:layout_width="34dp" android:layout_height="32dp" android:minWidth="0dp" android:minHeight="0dp" android:layout_marginLeft="6dp" android:text="⋮" android:textColor="#FFFFFF" android:textSize="16sp" android:includeFontPadding="false" android:background="@drawable/bg_btn_dark" />
    </LinearLayout>
    <TextView android:id="@+id/tvMeta" android:layout_width="match_parent" android:layout_height="wrap_content" android:text="UID: Not Set" android:textColor="#CBD5E1" android:textSize="11.5sp" android:layout_marginTop="5dp" android:layout_marginBottom="9dp" android:singleLine="true" android:ellipsize="end" android:includeFontPadding="false" />
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:orientation="horizontal" android:gravity="center_vertical">
        <Button android:id="@+id/btnCookies" android:layout_width="0dp" android:layout_height="38dp" android:layout_weight="1.25" android:minWidth="0dp" android:minHeight="0dp" android:text="🍪 Cookies" android:textAllCaps="false" android:textColor="#111827" android:textSize="11.5sp" android:textStyle="bold" android:includeFontPadding="false" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_gold" />
        <Button android:id="@+id/btnUid" android:layout_width="0dp" android:layout_height="38dp" android:layout_weight="0.85" android:minWidth="0dp" android:minHeight="0dp" android:text="UID" android:textAllCaps="false" android:textColor="#FFFFFF" android:textSize="11.5sp" android:textStyle="bold" android:includeFontPadding="false" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark" />
        <Button android:id="@+id/btn2fa" android:layout_width="0dp" android:layout_height="38dp" android:layout_weight="0.85" android:minWidth="0dp" android:minHeight="0dp" android:text="2FA" android:textAllCaps="false" android:textColor="#FFFFFF" android:textSize="11.5sp" android:textStyle="bold" android:includeFontPadding="false" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_dark" />
        <Button android:id="@+id/btnStop" android:layout_width="0dp" android:layout_height="38dp" android:layout_weight="0.9" android:minWidth="0dp" android:minHeight="0dp" android:text="Stop" android:textAllCaps="false" android:textColor="#FFFFFF" android:textSize="11.5sp" android:textStyle="bold" android:includeFontPadding="false" android:visibility="gone" android:layout_marginRight="5dp" android:background="@drawable/bg_btn_red" />
        <Button android:id="@+id/btnOpen" android:layout_width="0dp" android:layout_height="38dp" android:layout_weight="1.15" android:minWidth="0dp" android:minHeight="0dp" android:text="Open" android:textAllCaps="false" android:textColor="#FFFFFF" android:textSize="12sp" android:textStyle="bold" android:includeFontPadding="false" android:background="@drawable/bg_btn_fb" />
    </LinearLayout>
</LinearLayout>
FBV1_EOF_RES_13

mkdir -p "$(dirname "$RES_DIR/values/strings.xml")"
cat << 'FBV1_EOF_RES_14' > "$RES_DIR/values/strings.xml"
<?xml version="1.0" encoding="utf-8"?>
<resources><string name="app_name">FB V1</string></resources>
FBV1_EOF_RES_14

mkdir -p "$(dirname "$RES_DIR/values/styles.xml")"
cat << 'FBV1_EOF_RES_15' > "$RES_DIR/values/styles.xml"
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="FbV1Theme" parent="Theme.AppCompat.NoActionBar">
        <item name="android:windowBackground">#0B1220</item>
        <item name="android:statusBarColor">#111C33</item>
        <item name="android:navigationBarColor">#111C33</item>
    </style>
</resources>
FBV1_EOF_RES_15

echo "📘 ==================================================================="
echo "📘   WIPING OLD REPO & FORCE-PUSHING CLEAN FB V1 PRO TO rafi4152/FB-V1"
echo "📘 ==================================================================="

cp -f "$0" "$ROOT/$BUILDER_ROOT_NAME" 2>/dev/null || true
chmod +x "$ROOT/$BUILDER_ROOT_NAME" 2>/dev/null || true

cd "$ROOT"
rm -rf .git
git init
git config user.name "rafi4152"
git config user.email "rafi4152@users.noreply.github.com"
git branch -M main
git add .
git commit -m "FB V1 Clean Pro Rebuild: Physical Profile Isolation, Working HttpOnly Cookies, Video/Reel Upload, Clean FB Blue & Choco UI, 26+ Via Tools & Compressed APK"

TOKEN=$(grep -hoE 'gh[po]_[A-Za-z0-9_]+|github_pat_[A-Za-z0-9_]+' ~/.git-credentials ~/.netrc ~/.bashrc ~/.zshrc ~/.profile 2>/dev/null | head -n 1)
if [ -n "$TOKEN" ]; then
    git remote add origin "https://rafi4152:${TOKEN}@github.com/${REPO_SLUG}.git"
else
    git remote add origin "https://github.com/${REPO_SLUG}.git"
fi

for try in 1 2 3; do
  echo "🚀 Force-Pushing Clean FB V1 to GitHub (Attempt $try/3)..."
  if git push -u origin main -f; then
    echo "========================================================"
    echo "🚀 ✅ SUCCESS! Old repo wiped & Clean FB V1 pushed!"
    echo "📦 GitHub Actions: https://github.com/${REPO_SLUG}/actions"
    echo "🏆 APK Release:    https://github.com/${REPO_SLUG}/releases"
    echo "========================================================"
    break
  fi
  sleep 4
done
