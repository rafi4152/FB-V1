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
