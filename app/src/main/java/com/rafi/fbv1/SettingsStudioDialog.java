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
