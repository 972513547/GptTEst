package io.github.gpttest.timecount;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import java.util.ArrayList;
import java.util.List;

final class Events {
    static final class Event {
        int id, type;
        String name;
        long at, duration;
        boolean pinned, reminder, notified;

        JSONObject encode() throws JSONException {
            return new JSONObject().put("id", id).put("type", type).put("name", name)
                .put("at", at).put("duration", duration).put("pinned", pinned)
                .put("reminder", reminder).put("notified", notified);
        }
    }

    static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("timecount", Context.MODE_PRIVATE);
    }

    static List<Event> all(Context c) {
        List<Event> events = new ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs(c).getString("events", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o == null) continue;
                Event e = new Event();
                e.id = o.optInt("id");
                e.type = o.optInt("type");
                e.name = o.optString("name");
                e.at = o.optLong("at");
                e.duration = o.optLong("duration");
                e.pinned = o.optBoolean("pinned");
                e.reminder = o.optBoolean("reminder");
                e.notified = o.optBoolean("notified");
                if (e.id > 0 && !e.name.isEmpty()) events.add(e);
            }
        } catch (JSONException ignored) { }
        return events;
    }

    private static void write(Context c, List<Event> events) {
        JSONArray arr = new JSONArray();
        try {
            for (Event e : events) arr.put(e.encode());
        } catch (JSONException impossible) { throw new IllegalStateException(impossible); }
        prefs(c).edit().putString("events", arr.toString()).apply();
    }

    static Event find(Context c, int id) {
        for (Event e : all(c)) if (e.id == id) return e;
        return null;
    }

    static void save(Context c, Event event) {
        List<Event> events = all(c);
        if (event.id == 0) {
            event.id = prefs(c).getInt("nextId", 1);
            prefs(c).edit().putInt("nextId", event.id + 1).apply();
        }
        events.removeIf(e -> e.id == event.id);
        events.add(event);
        write(c, events);
    }

    static void delete(Context c, int id) {
        List<Event> events = all(c);
        events.removeIf(e -> e.id == id);
        write(c, events);
    }
}
