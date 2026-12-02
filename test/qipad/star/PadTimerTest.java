package qipad.star;

/**
 * Checks for PadTimer: the minutes read from the settings, the late guard, when the timer may switch the pad off,
 * and the countdown tokens. A plain main with no test library, run by tools/make-hmgapi-mod/test.sh.
 */
public final class PadTimerTest {

    private static int fails = 0;

    private PadTimerTest() {}

    private static void check(String name, boolean cond) {
        System.out.println((cond ? "ok   " : "FAIL ") + name);
        if (!cond) fails++;
    }

    public static void main(String[] args) {
        check("timer: never saved, no timer", PadTimer.minutes("{}") == 0);
        check("timer: null, no timer", PadTimer.minutes(null) == 0);
        check("timer: off, no timer", PadTimer.minutes("{\"timer\": false, \"timer_minutes\": 20}") == 0);
        check("timer: on, 20", PadTimer.minutes("{\"timer\":true,\"timer_minutes\":20}") == 20);
        check("timer: on, minutes empty, 30", PadTimer.minutes("{\"timer\": true}") == 30);
        check("timer: on, 0, no timer", PadTimer.minutes("{\"timer\": true, \"timer_minutes\": 0}") == 0);
        check("timer: on, negative, no timer", PadTimer.minutes("{\"timer\": true, \"timer_minutes\": -5}") == 0);
        check("timer: on, 999, 60", PadTimer.minutes("{\"timer\": true, \"timer_minutes\": 999}") == 60);
        check("timer: keys in any order, spaces, newline",
                PadTimer.minutes("{ \"timer_minutes\" : 45 ,\n \"timer\" : true }") == 45);
        check("timer: a key that only ends in timer does not count",
                PadTimer.minutes("{\"no_timer\": true, \"timer_minutes\": 5}") == 0);
        check("timer: hmgapid error text, no timer", PadTimer.minutes("bad id\n") == 0);

        check("timer: on time, not late", !PadTimer.tooLate(1_000_000L, 1_000_000L + 119_999L));
        check("timer: 2 min late exactly, not late", !PadTimer.tooLate(1_000_000L, 1_000_000L + 120_000L));
        check("timer: more than 2 min late, late", PadTimer.tooLate(1_000_000L, 1_000_000L + 120_001L));

        check("timer: pad on (2), switch off", PadTimer.shouldSwitchOff(2));
        check("timer: pad off (1), leave it", !PadTimer.shouldSwitchOff(1));
        check("timer: pad unreadable (-1), leave it", !PadTimer.shouldSwitchOff(-1));

        PadTimer.Countdown c = new PadTimer.Countdown();
        long a = c.start();
        check("timer: a started countdown is current", c.isCurrent(a));
        long b = c.start();
        check("timer: a new start replaces the old one", !c.isCurrent(a) && c.isCurrent(b));
        c.cancel();
        check("timer: cancel ends it", !c.isCurrent(b));

        // Final review: a failed settings read (hmgapid not running or busy) must be told apart from "timer off".
        check("settings read: {} is a read", PadTimer.settingsRead("{}"));
        check("settings read: a saved object with spaces and newline is a read", PadTimer.settingsRead("  {\"timer\": true}\n"));
        check("settings read: empty output is not a read", !PadTimer.settingsRead(""));
        check("settings read: null is not a read", !PadTimer.settingsRead(null));
        check("settings read: hmgapid error text is not a read", !PadTimer.settingsRead("bad id\n"));

        System.exit(fails == 0 ? 0 : 1);
    }
}
