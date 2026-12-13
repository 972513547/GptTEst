package io.github.gpttest.timecount;

import android.Manifest;
import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;

final class Reminders {
    private static final String CHANNEL = "countdown";

    static PendingIntent openApp(Context c) {
        Intent i = new Intent(c, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        return PendingIntent.getActivity(c, 0, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static PendingIntent pending(Context c, int id) {
        Intent i = new Intent(c, AlarmReceiver.class).putExtra("id", id);
        return PendingIntent.getBroadcast(c, id, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    static boolean exactAllowed(Context c) {
        return Build.VERSION.SDK_INT < 31 || c.getSystemService(AlarmManager.class).canScheduleExactAlarms();
    }

    static void cancel(Context c, int id) {
        c.getSystemService(AlarmManager.class).cancel(pending(c, id));
        c.getSystemService(NotificationManager.class).cancel(id);
    }

    // Every active timer gets an expiry update for its widget, even if its notification is off.
    static void schedule(Context c, Events.Event e) {
        AlarmManager am = c.getSystemService(AlarmManager.class);
        PendingIntent pi = pending(c, e.id);
        am.cancel(pi);
        if (e.type == TimeMath.ELAPSED || e.at <= System.currentTimeMillis()) return;
        if (exactAllowed(c)) {
            try {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, e.at, pi);
                return;
            } catch (SecurityException permissionChanged) { }
        }
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, e.at, pi);
    }

    static void restore(Context c) {
        long now = System.currentTimeMillis();
        for (Events.Event e : Events.all(c)) {
            if (e.at > now) schedule(c, e);
            else if (now - e.at <= 24 * 60 * 60_000L) notifyIfDue(c, e);
        }
        CountdownWidget.refresh(c);
    }

    static void notifyIfDue(Context c, Events.Event e) {
        if (!e.reminder || e.notified || e.type == TimeMath.ELAPSED || e.at > System.currentTimeMillis()) return;
        if (Build.VERSION.SDK_INT >= 33 &&
            c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return;
        NotificationManager nm = c.getSystemService(NotificationManager.class);
        if (!nm.areNotificationsEnabled()) return;
        nm.createNotificationChannel(new NotificationChannel(CHANNEL, "倒计时到期", NotificationManager.IMPORTANCE_HIGH));
        Notification n = new Notification.Builder(c, CHANNEL).setSmallIcon(R.drawable.ic_notice)
            .setContentTitle(e.name).setContentText("倒计时已结束").setContentIntent(openApp(c))
            .setAutoCancel(true).setCategory(Notification.CATEGORY_REMINDER).build();
        nm.notify(e.id, n);
        e.notified = true;
        Events.save(c, e);
    }
}
