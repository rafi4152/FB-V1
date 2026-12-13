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
