import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * The <code>tick</code> verb: which queued item the run starts next, and the sentence it says when that is none
 * (issue #1172).
 *
 * <p>The run used to take the queue's head, unconditionally — {@code cmd_next} answered the <em>budget</em> question
 * (may this run start another item at all) and the item was whatever stood first in {@code .queue}. Two facts the
 * tree already records went unread: {@code .live[]} (issue #1168) writes one row per item started, carrying that
 * item's <code>lock</code> on {@code state.sh start} and dropping it on {@code done}, and nothing consulted it; and
 * the forge knows how much work is already in flight, which is the bound an item's own decision records
 * ({@code LOOP_MAX_IN_FLIGHT} over the open pull requests).
 *
 * <p>So the tick is one question over those two readings, asked in a stated order:
 *
 * <ol>
 * <li><b>The bound on work in flight</b> — the open pull requests the caller counted against the ceiling the profile
 * records. A bound of {@code 0} is no bound (a project that has not recorded one keeps today's behaviour).</li>
 * <li><b>Readiness</b> — a queued item is ready when no {@code .live[]} row of it carries a <code>lock</code>: an item
 * a step of this run already holds is not a candidate for a second step, and it is skipped rather than removed from
 * the queue, so the order of the queue survives it.</li>
 * <li><b>The item</b> — the <em>first ready item in queue order</em>. That is the whole of what "next" means here:
 * the order is fixed, and the head of the queue is only next when it is ready.</li>
 * </ol>
 *
 * <p>The figures are the caller's, not this verb's: the shell counts the open pull requests (through
 * {@code LOOP_OPEN_PRS_CMD}) and reads the ceiling out of the profile, and both arrive as figures — the forge is not
 * asked here, and a count that could not be read arrives as {@code 0} with the shell's own note, because a check that
 * cannot be made is not a refusal.
 *
 * <pre>{@code
 * java -cp <classes> LoopCore tick --state run.json --in-flight-max 4 --open-prs 1
 * → {"decision":"start","reason":"","item":22,"ready":2,"inFlight":1}
 * }</pre>
 */
final class Tick {

    private Tick() {
    }

    /** One tick: what to do, the sentence behind a stop, the item to start, and the two figures it compared. */
    static final class Answer {
        final String decision;
        final String reason;
        final Object item;
        final long ready;
        final long inFlight;

        Answer(String decision, String reason, Object item, long ready, long inFlight) {
            this.decision = decision;
            this.reason = reason;
            this.item = item;
            this.ready = ready;
            this.inFlight = inFlight;
        }

        String toJson() {
            return "{\"decision\":" + Json.quote(decision)
                    + ",\"reason\":" + Json.quote(reason)
                    + ",\"item\":" + (item == null ? "null" : itemText(item))
                    + ",\"ready\":" + ready
                    + ",\"inFlight\":" + inFlight
                    + "}";
        }

        /** An issue number prints as a number when it is one, so a caller's <code>jq -r</code> reads what it read. */
        private static String itemText(Object item) {
            String text = String.valueOf(item);
            boolean numeric = !text.isEmpty();
            for (int i = 0; i < text.length(); i++) {
                if (!Character.isDigit(text.charAt(i))) {
                    numeric = false;
                    break;
                }
            }
            return numeric ? text : Json.quote(text);
        }
    }

    /** What a caller asked for: the state, and the two figures the shell read for it. */
    private static final class Request {
        String state = "";
        long inFlightMax = 0;
        long openPrs = 0;
    }

    static int run(String[] args) {
        Request request = new Request();
        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            String value = null;
            int eq = arg.indexOf('=');
            if (arg.startsWith("--") && eq > 0) {
                value = arg.substring(eq + 1);
                arg = arg.substring(0, eq);
            } else if (arg.startsWith("--") && i + 1 < args.length && !args[i + 1].startsWith("--")) {
                value = args[++i];
            }
            switch (arg) {
                case "--state":
                    request.state = value == null ? "" : value;
                    break;
                case "--in-flight-max":
                    request.inFlightMax = numberOr(value, 0L);
                    break;
                case "--open-prs":
                    request.openPrs = numberOr(value, 0L);
                    break;
                default:
                    System.err.println("loop-core: tick does not know '" + arg + "'");
                    return LoopCore.USAGE;
            }
        }
        if (request.state.isEmpty()) {
            System.err.println("loop-core: tick needs --state");
            return LoopCore.USAGE;
        }

        Map<String, Object> state;
        try {
            state = Json.object(Json.parseFile(java.nio.file.Path.of(request.state)));
        } catch (IOException e) {
            System.err.println("loop-core: the state cannot be read (" + request.state + "): " + e.getMessage());
            return LoopCore.REFUSED;
        }

        System.out.println(decide(state, request).toJson());
        return LoopCore.OK;
    }

    /** The three conditions, in the order they are stated, and the sentence each stop says. */
    static Answer decide(Map<String, Object> state, Request request) {
        List<Object> queue = arrayOr(state.get("queue"));
        List<Object> live = arrayOr(state.get("live"));

        // The items this run holds: a `.live[]` row is an item started, and its `lock` is the handle of the process
        // that holds it (`state.sh start`, issue #1168) — a row without one is an item that has ended.
        List<Long> held = new ArrayList<>();
        for (Object raw : live) {
            Map<String, Object> row = objectOr(raw);
            if (!(row.get("lock") instanceof Map)) {
                continue;
            }
            Object issue = row.get("issue");
            if (issue instanceof Number) {
                held.add(((Number) issue).longValue());
            }
        }

        long ready = 0;
        Map<String, Object> first = null;
        for (Object raw : queue) {
            Map<String, Object> row = objectOr(raw);
            Object issue = row.get("issue");
            boolean isHeld = issue instanceof Number && held.contains(((Number) issue).longValue());
            if (isHeld) {
                continue;
            }
            ready++;
            if (first == null) {
                first = row;
            }
        }

        if (request.inFlightMax > 0 && request.openPrs >= request.inFlightMax) {
            // The word is `open`'s neighbour on purpose (issue #1172): `open` is a status value in this project's
            // profile, and a core that spells it carries someone else's vocabulary. "Awaiting a merge" says the same
            // thing about the same fact.
            String word = request.openPrs == 1 ? "pull request awaiting a merge" : "pull requests awaiting a merge";
            return new Answer("stop",
                    request.openPrs + " " + word + ", the ceiling is " + request.inFlightMax
                            + " (LOOP_MAX_IN_FLIGHT) — nothing else starts until one of them lands",
                    null, ready, request.openPrs);
        }

        if (first == null) {
            String word = held.size() == 1 ? "item is" : "items are";
            return new Answer("stop",
                    "every queued item is in flight (" + queue.size() + " queued, " + held.size() + " " + word
                            + " held)",
                    null, 0, request.openPrs);
        }

        return new Answer("start", "", first.get("issue"), ready, request.openPrs);
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> objectOr(Object value) {
        return value instanceof Map ? (Map<String, Object>) value : Map.of();
    }

    @SuppressWarnings("unchecked")
    private static List<Object> arrayOr(Object value) {
        return value instanceof List ? (List<Object>) value : List.of();
    }

    private static long numberOr(String text, long fallback) {
        if (text == null || text.isEmpty()) {
            return fallback;
        }
        for (int i = 0; i < text.length(); i++) {
            if (!Character.isDigit(text.charAt(i))) {
                return fallback;
            }
        }
        return Long.parseLong(text);
    }
}
