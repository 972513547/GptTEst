package io.github.gpttest.timecount;

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.os.SystemClock;
import android.view.View;
import android.widget.RemoteViews;

public final class CountdownWidget extends AppWidgetProvider {
    @Override public void onUpdate(Context c, AppWidgetManager manager, int[] ids) {
        update(c, manager, ids);
    }

    static void refresh(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        update(c, m, m.getAppWidgetIds(new ComponentName(c, CountdownWidget.class)));
    }

    private static void update(Context c, AppWidgetManager m, int[] ids) {
        if (ids.length == 0) return;
        long now = System.currentTimeMillis();
        Events.Event next = null;
        for (Events.Event e : Events.all(c)) {
            if (e.type != TimeMath.ELAPSED && e.at > now && (next == null || next.at > e.at)) next = e;
        }
        RemoteViews view = new RemoteViews(c.getPackageName(), R.layout.countdown_widget);
        view.setOnClickPendingIntent(R.id.widget_root, Reminders.openApp(c));
        view.setTextViewText(R.id.widget_title, next == null ? c.getString(R.string.widget_empty) : next.name);
        long left = next == null ? 0 : next.at - now;
        // Use the host's ticking clock for the last day; for longer times, avoid very long hour values.
        boolean tick = next != null && left < 86400000L;
        view.setViewVisibility(R.id.widget_clock, tick ? View.VISIBLE : View.GONE);
        view.setViewVisibility(R.id.widget_hint, tick ? View.GONE : View.VISIBLE);
        view.setTextViewText(R.id.widget_hint, next == null ? c.getString(R.string.widget_hint) :
            "到期：" + java.time.format.DateTimeFormatter.ofPattern("MM-dd HH:mm").format(
                java.time.Instant.ofEpochMilli(next.at).atZone(java.time.ZoneId.systemDefault())));
        if (tick) {
            view.setChronometerCountDown(R.id.widget_clock, true);
            view.setChronometer(R.id.widget_clock, SystemClock.elapsedRealtime() + left, null, true);
        }
        m.updateAppWidget(ids, view);
    }
}
