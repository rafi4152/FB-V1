package com.rafi.fbv1;

import android.app.Application;
import java.io.File;
import java.io.FileOutputStream;
import java.io.PrintWriter;
import java.io.StringWriter;

public class FbV1App extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        final Thread.UncaughtExceptionHandler prev = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((thread, ex) -> {
            try {
                File logFile = new File(ProfileDatabase.getDbRoot(getApplicationContext()), "crash_log.txt");
                StringWriter sw = new StringWriter();
                ex.printStackTrace(new PrintWriter(sw));
                String raw = sw.toString();
                String entry = "=== CRASH " + ProfileDatabase.bdTime() + " [" + thread.getName() + "] ===\n"
                    + raw.substring(0, Math.min(2500, raw.length())) + "\n\n";
                FileOutputStream fos = new FileOutputStream(logFile, true);
                fos.write(entry.getBytes("UTF-8"));
                fos.close();
            } catch (Throwable ignored) {}
            if (prev != null) prev.uncaughtException(thread, ex);
        });
    }
}
