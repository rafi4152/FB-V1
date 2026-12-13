package com.rafi.fbv1;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.ByteBuffer;

public class TotpEngine {
    public static String generate(String base32Secret) {
        if (base32Secret == null) return "------";
        String cleaned = base32Secret.toUpperCase().replaceAll("[^A-Z2-7]", "");
        if (cleaned.isEmpty()) return "------";
        try {
            byte[] key = decodeBase32(cleaned);
            long counter = (System.currentTimeMillis() / 1000L) / 30L;
            byte[] data = ByteBuffer.allocate(8).putLong(counter).array();
            Mac mac = Mac.getInstance("HmacSHA1");
            mac.init(new SecretKeySpec(key, "HmacSHA1"));
            byte[] hash = mac.doFinal(data);
            int offset = hash[hash.length - 1] & 0x0F;
            int bin = ((hash[offset] & 0x7F) << 24) | ((hash[offset + 1] & 0xFF) << 16)
                    | ((hash[offset + 2] & 0xFF) << 8) | (hash[offset + 3] & 0xFF);
            return String.format("%06d", bin % 1000000);
        } catch (Exception e) { return "ERROR"; }
    }

    public static long secondsLeft() { return 30L - ((System.currentTimeMillis() / 1000L) % 30L); }

    private static byte[] decodeBase32(String s) {
        String alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        int buf = 0, bits = 0, idx = 0;
        byte[] out = new byte[(s.length() * 5) / 8];
        for (int i = 0; i < s.length(); i++) {
            int val = alpha.indexOf(s.charAt(i));
            if (val < 0) continue;
            buf = (buf << 5) | val; bits += 5;
            if (bits >= 8 && idx < out.length) { out[idx++] = (byte) ((buf >> (bits - 8)) & 0xFF); bits -= 8; }
        }
        return out;
    }
}
