package io.github.gpttest.timecount;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public final class AlarmReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c, Intent intent) {
        Events.Event event = Events.find(c, intent.getIntExtra("id", 0));
        if (event != null) {
            if (event.at > System.currentTimeMillis()) Reminders.schedule(c, event);
            else Reminders.notifyIfDue(c, event);
        }
        CountdownWidget.refresh(c);
    }
}
