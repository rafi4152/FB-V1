package com.rafi.fbv1;

import android.content.Context;
import android.net.Uri;
import android.os.Environment;
import java.io.BufferedInputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import java.util.zip.ZipOutputStream;

public class BackupZipManager {
    public static File exportZip(Context c) throws Exception {
        File dir = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "FB_V1_Backups");
        if (!dir.exists()) dir.mkdirs();
        File out = new File(dir, "FB_V1_Backup_" + System.currentTimeMillis() + ".zip");
        ZipOutputStream zos = new ZipOutputStream(new FileOutputStream(out));
        zipDir(ProfileDatabase.getDbRoot(c), "", zos);
        zos.flush(); zos.close();
        return out;
    }

    private static void zipDir(File dir, String pfx, ZipOutputStream zos) throws Exception {
        File[] list = dir.listFiles(); if (list == null) return;
        byte[] buf = new byte[16384];
        for (File f : list) {
            if (f.getName().endsWith(".tmp")) continue;
            String nm = pfx.isEmpty() ? f.getName() : (pfx + "/" + f.getName());
            if (f.isDirectory()) zipDir(f, nm, zos);
            else {
                zos.putNextEntry(new ZipEntry(nm));
                FileInputStream fis = new FileInputStream(f); int n;
                while ((n = fis.read(buf)) > 0) zos.write(buf, 0, n);
                fis.close(); zos.closeEntry();
            }
        }
    }

    public static int restoreZip(Context c, Uri uri) throws Exception {
        File root = ProfileDatabase.getDbRoot(c);
        InputStream is = c.getContentResolver().openInputStream(uri);
        if (is == null) return 0;
        ZipInputStream zis = new ZipInputStream(new BufferedInputStream(is));
        ZipEntry ze; int cnt = 0; byte[] buf = new byte[16384];
        String canon = root.getCanonicalPath();
        while ((ze = zis.getNextEntry()) != null) {
            String nm = ze.getName(); if (nm == null || nm.contains("..")) continue;
            File out = new File(root, nm);
            if (!out.getCanonicalPath().startsWith(canon)) continue;
            if (ze.isDirectory()) out.mkdirs();
            else {
                File p = out.getParentFile(); if (p != null && !p.exists()) p.mkdirs();
                FileOutputStream fos = new FileOutputStream(out); int n;
                while ((n = zis.read(buf)) > 0) fos.write(buf, 0, n);
                fos.flush(); fos.close(); cnt++;
            }
            zis.closeEntry();
        }
        zis.close();
        return cnt;
    }
}
