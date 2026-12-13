package io.github.gpttest.timecount;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public final class ClockChangedReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c, Intent intent) {
        Reminders.restore(c);
    }
}
