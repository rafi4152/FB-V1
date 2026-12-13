package com.rafi.fbv1;

import android.content.Context;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;

public class SlotManager {
    private static File stateFile(Context c) { return new File(ProfileDatabase.getDbRoot(c), "slots.json"); }

    private static synchronized JSONObject load(Context c) {
        try {
            File f = stateFile(c);
            if (!f.exists()) return new JSONObject();
            BufferedReader br = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"));
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = br.readLine()) != null) sb.append(l);
            br.close(); return new JSONObject(sb.toString());
        } catch (Exception e) { return new JSONObject(); }
    }

    private static synchronized void save(Context c, JSONObject o) {
        try {
            File f = stateFile(c);
            FileOutputStream fos = new FileOutputStream(f);
            fos.write(o.toString().getBytes("UTF-8")); fos.flush(); fos.close();
        } catch (Exception ignored) {}
    }

    public static Class<?> slotClass(int s) {
        switch (s) {
            case 1: return BrowserSlot1Activity.class; case 2: return BrowserSlot2Activity.class;
            case 3: return BrowserSlot3Activity.class; case 4: return BrowserSlot4Activity.class;
            case 5: return BrowserSlot5Activity.class; case 6: return BrowserSlot6Activity.class;
            case 7: return BrowserSlot7Activity.class; case 8: return BrowserSlot8Activity.class;
            case 9: return BrowserSlot9Activity.class; case 10: return BrowserSlot10Activity.class;
            default: return BrowserSlot1Activity.class;
        }
    }

    public static synchronized boolean isRunning(Context c, String pid) { return pid != null && !pid.isEmpty() && load(c).has(pid); }
    public static synchronized int count(Context c) { return load(c).length(); }

    public static synchronized int allocate(Context c, String pid) {
        if (pid == null || pid.isEmpty()) return -1;
        JSONObject m = load(c);
        if (m.has(pid)) return m.optInt(pid, 1);
        boolean[] used = new boolean[11];
        Iterator<String> it = m.keys();
        while (it.hasNext()) { int s = m.optInt(it.next(), -1); if (s >= 1 && s <= 10) used[s] = true; }
        for (int s = 1; s <= 10; s++) {
            if (!used[s]) { try { m.put(pid, s); save(c, m); } catch (Exception ignored) {} return s; }
        }
        return -1;
    }

    public static synchronized int stop(Context c, String pid) {
        if (pid == null || pid.isEmpty()) return -1;
        JSONObject m = load(c);
        int s = m.optInt(pid, -1);
        if (s > 0) { m.remove(pid); save(c, m); }
        return s;
    }

    public static synchronized void stopAll(Context c) { save(c, new JSONObject()); }

    public static synchronized List<String> runningPids(Context c) {
        List<String> out = new ArrayList<>();
        Iterator<String> it = load(c).keys();
        while (it.hasNext()) out.add(it.next());
        return out;
    }
}
