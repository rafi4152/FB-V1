package com.rafi.fbv1;

import org.json.JSONObject;
import java.security.MessageDigest;

public class FingerprintEngine {
    public static final long POOL_SIZE = 301989888L;
    private static final String[] GECKO_REVS = { "151.0", "152.0", "153.0" };
    private static final String[] ANDROID_VERS = { "13", "14", "15", "16" };
    private static final String[] DEVICES = {
        "Galaxy S25 Ultra", "Galaxy S24 Ultra", "Galaxy A55 5G", "Pixel 9 Pro",
        "Pixel 9", "Pixel 8a", "Xiaomi 15", "OnePlus 13", "OnePlus 12", "Vivo X200", "Nothing 2a", "Edge 50 Ultra"
    };

    public static String mobileUa(String andVer, String rev) {
        String av = (andVer == null || andVer.isEmpty()) ? "14" : andVer;
        String gv = (rev == null || rev.isEmpty()) ? "153.0" : rev;
        return "Mozilla/5.0 (Android " + av + "; Mobile; rv:" + gv + ") Gecko/" + gv + " Firefox/" + gv;
    }

    public static String desktopUa(String rev) {
        String gv = (rev == null || rev.isEmpty()) ? "153.0" : rev;
        return "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:" + gv + ") Gecko/20100101 Firefox/" + gv;
    }

    public static JSONObject buildIdentity(String profileId) {
        long seed = 1L;
        try {
            byte[] d = MessageDigest.getInstance("SHA-256").digest((profileId == null ? "fbv1" : profileId).getBytes("UTF-8"));
            long v = 0; for (int i = 0; i < 8; i++) v = (v << 8) | (d[i] & 0xFFL);
            seed = Math.abs(v) % POOL_SIZE;
        } catch (Exception ignored) {}

        String dev = DEVICES[(int) (seed % DEVICES.length)];
        String rev = GECKO_REVS[(int) ((seed / 12L) % GECKO_REVS.length)];
        String av = ANDROID_VERS[(int) ((seed / 36L) % ANDROID_VERS.length)];
        JSONObject fp = new JSONObject();
        try {
            fp.put("fp_code", String.format("GFP-%09d", seed + 1L));
            fp.put("device_name", dev); fp.put("gecko_rev", rev); fp.put("android", av);
            fp.put("ua_mobile", mobileUa(av, rev)); fp.put("ua_desktop", desktopUa(rev));
        } catch (Exception ignored) {}
        return fp;
    }
}
