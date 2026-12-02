package qipad.star;

/**
 * The pad timer's rules: how many minutes the settings ask for, when a countdown has ended too late to act on, when
 * the timer may switch the pad off, and which countdown is the current one.
 *
 * The settings come from "hmgapid setting-get qipad-star", which prints only the values saved on the mod's settings
 * page, or {} before the first save (the defaults in settings.json are not merged in). The settings page saves
 * {"timer": true|false, "timer_minutes": N}, with timer_minutes left out when its field is empty.
 */
final class PadTimer {
    static final int DEFAULT_MINUTES = 30;
    static final int MAX_MINUTES = 60;
    /** A countdown that ends more than this long after its due time (the head unit slept, the car was off) is dropped. */
    static final long LATE_MS = 120_000L;

    private PadTimer() {}

    /** Minutes to count down after a star press turns the pad on; 0 = no timer. */
    static int minutes(String settingsJson) {
        if (settingsJson == null) return 0;
        String on = value(settingsJson, "timer");
        if (!"true".equals(on)) return 0;
        String m = value(settingsJson, "timer_minutes");
        if (m == null || !m.matches("-?\\d{1,9}")) return DEFAULT_MINUTES;
        int n = Integer.parseInt(m);
        return n <= 0 ? 0 : Math.min(n, MAX_MINUTES);
    }

    /**
     * True when hmgapid answered with a settings object ({} before the first save). Empty output or other text means the
     * settings could not be read (hmgapid not running or busy), which is not the same as the timer being off.
     */
    static boolean settingsRead(String raw) {
        return raw != null && raw.trim().startsWith("{");
    }

    /** True when the countdown ended more than LATE_MS after it was due (wall clock). */
    static boolean tooLate(long dueWallMs, long nowWallMs) {
        return nowWallMs - dueWallMs > LATE_MS;
    }

    /** The timer switches the pad off only when it reads on (2). */
    static boolean shouldSwitchOff(int padValue) {
        return padValue == 2;
    }

    /**
     * The raw value of a top-level "key": its true/false word or its number, or null when the key isn't there. The key
     * must be whole (a quote right before it), so "no_timer" is not "timer".
     */
    private static String value(String json, String key) {
        String quoted = "\"" + key + "\"";
        int from = 0;
        while (true) {
            int i = json.indexOf(quoted, from);
            if (i < 0) return null;
            int j = i + quoted.length();
            while (j < json.length() && Character.isWhitespace(json.charAt(j))) j++;
            if (j < json.length() && json.charAt(j) == ':') {
                j++;
                while (j < json.length() && Character.isWhitespace(json.charAt(j))) j++;
                int k = j;
                while (k < json.length() && (Character.isLetterOrDigit(json.charAt(k)) || json.charAt(k) == '-')) k++;
                return json.substring(j, k);
            }
            from = j;
        }
    }

    /** The one live countdown: each start makes a new token, and only the newest token is current until cancelled. */
    static final class Countdown {
        private long latest;
        private boolean running;

        synchronized long start() {
            latest++;
            running = true;
            return latest;
        }

        synchronized void cancel() {
            latest++;
            running = false;
        }

        synchronized boolean isCurrent(long token) {
            return running && token == latest;
        }

        synchronized boolean isRunning() {
            return running;
        }
    }
}
