package io.github.gpttest.timecount;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.text.InputFilter;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.PopupMenu;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

public final class MainActivity extends Activity {
    private static final String[] TYPES = {"日期倒计时", "时长倒计时", "正计时"};
    private static final String[] THEMES = {"跟随系统", "浅色", "深色"};
    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd  HH:mm");
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final List<ClockRow> clocks = new ArrayList<>();
    private int filter;
    private boolean dark;
    private int background, surface, ink, secondary, accent, soft, line;
    private LinearLayout root, content, filters, cards;
    private ScrollView scroller;
    private TextView heroTime, heroLabel;
    private Events.Event featured;
    private final Runnable ticker = new Runnable() {
        @Override public void run() {
            tick();
            handler.postDelayed(this, 1000L - System.currentTimeMillis() % 1000L);
        }
    };

    private record ClockRow(Events.Event event, TextView reading, TextView state) {}

    @Override public void onCreate(Bundle state) {
        int theme = Events.prefs(this).getInt("theme", 0);
        dark = theme == 2 || (theme == 0 &&
            (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES);
        setTheme(dark ? android.R.style.Theme_Material_NoActionBar : android.R.style.Theme_Material_Light_NoActionBar);
        super.onCreate(state);
        if (state != null) filter = state.getInt("filter");
        background = dark ? 0xFF101A18 : 0xFFF3F7F5;
        surface = dark ? 0xFF1A2724 : 0xFFFFFFFF;
        ink = dark ? 0xFFF0F8F5 : 0xFF132723;
        secondary = dark ? 0xFFA4BFB7 : 0xFF4C665F;
        accent = dark ? 0xFF8EDCC8 : 0xFF17685E;
        soft = dark ? 0xFF23443A : 0xFFDAF0E8;
        line = dark ? 0xFF32443F : 0xFFDFE9E4;
        getWindow().setStatusBarColor(background);
        getWindow().setNavigationBarColor(background);
        getWindow().getDecorView().setSystemUiVisibility(dark ? 0 :
            View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR | View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
        root = column();
        root.setBackgroundColor(background);
        setContentView(root);
        root.setOnApplyWindowInsetsListener((v, insets) -> {
            // Android 15+ enforces edge-to-edge for this target SDK.
            if (Build.VERSION.SDK_INT >= 35) {
                android.graphics.Insets x = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                v.setPadding(x.left, x.top, x.right, x.bottom);
            }
            return insets;
        });
        root.requestApplyInsets();
        buildLayout();
        render();
    }

    @Override protected void onSaveInstanceState(Bundle out) {
        out.putInt("filter", filter);
        super.onSaveInstanceState(out);
    }

    @Override protected void onResume() {
        super.onResume();
        Reminders.restore(this);
        render();
        handler.removeCallbacks(ticker);
        handler.post(ticker);
    }

    @Override protected void onPause() {
        handler.removeCallbacks(ticker);
        super.onPause();
    }

    private int dp(float n) { return Math.round(n * getResources().getDisplayMetrics().density); }
    private LinearLayout column() { LinearLayout v = new LinearLayout(this); v.setOrientation(LinearLayout.VERTICAL); return v; }
    private LinearLayout row() { LinearLayout v = new LinearLayout(this); v.setGravity(Gravity.CENTER_VERTICAL); return v; }
    private void pad(View v, int a, int b, int c, int d) { v.setPadding(dp(a), dp(b), dp(c), dp(d)); }

    private TextView text(String value, float size, int color, boolean medium) {
        TextView t = new TextView(this);
        t.setText(value);
        t.setTextSize(size);
        t.setTextColor(color);
        if (medium) t.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL));
        return t;
    }

    private GradientDrawable fill(int color, int radius) {
        GradientDrawable d = new GradientDrawable();
        d.setCornerRadius(dp(radius));
        d.setColor(color);
        return d;
    }

    private void ripple(View v, int color, int radius) {
        v.setBackground(new RippleDrawable(ColorStateList.valueOf(dark ? 0x30FFFFFF : 0x2417685E),
            fill(color, radius), fill(0xFFFFFFFF, radius)));
    }

    private TextView button(String label, int fg, int bg, Runnable action) {
        TextView v = text(label, 14, fg, true);
        v.setGravity(Gravity.CENTER);
        v.setMinHeight(dp(48));
        pad(v, 13, 4, 13, 4);
        ripple(v, bg, 18);
        v.setOnClickListener(w -> action.run());
        v.setFocusable(true);
        return v;
    }

    private void space(LinearLayout parent, int size) {
        parent.addView(new View(this), new LinearLayout.LayoutParams(1, dp(size)));
    }

    private void buildLayout() {
        LinearLayout top = row();
        pad(top, 20, 8, 16, 6);
        top.addView(text("时序", 27, ink, true), new LinearLayout.LayoutParams(0, -2, 1f));
        TextView settings = button("设置", accent, soft, this::settings);
        top.addView(settings);
        root.addView(top);

        scroller = new ScrollView(this);
        scroller.setFillViewport(true);
        scroller.setClipToPadding(false);
        root.addView(scroller, new LinearLayout.LayoutParams(-1, 0, 1f));
        content = column();
        pad(content, 20, 12, 20, 24);
        scroller.addView(content, new ScrollView.LayoutParams(-1, -2));

        LinearLayout hero = column();
        GradientDrawable gradient = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
            new int[]{0xFF123C36, 0xFF17685E});
        gradient.setCornerRadius(dp(26));
        hero.setBackground(gradient);
        pad(hero, 22, 22, 22, 24);
        TextView over = text("时  间  面  板", 12, 0xFFBFEFE1, true);
        hero.addView(over);
        space(hero, 10);
        heroTime = text("", 32, 0xFFFFFFFF, true);
        hero.addView(heroTime);
        space(hero, 6);
        heroLabel = text("", 14, 0xFFE2F7EF, false);
        hero.addView(heroLabel);
        content.addView(hero);

        space(content, 20);
        LinearLayout heading = row();
        heading.addView(text("我的计时", 21, ink, true), new LinearLayout.LayoutParams(0, -2, 1));
        TextView add = button("＋ 新建", dark ? 0xFF102D26 : 0xFFFFFFFF, accent, () -> editor(null));
        heading.addView(add);
        content.addView(heading);
        space(content, 8);
        filters = row();
        content.addView(filters);
        space(content, 12);
        cards = column();
        content.addView(cards);
    }

    private void render() {
        if (cards == null) return;
        filters.removeAllViews();
        String[] labels = {"全部", "倒计时", "正计时"};
        for (int i = 0; i < labels.length; i++) {
            int choice = i;
            TextView chip = button(labels[i], i == filter ? accent : secondary,
                i == filter ? soft : surface, () -> { filter = choice; render(); });
            chip.setSelected(i == filter);
            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(0, -2, 1);
            if (i > 0) params.leftMargin = dp(7);
            filters.addView(chip, params);
        }
        cards.removeAllViews();
        clocks.clear();
        List<Events.Event> events = Events.all(this);
        long now = System.currentTimeMillis();
        featured = null;
        for (Events.Event e : events) {
            if (e.type != TimeMath.ELAPSED && e.at > now && (featured == null || e.at < featured.at))
                featured = e;
        }
        events.sort(Comparator.<Events.Event>comparingInt(e -> e.pinned ? 0 : 1)
            .thenComparingInt(e -> e.type != TimeMath.ELAPSED && e.at <= now ? 1 : 0)
            .thenComparingLong(e -> e.type == TimeMath.ELAPSED ? Long.MAX_VALUE : e.at)
            .thenComparingInt(e -> -e.id));
        for (Events.Event e : events) {
            if (filter == 1 && e.type == TimeMath.ELAPSED || filter == 2 && e.type != TimeMath.ELAPSED) continue;
            addCard(e);
        }
        if (clocks.isEmpty()) {
            LinearLayout empty = column();
            empty.setBackground(fill(surface, 20));
            pad(empty, 18, 20, 18, 20);
            empty.addView(text(events.isEmpty() ? "还没有计时" : "这个分类还没有计时", 16, ink, true));
            space(empty, 5);
            empty.addView(text("点击「新建」，添加想纪念的日子或开始一个计时。", 14, secondary, false));
            cards.addView(empty);
        }
        tick();
    }

    private void addCard(Events.Event event) {
        LinearLayout card = column();
        GradientDrawable edge = fill(surface, 22);
        edge.setStroke(dp(1), line);
        card.setBackground(edge);
        pad(card, 16, 9, 12, 13);
        LinearLayout titleRow = row();
        TextView title = text(event.name, 18, ink, true);
        titleRow.addView(title, new LinearLayout.LayoutParams(0, -2, 1));
        TextView menu = text("⋯", 23, accent, true);
        menu.setContentDescription(event.name + "的操作");
        menu.setMinWidth(dp(48));
        menu.setMinHeight(dp(48));
        menu.setGravity(Gravity.CENTER);
        ripple(menu, soft, 18);
        menu.setOnClickListener(v -> actions(v, event));
        menu.setFocusable(true);
        titleRow.addView(menu);
        card.addView(titleRow);
        TextView reading = text("", 26, accent, true);
        reading.setTypeface(Typeface.MONOSPACE, Typeface.BOLD);
        card.addView(reading);
        space(card, 5);
        TextView state = text("", 12, secondary, false);
        card.addView(state);
        title.setOnClickListener(v -> editor(event));
        title.setFocusable(true);
        clocks.add(new ClockRow(event, reading, state));
        cards.addView(card);
        space(cards, 9);
    }

    private void tick() {
        long now = System.currentTimeMillis();
        if (featured != null && featured.at <= now) {
            featured = null;
            for (Events.Event e : Events.all(this)) {
                if (e.type != TimeMath.ELAPSED && e.at > now && (featured == null || e.at < featured.at)) featured = e;
            }
        }
        if (featured == null) {
            setIfChanged(heroTime, "没有待到期的计时");
            setIfChanged(heroLabel, "把重要的时刻，留给时序。");
        } else {
            setIfChanged(heroTime, TimeMath.display(featured.type, featured.at, now));
            setIfChanged(heroLabel, "最近到期  ·  " + featured.name);
        }
        for (ClockRow item : clocks) {
            Events.Event e = item.event();
            boolean done = e.type != TimeMath.ELAPSED && e.at <= now;
            setIfChanged(item.reading(), done ? "已结束" : TimeMath.display(e.type, e.at, now));
            String when = localTime(e.at).format(DATE_TIME);
            setIfChanged(item.state(), (e.pinned ? "置顶  ·  " : "") + TYPES[e.type] + "  ·  " + when
                + (e.reminder && !done ? "  ·  提醒" : ""));
        }
    }

    private static void setIfChanged(TextView t, String value) {
        if (!value.contentEquals(t.getText())) t.setText(value);
    }

    private LocalDateTime localTime(long value) {
        return Instant.ofEpochMilli(value).atZone(ZoneId.systemDefault()).toLocalDateTime();
    }

    private void actions(View anchor, Events.Event source) {
        Events.Event current = Events.find(this, source.id);
        if (current == null) return;
        PopupMenu m = new PopupMenu(this, anchor);
        m.getMenu().add("编辑").setOnMenuItemClickListener(x -> { editor(current); return true; });
        m.getMenu().add(current.pinned ? "取消置顶" : "置顶").setOnMenuItemClickListener(x -> {
            current.pinned = !current.pinned; Events.save(this, current); render(); return true;
        });
        if (current.type == TimeMath.DURATION) m.getMenu().add("重新开始").setOnMenuItemClickListener(x -> {
            current.at = System.currentTimeMillis() + current.duration;
            current.notified = false;
            saveAndSchedule(current);
            return true;
        });
        m.getMenu().add("删除").setOnMenuItemClickListener(x -> {
            new AlertDialog.Builder(this).setTitle("删除此计时？").setMessage(current.name)
                .setNegativeButton("取消", null).setPositiveButton("删除", (d, which) -> {
                    Events.delete(this, current.id);
                    Reminders.cancel(this, current.id);
                    CountdownWidget.refresh(this);
                    render();
                }).show();
            return true;
        });
        m.show();
    }

    private void settings() {
        String[] items = Build.VERSION.SDK_INT >= 31 ?
            new String[]{"外观", "通知设置", Reminders.exactAllowed(this) ? "精确提醒（已允许）" : "允许精确提醒"} :
            new String[]{"外观", "通知设置"};
        new AlertDialog.Builder(this).setTitle("设置").setItems(items, (d, index) -> {
            if (index == 0) new AlertDialog.Builder(this).setTitle("外观")
                .setSingleChoiceItems(THEMES, Events.prefs(this).getInt("theme", 0), (dialog, position) -> {
                    Events.prefs(this).edit().putInt("theme", position).apply();
                    dialog.dismiss();
                    recreate();
                }).setNegativeButton("取消", null).show();
            else if (index == 1) launchSetting(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, getPackageName()));
            else if (Build.VERSION.SDK_INT >= 31) launchSetting(new Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                Uri.fromParts("package", getPackageName(), null)));
        }).setNegativeButton("关闭", null).show();
    }

    private void launchSetting(Intent i) {
        try { startActivity(i); }
        catch (android.content.ActivityNotFoundException e) { Toast.makeText(this, "请在系统设置中调整权限", Toast.LENGTH_SHORT).show(); }
    }

    private EditText number(String hint, int maxDigits) {
        EditText e = new EditText(this);
        e.setInputType(InputType.TYPE_CLASS_NUMBER);
        e.setFilters(new InputFilter[]{new InputFilter.LengthFilter(maxDigits)});
        e.setHint(hint);
        e.setContentDescription(hint);
        return e;
    }

    private int getNumber(EditText e) {
        String value = e.getText().toString();
        return value.isEmpty() ? 0 : Integer.parseInt(value);
    }

    private void editor(Events.Event event) {
        final int initialType = event == null ? TimeMath.DATE : event.type;
        LinearLayout form = column();
        pad(form, 22, 6, 22, 8);
        ScrollView wrap = new ScrollView(this);
        wrap.addView(form);
        EditText name = new EditText(this);
        name.setText(event == null ? "" : event.name);
        name.setHint("计时名称");
        name.setSingleLine(true);
        name.setFilters(new InputFilter[]{new InputFilter.LengthFilter(60)});
        form.addView(name);
        space(form, 8);
        Spinner type = new Spinner(this);
        ArrayAdapter<String> adapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, TYPES);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        type.setAdapter(adapter);
        type.setSelection(initialType);
        type.setContentDescription("计时类型");
        form.addView(type);
        space(form, 8);
        LocalDateTime t0 = LocalDateTime.now();
        LocalDateTime[] selected = {event != null && event.type != TimeMath.DURATION ? localTime(event.at) :
            (initialType == TimeMath.ELAPSED ? t0 : t0.plusDays(1))};
        LinearLayout calendar = column();
        TextView day = button("", accent, soft, () -> {});
        TextView time = button("", accent, soft, () -> {});
        Runnable refreshDates = () -> {
            day.setText("日期  " + selected[0].toLocalDate());
            time.setText("时间  " + selected[0].toLocalTime().format(DateTimeFormatter.ofPattern("HH:mm")));
        };
        day.setOnClickListener(v -> {
            LocalDate date = selected[0].toLocalDate();
            new DatePickerDialog(this, (picker, year, month, d) -> {
                selected[0] = LocalDateTime.of(LocalDate.of(year, month + 1, d), selected[0].toLocalTime());
                refreshDates.run();
            }, date.getYear(), date.getMonthValue() - 1, date.getDayOfMonth()).show();
        });
        time.setOnClickListener(v -> {
            LocalTime value = selected[0].toLocalTime();
            new TimePickerDialog(this, (picker, hour, minute) -> {
                selected[0] = LocalDateTime.of(selected[0].toLocalDate(), LocalTime.of(hour, minute));
                refreshDates.run();
            }, value.getHour(), value.getMinute(), true).show();
        });
        refreshDates.run();
        calendar.addView(day);
        space(calendar, 5);
        calendar.addView(time);
        form.addView(calendar);

        LinearLayout amounts = row();
        EditText hour = number("时", 4), minute = number("分", 2), second = number("秒", 2);
        for (EditText x : new EditText[]{hour, minute, second}) amounts.addView(x, new LinearLayout.LayoutParams(0, -2, 1));
        if (event != null && event.type == TimeMath.DURATION) {
            long total = event.duration / 1000;
            hour.setText(Long.toString(total / 3600));
            minute.setText(Long.toString(total / 60 % 60));
            second.setText(Long.toString(total % 60));
        } else minute.setText("5");
        form.addView(amounts);
        space(form, 8);
        Switch remind = new Switch(this);
        remind.setText("到期通知");
        remind.setChecked(event == null || event.reminder);
        form.addView(remind);
        TextView tip = text("", 13, secondary, false);
        form.addView(tip);
        int[] prior = {initialType};
        java.util.function.IntConsumer update = mode -> {
            if (mode == TimeMath.ELAPSED && prior[0] != mode && selected[0].isAfter(LocalDateTime.now())) {
                selected[0] = LocalDateTime.now().withSecond(0).withNano(0);
                refreshDates.run();
            } else if (mode == TimeMath.DATE && prior[0] == TimeMath.ELAPSED && selected[0].isBefore(LocalDateTime.now())) {
                selected[0] = LocalDateTime.now().plusDays(1).withSecond(0).withNano(0);
                refreshDates.run();
            }
            prior[0] = mode;
            calendar.setVisibility(mode == TimeMath.DURATION ? View.GONE : View.VISIBLE);
            amounts.setVisibility(mode == TimeMath.DURATION ? View.VISIBLE : View.GONE);
            remind.setVisibility(mode == TimeMath.ELAPSED ? View.GONE : View.VISIBLE);
            tip.setText(mode == TimeMath.DURATION ? "分钟、秒各填 0–59。更改时长会重新开始。" :
                (mode == TimeMath.ELAPSED ? "从过去的日期开始，显示已过去的时间。" : "按当前设备时区选择到期时间。"));
        };
        update.accept(initialType);
        type.setOnItemSelectedListener(new android.widget.AdapterView.OnItemSelectedListener() {
            @Override public void onNothingSelected(android.widget.AdapterView<?> parent) {}
            @Override public void onItemSelected(android.widget.AdapterView<?> parent, View v, int position, long id) { update.accept(position); }
        });
        AlertDialog dialog = new AlertDialog.Builder(this).setTitle(event == null ? "新建计时" : "编辑计时")
            .setView(wrap).setNegativeButton("取消", null).setPositiveButton("保存", null).create();
        dialog.show();
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
            String label = name.getText().toString().trim();
            if (label.isEmpty()) { name.setError("请输入名称"); name.requestFocus(); return; }
            int mode = type.getSelectedItemPosition();
            long now = System.currentTimeMillis();
            long duration = 0;
            long at;
            if (mode == TimeMath.DURATION) {
                try { duration = TimeMath.duration(getNumber(hour), getNumber(minute), getNumber(second)); }
                catch (IllegalArgumentException e) { tip.setText("请检查时长：分钟、秒不能超过 59。"); return; }
                if (duration == 0) { tip.setText("请输入大于 0 的时长。"); return; }
                at = event != null && event.type == mode && event.duration == duration ? event.at : now + duration;
            } else {
                at = TimeMath.timestamp(selected[0].toLocalDate(), selected[0].toLocalTime().withSecond(0).withNano(0), ZoneId.systemDefault());
                if (mode == TimeMath.DATE && at <= now && !(event != null && event.at == at && event.type == mode)) {
                    tip.setText("请选择未来的到期时间。"); return;
                }
                if (mode == TimeMath.ELAPSED && at > now) { tip.setText("正计时不能从未来开始。"); return; }
            }
            Events.Event priorEvent = event == null ? null : Events.find(this, event.id);
            Events.Event next = new Events.Event();
            next.id = event == null ? 0 : event.id;
            next.pinned = event != null && event.pinned;
            next.name = label;
            next.at = at;
            next.type = mode;
            next.duration = duration;
            next.reminder = mode != TimeMath.ELAPSED && remind.isChecked();
            next.notified = (priorEvent != null && priorEvent.at == at && priorEvent.notified) || at <= now;
            if (filter == 1 && mode == TimeMath.ELAPSED || filter == 2 && mode != TimeMath.ELAPSED) filter = 0;
            dialog.dismiss();
            saveAndSchedule(next);
            if (next.reminder && next.at > now && Build.VERSION.SDK_INT >= 33 &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 11);
            }
        });
    }

    private void saveAndSchedule(Events.Event event) {
        Events.save(this, event);
        Reminders.cancel(this, event.id);
        Reminders.schedule(this, event);
        CountdownWidget.refresh(this);
        render();
    }
}
