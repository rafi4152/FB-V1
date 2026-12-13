package com.rafi.fbv1;

import android.content.Context;
import org.json.JSONObject;
import java.io.File;
import java.io.FileOutputStream;

public class GeckoConfigGenerator {

    public static File getPhysicalProfileDir(Context c, String profileId) {
        String safe = (profileId == null || profileId.trim().isEmpty()) ? "default_prof" : profileId.replaceAll("[^a-zA-Z0-9_-]", "_");
        File dir = new File(c.getFilesDir(), "fbv1_profiles/" + safe);
        if (!dir.exists()) dir.mkdirs();
        return dir;
    }

    public static String writeRuntimeYaml(Context c, String profileId, JSONObject profile) {
        try {
            File cfgDir = new File(ProfileDatabase.getDbRoot(c), "gecko_yaml");
            if (!cfgDir.exists()) cfgDir.mkdirs();
            String safe = (profileId == null ? "def" : profileId).replaceAll("[^a-zA-Z0-9_-]", "_");
            File yaml = new File(cfgDir, "cfg_" + safe + ".yaml");
            File profDir = getPhysicalProfileDir(c, profileId);

            boolean blockWebRtc = ConfigStore.isWebRtcBlock(c);
            boolean strictRfp = ConfigStore.isStrictRfp(c);
            boolean mediaOn = ConfigStore.isMediaLoadOn(c);
            boolean jsOn = ConfigStore.isJsOn(c);
            boolean adBlock = ConfigStore.isAdBlockOn(c);

            String proxy = "";
            if (ConfigStore.isUseGlobalProxy(c) && !ConfigStore.getGlobalProxy(c).isEmpty()) proxy = ConfigStore.getGlobalProxy(c).trim();
            else if (profile != null && !profile.optString("fb_proxy", "").trim().isEmpty()) proxy = profile.optString("fb_proxy", "").trim();

            StringBuilder sb = new StringBuilder();
            sb.append("args:\n");
            sb.append("  - --profile\n");
            sb.append("  - \"").append(profDir.getAbsolutePath()).append("\"\n");
            sb.append("prefs:\n");
            sb.append("  media.peerconnection.enabled: ").append(!blockWebRtc).append("\n");
            sb.append("  geo.enabled: false\n");
            sb.append("  dom.battery.enabled: false\n");
            sb.append("  dom.webdriver.enabled: false\n");
            sb.append("  device.sensors.enabled: false\n");
            sb.append("  beacon.enabled: false\n");
            sb.append("  privacy.resistFingerprinting: ").append(strictRfp).append("\n");
            sb.append("  privacy.trackingprotection.enabled: ").append(adBlock).append("\n");
            sb.append("  privacy.donottrackheader.enabled: true\n");
            sb.append("  intl.accept_languages: \"en-US, en\"\n");
            sb.append("  javascript.enabled: ").append(jsOn).append("\n");
            sb.append("  permissions.default.image: ").append(mediaOn ? 1 : 2).append("\n");
            sb.append("  media.autoplay.default: 5\n");
            sb.append("  media.autoplay.blocking_policy: 2\n");
            sb.append("  browser.cache.disk.enable: true\n");
            sb.append("  dom.ipc.processCount: 1\n");

            if (!proxy.isEmpty()) {
                boolean isSocks = proxy.toLowerCase().startsWith("socks");
                String clean = proxy.replaceFirst("(?i)^(https?|socks5?|socks4)://", "");
                if (clean.contains("@")) clean = clean.substring(clean.lastIndexOf('@') + 1);
                String[] parts = clean.split(":");
                if (parts.length >= 2) {
                    String host = parts[0].trim();
                    int port = 8080;
                    try { port = Integer.parseInt(parts[1].trim()); } catch (Exception ignored) {}
                    sb.append("  network.proxy.type: 1\n");
                    if (isSocks) {
                        sb.append("  network.proxy.socks: \"").append(host).append("\"\n");
                        sb.append("  network.proxy.socks_port: ").append(port).append("\n");
                        sb.append("  network.proxy.socks_version: 5\n");
                        sb.append("  network.proxy.socks_remote_dns: true\n");
                    } else {
                        sb.append("  network.proxy.http: \"").append(host).append("\"\n");
                        sb.append("  network.proxy.http_port: ").append(port).append("\n");
                        sb.append("  network.proxy.ssl: \"").append(host).append("\"\n");
                        sb.append("  network.proxy.ssl_port: ").append(port).append("\n");
                    }
                    sb.append("  network.proxy.no_proxies_on: \"localhost, 127.0.0.1\"\n");
                }
            } else {
                sb.append("  network.proxy.type: 0\n");
            }

            FileOutputStream fos = new FileOutputStream(yaml);
            fos.write(sb.toString().getBytes("UTF-8"));
            fos.flush(); fos.close();
            return yaml.getAbsolutePath();
        } catch (Exception e) { return null; }
    }
}
