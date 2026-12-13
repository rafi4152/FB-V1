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
