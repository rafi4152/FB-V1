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
