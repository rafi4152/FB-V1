package com.rafi.fbv1;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;

public class FbNetworkGuard {
    public static boolean isVpnActive(Context ctx) {
        try {
            ConnectivityManager cm = (ConnectivityManager) ctx.getSystemService(Context.CONNECTIVITY_SERVICE);
            if (cm == null) return false;
            Network active = cm.getActiveNetwork();
            if (active == null) return false;
            NetworkCapabilities caps = cm.getNetworkCapabilities(active);
            return caps != null && caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN);
        } catch (Exception e) { return false; }
    }

    public static boolean isBlockedBySimGuard(Context ctx, JSONObject profile) {
        if (!ConfigStore.isBlockRealSimIp(ctx)) return false;
        if (isVpnActive(ctx)) return false;
        if (ConfigStore.isUseGlobalProxy(ctx) && !ConfigStore.getGlobalProxy(ctx).trim().isEmpty()) return false;
        if (profile != null && !profile.optString("fb_proxy", "").trim().isEmpty()) return false;
        return true;
    }

    public static String checkUidLive(String uid) {
        String clean = uid == null ? "" : uid.trim();
        if (!clean.matches("^\\d{5,25}$")) return "CHECK";
        try {
            URL url = new URL("https://graph.facebook.com/" + clean + "/picture?type=normal");
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(4500); conn.setReadTimeout(4500);
            conn.setRequestProperty("User-Agent", FingerprintEngine.mobileUa("14", "153.0"));
            int code = conn.getResponseCode();
            String loc = conn.getHeaderField("Location");
            if ((code == 301 || code == 302) && loc != null) {
                if (loc.contains("C5yt7C_3z") || loc.contains("static.xx.fbcdn.net/rsrc.php")) return "SUSPENDED";
                return "LIVE";
            }
            return code == 200 ? "LIVE" : "CHECK";
        } catch (Exception e) { return "CHECK"; }
    }

    public static String fetchLiveIp(Context ctx) {
        try {
            HttpURLConnection c = (HttpURLConnection) new URL("http://ip-api.com/json/?fields=status,country,city,query,isp,mobile,proxy").openConnection();
            c.setConnectTimeout(5000); c.setReadTimeout(5000);
            JSONObject j = new JSONObject(read(c.getInputStream()));
            if ("success".equalsIgnoreCase(j.optString("status"))) {
                String ip = j.optString("query");
                ConfigStore.appendIpHistory(ctx, "[" + ProfileDatabase.bdTime() + "] " + ip + " (" + j.optString("country") + ")");
                return "📡 Live IP: " + ip + "\n🌍 " + j.optString("city") + ", " + j.optString("country")
                    + "\n📶 ISP: " + j.optString("isp") + "\n🛡️ VPN: " + (isVpnActive(ctx) ? "ACTIVE" : "OFF")
                    + "\n📊 Total Checks: " + ConfigStore.getIpCount(ctx);
            }
        } catch (Exception e) { return "⚠️ IP Error: " + e.getMessage(); }
        return "⚠️ IP লোড হয়নি";
    }

    private static String read(InputStream is) {
        if (is == null) return "";
        try {
            BufferedReader br = new BufferedReader(new InputStreamReader(is, "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close(); return sb.toString();
        } catch (Exception e) { return ""; }
    }
}
