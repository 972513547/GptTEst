package io.github.gpttest.timecount;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.Locale;

final class TimeMath {
    static final int DATE = 0, DURATION = 1, ELAPSED = 2;

    private TimeMath() {}

    static long timestamp(LocalDate date, LocalTime time, ZoneId zone) {
        return date.atTime(time).atZone(zone).toInstant().toEpochMilli();
    }

    static long duration(int hours, int minutes, int seconds) {
        if (hours < 0 || hours > 9999 || minutes < 0 || minutes > 59 || seconds < 0 || seconds > 59)
            throw new IllegalArgumentException();
        return (hours * 3600L + minutes * 60L + seconds) * 1000L;
    }

    static String clock(long positiveMillis, boolean roundUp) {
        long ms = Math.max(0, positiveMillis);
        long s = ms / 1000L + (roundUp && ms % 1000 != 0 ? 1 : 0);
        long days = s / 86400;
        String hms = String.format(Locale.ROOT, "%02d:%02d:%02d", s / 3600 % 24, s / 60 % 60, s % 60);
        return days == 0 ? hms : days + " 天  " + hms;
    }

    static String display(int type, long at, long now) {
        return clock(type == ELAPSED ? now - at : at - now, type != ELAPSED);
    }
}
