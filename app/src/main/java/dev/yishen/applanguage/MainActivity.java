package dev.yishen.applanguage;

import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.graphics.Color;
import android.graphics.drawable.*;
import android.net.Uri;
import android.os.*;
import android.provider.Settings;
import android.text.Editable;
import android.text.SpannableStringBuilder;
import android.text.Spanned;
import android.text.method.LinkMovementMethod;
import android.text.style.ClickableSpan;
import android.text.style.StyleSpan;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.view.*;
import android.widget.*;
import java.text.Collator;
import java.util.*;
import java.util.concurrent.*;

public class MainActivity extends Activity {
    private static final String PERMISSION = "android.permission.CHANGE_CONFIGURATION";
    private static final int INK = 0xff173330, MUTED = 0xff56706a, TEAL = 0xff006b5d,
            MINT = 0xffd4f5e9, PAPER = 0xfff4f8f6;
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private final List<Entry> apps = new ArrayList<>(), visible = new ArrayList<>();
    private final Rows rows = new Rows();
    private SharedPreferences history;
    private TextView banner, count, empty;
    private EditText search;
    private boolean recordedOnly, showSystemApps;
    private final String[] tags = {"", "zh-CN", "zh-TW", "zh-HK", "en-US", "ja-JP", "ko-KR"};
    private final String[] names = {"跟随系统", "简体中文（中国大陆）", "繁體中文（台灣）", "繁體中文（香港）",
            "English (US)", "日本語", "한국어", "更多语言与地区…"};

    private static class Entry {
        String pkg, label;
        boolean systemApp;
        Drawable icon;
    }

    private int dp(int n) { return Math.round(getResources().getDisplayMetrics().density * n); }
    private GradientDrawable background(int color, int radius) {
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(color);
        shape.setCornerRadius(dp(radius));
        return shape;
    }
    private TextView text(String value, int size, int color, boolean bold) {
        TextView t = new TextView(this);
        t.setText(value);
        t.setTextSize(size);
        t.setTextColor(color);
        if (bold) t.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);
        return t;
    }
    private LinearLayout box(int direction) {
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(direction);
        layout.setGravity(Gravity.CENTER_VERTICAL);
        return layout;
    }
    private boolean granted() { return checkSelfPermission(PERMISSION) == PackageManager.PERMISSION_GRANTED; }

    // ADB may grant access while the home screen stays in the foreground.
    private final Runnable checkPermission = new Runnable() {
        @Override public void run() {
            boolean authorized = granted();
            banner.setVisibility(authorized ? View.GONE : View.VISIBLE);
            if (!authorized) banner.postDelayed(this, 1500);
        }
    };

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        history = getSharedPreferences("lastRequest", MODE_PRIVATE);
        LinearLayout root = box(LinearLayout.VERTICAL);
        root.setBackgroundColor(PAPER);
        getWindow().setDecorFitsSystemWindows(false);
        setContentView(root);
        LinearLayout top = box(LinearLayout.HORIZONTAL);
        top.setPadding(0, dp(14), 0, dp(14));
        top.addView(text("应用语言", 28, INK, true), new LinearLayout.LayoutParams(0,-2,1));
        TextView help = text("使用说明", 14, TEAL, true);
        help.setGravity(Gravity.CENTER);
        help.setOnClickListener(v -> instructions());
        top.addView(help, dp(80), dp(48));
        root.addView(top);
        boolean compact = getResources().getConfiguration().screenHeightDp < 480;
        String language = compact ? "" : "系统语言  ·  " + getSystemService(LocaleManager.class)
                .getSystemLocales().get(0).getDisplayName(Locale.CHINA) + "\n";
        banner = text(language + "直接切换需一次 ADB 授权，查看步骤  ›", 15, TEAL, true);
        banner.setBackground(background(MINT, 18));
        banner.setPadding(dp(16),dp(16),dp(16),dp(16));
        banner.setOnClickListener(v -> instructions());
        root.addView(banner);
        if (compact) {
            banner.setPadding(dp(12),dp(8),dp(12),dp(8));
            top.setPadding(0, 0, 0, 0);
        }
        search = new EditText(this);
        search.setSingleLine();
        search.setHint("搜索应用名称或包名");
        search.setHintTextColor(MUTED);
        search.setTextColor(INK);
        search.setTextSize(16);
        search.setPadding(dp(16),0,dp(16),0);
        search.setBackground(background(Color.WHITE, 16));
        LinearLayout.LayoutParams field = new LinearLayout.LayoutParams(-1,dp(52));
        field.topMargin = dp(14);
        root.addView(search, field);
        LinearLayout filters = box(LinearLayout.HORIZONTAL);
        count = text("",14,MUTED,true);
        CheckBox system = filterBox("显示系统应用");
        system.setOnCheckedChangeListener((v, checked) -> { showSystemApps = checked; refresh(); });
        CheckBox recorded = filterBox("仅看有记录");
        recorded.setOnCheckedChangeListener((v, checked) -> { recordedOnly = checked; refresh(); });
        int width = getResources().getConfiguration().screenWidthDp;
        if (width < 360 || getResources().getConfiguration().fontScale > 1.15f) {
            root.addView(count);
            count.setPadding(0, dp(8), 0, 0);
        } else {
            filters.addView(count,new LinearLayout.LayoutParams(0,-2,1));
        }
        system.setPadding(0,0,dp(8),0);
        filters.addView(system,-2,dp(52));
        filters.addView(recorded,-2,dp(52));
        root.addView(filters);
        empty = text("正在读取应用…",16,MUTED,false);
        empty.setGravity(Gravity.CENTER);
        root.addView(empty,-1,dp(72));
        ListView list = new ListView(this);
        list.setDivider(new ColorDrawable(PAPER));
        list.setDividerHeight(dp(6));
        list.setAdapter(rows);
        list.setOnItemClickListener((parent,v,i,id) -> choose(visible.get(i)));
        root.addView(list,new LinearLayout.LayoutParams(-1,0,1));
        LinearLayout footer = box(LinearLayout.HORIZONTAL);
        footer.setGravity(Gravity.CENTER);
        footer.addView(authorLink("yishen@mdashen.com", "mailto:yishen@mdashen.com"));
        footer.addView(text("·", 14, MUTED, false));
        footer.addView(authorLink("GitHub ↗", "https://github.com/yishen-yishen/appLauguage"));
        root.addView(footer);
        root.setOnApplyWindowInsetsListener((view, insets) -> {
            android.graphics.Insets edges = insets.getInsets(WindowInsets.Type.systemBars()
                    | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
            view.setPadding(edges.left + dp(18), edges.top, edges.right + dp(18), edges.bottom);
            footer.setVisibility(insets.isVisible(WindowInsets.Type.ime()) ? View.GONE : View.VISIBLE);
            return WindowInsets.CONSUMED;
        });
        search.addTextChangedListener(new TextWatcher() {
            public void onTextChanged(CharSequence s,int start,int before,int after) { refresh(); }
            public void beforeTextChanged(CharSequence s,int start,int count,int after) {}
            public void afterTextChanged(Editable s) {}
        });
    }

    private TextView authorLink(String label, String address) {
        TextView link = text(label, 13, TEAL, false);
        link.setGravity(Gravity.CENTER);
        link.setMinHeight(dp(48));
        link.setPadding(dp(12), 0, dp(12), 0);
        link.setOnClickListener(v -> {
            Uri uri = Uri.parse(address);
            boolean email = "mailto".equals(uri.getScheme());
            try {
                startActivity(new Intent(email ? Intent.ACTION_SENDTO : Intent.ACTION_VIEW, uri));
            } catch (ActivityNotFoundException | SecurityException failure) {
                Toast.makeText(this, email ? "未找到可用的邮件应用" : "无法打开 GitHub 链接", Toast.LENGTH_SHORT).show();
            }
        });
        return link;
    }

    private CheckBox filterBox(String label) {
        CheckBox box = new CheckBox(this);
        box.setText(label);
        box.setTextSize(14);
        box.setTextColor(TEAL);
        box.setButtonTintList(android.content.res.ColorStateList.valueOf(TEAL));
        return box;
    }

    @Override protected void onResume() {
        super.onResume();
        checkPermission.run();
        worker.execute(() -> {
            PackageManager pm = getPackageManager();
            List<Entry> found = new ArrayList<>();
            Set<String> seen = new HashSet<>();
            Intent launcher = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
            for (ResolveInfo info : pm.queryIntentActivities(launcher, 0)) {
                if (Thread.interrupted()) return;
                Entry e = new Entry();
                e.pkg = info.activityInfo.packageName;
                if (!seen.add(e.pkg) || e.pkg.equals(getPackageName())) continue;
                int flags = info.activityInfo.applicationInfo.flags;
                e.systemApp = (flags & (ApplicationInfo.FLAG_SYSTEM | ApplicationInfo.FLAG_UPDATED_SYSTEM_APP)) != 0;
                e.label = info.loadLabel(pm).toString();
                found.add(e);
            }
            Collator order = Collator.getInstance(Locale.CHINA);
            found.sort((a,b) -> order.compare(a.label,b.label));
            runOnUiThread(() -> {
                apps.clear();
                apps.addAll(found);
                refresh();
            });
        });
    }
    @Override protected void onPause() {
        banner.removeCallbacks(checkPermission);
        super.onPause();
    }
    @Override protected void onDestroy() {
        worker.shutdownNow();
        super.onDestroy();
    }
    private void refresh() {
        String query = search.getText().toString().trim().toLowerCase(Locale.ROOT);
        visible.clear();
        for (Entry e : apps) {
            if (e.systemApp && !showSystemApps) continue;
            if (recordedOnly && !history.contains(e.pkg)) continue;
            if ((e.label+" "+e.pkg).toLowerCase(Locale.ROOT).contains(query)) visible.add(e);
        }
        count.setText(getString(R.string.app_count, visible.size()));
        empty.setText(recordedOnly ? "没有匹配的设置记录" : "没有匹配的应用");
        empty.setVisibility(visible.isEmpty() ? View.VISIBLE : View.GONE);
        rows.notifyDataSetChanged();
    }

    private class Rows extends BaseAdapter {
        public int getCount() { return visible.size(); }
        public Entry getItem(int i) { return visible.get(i); }
        public long getItemId(int i) { return i; }
        public View getView(int i, View recycled, ViewGroup parent) {
            Entry e = getItem(i);
            LinearLayout row = box(LinearLayout.HORIZONTAL);
            row.setBackground(background(Color.WHITE,16));
            row.setPadding(dp(14),dp(13),dp(14),dp(13));
            ImageView icon = new ImageView(MainActivity.this);
            if (e.icon == null) {
                try { e.icon = getPackageManager().getApplicationIcon(e.pkg); }
                catch (PackageManager.NameNotFoundException ignored) {}
            }
            icon.setImageDrawable(e.icon);
            row.addView(icon,dp(42),dp(42));
            LinearLayout details = box(LinearLayout.VERTICAL);
            details.setPadding(dp(14),0,dp(8),0);
            TextView title = text(e.label,16,INK,true);
            title.setSingleLine();
            title.setEllipsize(TextUtils.TruncateAt.END);
            details.addView(title);
            TextView pkg = text(e.pkg,12,MUTED,false);
            pkg.setSingleLine();
            pkg.setEllipsize(TextUtils.TruncateAt.MIDDLE);
            details.addView(pkg);
            String tag = history.getString(e.pkg,null);
            if (tag != null) details.addView(text("上次设置 · " + Locale.forLanguageTag(tag).getDisplayName(Locale.CHINA),13,TEAL,true));
            row.addView(details,new LinearLayout.LayoutParams(0,-2,1));
            row.addView(text("›",24,TEAL,false));
            return row;
        }
    }

    private void instructions() {
        String command = "adb shell pm grant " + getPackageName() + " " + PERMISSION;
        SpannableStringBuilder message = new SpannableStringBuilder(
                "首次使用请通过 ADB 为本工具授权。\n\n在电脑上安装 Android 平台工具（ADB），在手机上开启 USB 调试并连接可信电脑。确认调试后，在电脑终端执行以下命令。\n\n"
                + command + "\n\n若 ADB 授权被拒，请");
        message.append("查看解决方法", new ClickableSpan() {
            @Override public void onClick(View widget) {
                Uri guide = Uri.parse("https://priv-kit.pages.dev/guide/startup-tutorial#coloros");
                try {
                    startActivity(new Intent(Intent.ACTION_VIEW, guide));
                } catch (ActivityNotFoundException | SecurityException failure) {
                    Toast.makeText(MainActivity.this, "无法打开链接，请检查浏览器设置", Toast.LENGTH_SHORT).show();
                }
            }
        }, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        message.append("。\n\n");
        message.append("目标应用需支持相应语言资源。", new StyleSpan(android.graphics.Typeface.BOLD),
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        message.append("上次设置仅为本机操作记录，跟随系统会清除记录。");
        message.append("\n\n设置完成后即可卸载本工具，已设置的应用语言仍会保留。");
        AlertDialog dialog = new AlertDialog.Builder(this).setTitle("单独设置应用语言")
                .setMessage(message)
                .setPositiveButton("复制授权命令",(d,i) -> copy(command)).setNegativeButton("关闭",null).show();
        TextView body = dialog.findViewById(android.R.id.message);
        body.setLinkTextColor(TEAL);
        body.setMovementMethod(LinkMovementMethod.getInstance());
    }

    private void copy(String command) {
        getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("ADB",command));
    }
    private boolean hasLanguagePermission() {
        if (granted()) return true;
        Toast.makeText(this, "请先点击首页的 ADB 授权提示完成授权", Toast.LENGTH_SHORT).show();
        return false;
    }

    private void choose(Entry e) {
        if (!hasLanguagePermission()) return;
        new AlertDialog.Builder(this).setTitle(e.label)
                .setItems(names,(d,i) -> {
                    if (i < tags.length) apply(e,tags[i]);
                    else more(e);
                }).setNeutralButton("应用语言设置",(d,i) -> settings(e))
                .setNegativeButton("取消",null).show();
    }
    private void more(Entry e) {
        TreeMap<String,String> options = new TreeMap<>(Collator.getInstance(Locale.CHINA));
        for (Locale l : Locale.getAvailableLocales()) {
            if (!l.getLanguage().isEmpty() && !l.hasExtensions() && l.getVariant().isEmpty())
                options.put(l.getDisplayName(Locale.CHINA)+" · "+l.toLanguageTag(),l.toLanguageTag());
        }
        String[] labels = options.keySet().toArray(new String[0]);
        new AlertDialog.Builder(this).setTitle("更多语言与地区")
                .setItems(labels,(d,i) -> apply(e,options.get(labels[i]))).show();
    }
    private void settings(Entry e) {
        try {
            startActivity(new Intent(Settings.ACTION_APP_LOCALE_SETTINGS,Uri.parse("package:"+e.pkg)));
        } catch (ActivityNotFoundException | SecurityException failure) {
            Toast.makeText(this, "无法打开该应用的系统语言设置", Toast.LENGTH_SHORT).show();
        }
    }
    private void openApp(Entry e) {
        Intent intent = getPackageManager().getLaunchIntentForPackage(e.pkg);
        if (intent != null) {
            try {
                startActivity(intent);
                return;
            } catch (ActivityNotFoundException | SecurityException failure) {
                android.util.Log.w("AppLanguage", "Launch failed", failure);
            }
        }
        Toast.makeText(this, "无法打开应用，请确认应用仍已安装且可用", Toast.LENGTH_SHORT).show();
    }
    private void apply(Entry e,String tag) {
        if (!hasLanguagePermission()) return;
        try {
            // LocaleManager uses its context's package name. Never load target code.
            Context target = createPackageContext(e.pkg,0);
            target.getSystemService(LocaleManager.class).setApplicationLocales(LocaleList.forLanguageTags(tag));
            SharedPreferences.Editor edit = history.edit();
            if (tag.isEmpty()) edit.remove(e.pkg);
            else edit.putString(e.pkg,tag);
            edit.apply();
            refresh();
            String language = tag.isEmpty() ? "跟随系统" : Locale.forLanguageTag(tag).getDisplayName(Locale.CHINA);
            new AlertDialog.Builder(this).setTitle(e.label)
                    .setMessage("已提交语言偏好：" + language + "。若界面未变化，请重新打开应用并确认已安装对应语言资源。")
                    .setPositiveButton("打开应用",(d,i) -> openApp(e))
                    .setNegativeButton("完成",null).show();
        } catch (PackageManager.NameNotFoundException | RuntimeException failure) {
            android.util.Log.w("AppLanguage","Locale update failed",failure);
            Toast.makeText(this, "语言设置失败，请检查权限或尝试「应用语言设置」", Toast.LENGTH_LONG).show();
        }
    }
}
