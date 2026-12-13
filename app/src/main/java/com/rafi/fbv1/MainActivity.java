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
