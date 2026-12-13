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
