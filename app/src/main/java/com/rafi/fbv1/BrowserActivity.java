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
