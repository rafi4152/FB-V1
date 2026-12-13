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
