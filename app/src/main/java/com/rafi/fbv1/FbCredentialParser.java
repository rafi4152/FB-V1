package com.rafi.fbv1;

import org.json.JSONObject;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class FbCredentialParser {
    public static class Parsed {
        public String uid = "", pass = "", totp2fa = "", email = "", cookie = "", proxy = "";
    }

    private static final Pattern C_USER = Pattern.compile("c_user=(\\d{5,25})");
    private static final Pattern UID_NUM = Pattern.compile("^\\d{6,25}$");

    public static Parsed parseLine(String raw) {
        Parsed out = new Parsed();
        if (raw == null || raw.trim().isEmpty()) return out;
        String s = raw.trim();

        if (s.startsWith("[")) {
            out.cookie = s;
            Matcher m = Pattern.compile("\"name\"\\s*:\\s*\"c_user\"[^}]*\"value\"\\s*:\\s*\"(\\d{5,25})\"").matcher(s);
            if (m.find()) out.uid = m.group(1);
            return out;
        }

        Matcher mc = C_USER.matcher(s);
        if (mc.find()) {
            out.uid = mc.group(1);
            if (!s.contains("|")) { out.cookie = s.endsWith(";") ? s : (s + ";"); return out; }
        }

        if (s.contains("|") || s.contains("\t") || (s.contains(":") && !s.contains("c_user="))) {
            String delim = s.contains("|") ? "\\|" : (s.contains("\t") ? "\t" : ":");
            String[] parts = s.split(delim, -1);
            for (int i = 0; i < parts.length; i++) {
                String p = parts[i].trim();
                if (p.isEmpty()) continue;
                if (p.contains("c_user=") || p.contains("xs=") || p.contains("auth_token=")) {
                    out.cookie = p;
                    Matcher m2 = C_USER.matcher(p);
                    if (m2.find() && out.uid.isEmpty()) out.uid = m2.group(1);
                } else if (p.contains("@") && p.contains(".") && out.email.isEmpty()) {
                    out.email = p;
                } else if ((p.matches("^[0-9.]+:\\d{2,5}.*$") || p.toLowerCase().startsWith("socks") || p.toLowerCase().startsWith("http")) && out.proxy.isEmpty()) {
                    out.proxy = p;
                } else if (i == 0 && UID_NUM.matcher(p).matches()) {
                    out.uid = p;
                } else if (out.uid.isEmpty() && i == 0) {
                    out.uid = p.replace("@", "");
                } else if (out.pass.isEmpty()) {
                    out.pass = p;
                } else if (out.totp2fa.isEmpty() && p.replace(" ", "").matches("^[A-Za-z2-7]{12,64}$")) {
                    out.totp2fa = p.replace(" ", "").toUpperCase();
                }
            }
            return out;
        }

        if (UID_NUM.matcher(s).matches()) out.uid = s;
        return out;
    }

    public static void apply(JSONObject profile, Parsed p) {
        if (profile == null || p == null) return;
        try {
            if (!p.uid.isEmpty()) {
                profile.put("fb_uid", p.uid);
                if (profile.optString("name", "").startsWith("FB-V1")) {
                    profile.put("name", "FB-" + (p.uid.length() > 6 ? p.uid.substring(p.uid.length() - 6) : p.uid));
                }
            }
            if (!p.pass.isEmpty()) profile.put("fb_pass", p.pass);
            if (!p.totp2fa.isEmpty()) profile.put("fb_2fa", p.totp2fa);
            if (!p.email.isEmpty()) profile.put("fb_email", p.email);
            if (!p.cookie.isEmpty()) profile.put("fb_cookie", p.cookie);
            if (!p.proxy.isEmpty()) profile.put("fb_proxy", p.proxy);
        } catch (Exception ignored) {}
    }
}
