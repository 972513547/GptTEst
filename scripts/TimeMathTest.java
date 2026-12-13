package io.github.gpttest.timecount;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;

public final class TimeMathTest {
    static void eq(Object expected, Object actual) {
        if (!expected.equals(actual)) throw new AssertionError("expected " + expected + " but got " + actual);
    }
    public static void main(String[] args) {
        eq(3723000L, TimeMath.duration(1, 2, 3));
        eq("00:00:01", TimeMath.display(TimeMath.DURATION, 2001, 2000));
        eq("00:00:00", TimeMath.display(TimeMath.DURATION, 2000, 2001));
        eq("00:00:01", TimeMath.display(TimeMath.ELAPSED, 1000, 2999));
        eq("1 天  00:00:00", TimeMath.clock(86399999, true));
        eq("2 天  01:01:01", TimeMath.clock(176461000, false));
        eq(0L, TimeMath.timestamp(LocalDate.of(1970, 1, 1), LocalTime.of(8, 0), ZoneId.of("Asia/Shanghai")));
        try { TimeMath.duration(1, 60, 0); throw new AssertionError("accepted 60 minutes"); }
        catch (IllegalArgumentException expected) {}
        System.out.println("8 countdown checks passed");
    }
}
