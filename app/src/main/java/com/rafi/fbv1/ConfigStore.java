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
