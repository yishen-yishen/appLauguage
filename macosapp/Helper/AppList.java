import android.content.Context;
import android.content.Intent;
import android.content.pm.*;
import android.content.res.Resources;
import android.graphics.*;
import android.graphics.drawable.Drawable;
import android.os.*;
import android.util.Base64;
import java.io.*;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import java.util.HashSet;

// Short-lived shell process. Only reads launcher metadata for the current Android user.
public final class AppList {
    private static Bitmap render(Drawable drawable) {
        Bitmap bitmap = Bitmap.createBitmap(80, 80, Bitmap.Config.ARGB_8888);
        drawable.setBounds(0, 0, 80, 80);
        drawable.draw(new Canvas(bitmap));
        return bitmap;
    }

    // Some OEM launchers return the generic Android icon even for an app with a valid icon ID.
    private static Bitmap load(ResolveInfo info, PackageManager pm, Bitmap placeholder) {
        ApplicationInfo app = info.activityInfo.applicationInfo;
        String resource = "ic_launcher";
        // A launcher activity may have no icon of its own. Prefer its packaged app
        // bitmap before accepting a vendor-supplied placeholder in that case.
        if (app.sourceDir != null && info.activityInfo.icon == 0 &&
                (app.flags & ApplicationInfo.FLAG_SYSTEM) == 0) {
            Bitmap packaged = legacyIcon(app.sourceDir, resource);
            if (packaged != null) return packaged;
        }
        try {
            Resources resources = pm.getResourcesForApplication(app);
            int[] ids = { info.getIconResource(), info.activityInfo.icon, app.icon };
            HashSet<Integer> tried = new HashSet<>();
            for (int id : ids) {
                if (id == 0 || !tried.add(id)) continue;
                try {
                    resource = resources.getResourceEntryName(id);
                    Bitmap icon = render(resources.getDrawableForDensity(id, 320, null));
                    if (placeholder == null || !icon.sameAs(placeholder)) return icon;
                } catch (RuntimeException ignored) {}
            }
        } catch (PackageManager.NameNotFoundException | RuntimeException ignored) {}
        try {
            Bitmap icon = render(info.loadIcon(pm));
            if (placeholder == null || !icon.sameAs(placeholder)) return icon;
        } catch (RuntimeException ignored) {}
        return legacyIcon(app.sourceDir, resource);
    }

    // Fall back to the packaged launcher bitmap if Android cannot inflate an adaptive icon.
    static Bitmap legacyIcon(String apk, String resource) {
        try (ZipFile zip = new ZipFile(apk)) {
            for (String name : new String[]{resource, "ic_launcher", "ic_launcher_round"}) {
                for (String density : new String[]{"xxhdpi", "xhdpi", "xxxhdpi", "hdpi", "mdpi"}) {
                    for (String type : new String[]{"mipmap", "drawable"}) {
                        String path = "res/" + type + "-" + density + "-v4/" + name;
                        for (String extension : new String[]{".png", ".webp"}) {
                            ZipEntry entry = zip.getEntry(path + extension);
                            if (entry == null || entry.getSize() > 1048576) continue;
                            try (InputStream stream = zip.getInputStream(entry)) {
                                BitmapFactory.Options bounds = new BitmapFactory.Options();
                                bounds.inJustDecodeBounds = true;
                                BitmapFactory.decodeStream(stream, null, bounds);
                                if (bounds.outWidth <= 0 || bounds.outHeight <= 0 ||
                                        bounds.outWidth > 1024 || bounds.outHeight > 1024) continue;
                            }
                            try (InputStream stream = zip.getInputStream(entry)) {
                                Bitmap bitmap = BitmapFactory.decodeStream(stream);
                                if (bitmap != null) return Bitmap.createScaledBitmap(bitmap, 80, 80, true);
                            }
                        }
                    }
                }
            }
        } catch (IOException | RuntimeException ignored) {}
        return null;
    }

    private static String icon(ResolveInfo info, PackageManager pm, Bitmap placeholder) {
        try {
            Bitmap bitmap = load(info, pm, placeholder);
            if (bitmap == null) return "";
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out);
            return Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP);
        } catch (RuntimeException | LinkageError ex) { return ""; }
    }

    public static void main(String[] args) throws Exception {
        Looper.prepareMainLooper();
        Class<?> type = Class.forName("android.app.ActivityThread");
        Object thread = type.getMethod("systemMain").invoke(null);
        Context context = (Context) type.getMethod("getSystemContext").invoke(thread);
        int user = Integer.parseInt(args[0]);
        if (user != 0) {
            UserHandle handle = UserHandle.getUserHandleForUid(user * 100000);
            context = (Context) Context.class.getMethod("createContextAsUser", UserHandle.class, int.class)
                    .invoke(context, handle, 0);
        }
        PackageManager pm = context.getPackageManager();
        Intent intent = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
        boolean labelsOnly = args.length > 1 && args[1].equals("labels");
        Bitmap placeholder = null;
        if (!labelsOnly) {
            try { placeholder = render(pm.getDefaultActivityIcon()); }
            catch (RuntimeException | LinkageError ignored) {}
        }
        HashSet<String> seen = new HashSet<>();
        for (ResolveInfo info : pm.queryIntentActivities(intent, 0)) {
            String pkg = info.activityInfo.packageName;
            if (!seen.add(pkg)) continue;
            int flags = info.activityInfo.applicationInfo.flags;
            boolean system = (flags & (ApplicationInfo.FLAG_SYSTEM | ApplicationInfo.FLAG_UPDATED_SYSTEM_APP)) != 0;
            String name = pkg;
            try { name = info.loadLabel(pm).toString().replaceAll("[\\p{Cntrl}]", " "); }
            catch (RuntimeException ignored) {}
            String png = labelsOnly ? "" : icon(info, pm, placeholder);
            System.out.println("APP\t"+pkg+"\t"+(system ? 1 : 0)+"\t"+name+"\t"+png);
        }
    }
}
