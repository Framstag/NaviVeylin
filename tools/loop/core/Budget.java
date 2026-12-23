import java.io.IOException;
import java.util.List;
import java.util.Map;

/**
 * The <code>budget</code> verb: whether a run may start another item, and the sentence it says when it may not
 * (issues #908, #1120).
 *
 * The answer was spread over {@code cmd_next} in {@code tools/loop/state.sh}: four conditions in one
 * <code>jq</code> filter, the fifth in shell arithmetic over a second filter's tab-separated output, and the
 * sentences in the shell's own words. One call answers all of it, because a boundary pays one JVM start and not
 * one per condition (design D2):
 *
 * <pre>{@code
 * java -cp <classes> LoopCore budget --state run.json --streak 2 --floor-minutes 10
 * → {"decision":"stop","reason":"deadline passed at 2026-12-03T07:00:00+01:00","item":null,"resumeAt":"2026-12-03T07:00:00+01:00"}
 * }</pre>
 *
 * The rules are the shell's, moved without changing a word a project reads, and in the shell's order:
 *
 * <ol>
 * <li><b>The cap</b> — the items this run recorded against the items it was budgeted.</li>
 * <li><b>The deadline</b> — a clock, and a stop names the instant it is measured against, so a caller can print it.</li>
 * <li><b>The queue</b> — nothing left to start.</li>
 * <li><b>The streak</b> — the last N items each ended <code>blocked</code> for a reason that was not the run's own
 * bound. A cut is no more a stop than a closure: a phase the run's bound ended is one the next run resumes (issues
 * #785, #786, #790), and a state an older tree wrote records the same fact as <code>blocked</code> plus a
 * <code>stopReason</code> of <code>bound</code>. An item the tracker did not answer for is recorded <code>blocked</code>
 * with the verdict <code>unreadable</code> and is no refusal either (issue #982): it started no child at all, so it
 * reached none of the gate, the provider and the tree the streak's prediction is about.</li>
 * <li><b>The floor</b> — the remaining minutes against what the cheapest finished item cost times the spread the
 * measurements show (1.5), or the configured minimum for a run with no measurement. The cheapest is what admits a
 * tail of skips after a history that also holds an expensive item; a median would let that one expensive item refuse
 * the tail (issue #674).</li>
 * </ol>
 *
 * What it does <b>not</b> answer: the provider's balance. That is a project's own command
 * ({@code LOOP_QUOTA_CMD}), asked after this verb says <code>continue</code> — the run owns <em>when</em> it is
 * asked, the reader owns <em>how</em> it is answered.
 */
final class Budget {

    private Budget() {
    }

    /** One decision: what to do, the sentence behind it, the item to start, and the instant a stop is measured to. */
    static final class Answer {
        final String decision;
        final String reason;
        final Object item;
        final String resumeAt;

        Answer(String decision, String reason, Object item, String resumeAt) {
            this.decision = decision;
            this.reason = reason;
            this.item = item;
            this.resumeAt = resumeAt;
        }

        boolean stop() {
            return "stop".equals(decision);
        }

        String toJson() {
            return "{\"decision\":" + Json.quote(decision)
                    + ",\"reason\":" + Json.quote(reason)
                    + ",\"item\":" + (item == null ? "null" : itemText(item))
                    + ",\"resumeAt\":" + (resumeAt == null ? "null" : Json.quote(resumeAt))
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

    /** What a caller asked for: the state, the two figures the shell used to hold, and the shape of the answer. */
    private static final class Request {
        String state = "";
        int streak = 2;
        long floorMinutes = 10;
        long now = System.currentTimeMillis() / 1000L;
        Shape shape = Shape.DOCUMENT;
    }

    private enum Shape { DOCUMENT, REASON, ITEM }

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
                case "--streak":
                    request.streak = (int) numberOr(value, 2L);
                    break;
                case "--floor-minutes":
                    request.floorMinutes = numberOr(value, 10L);
                    break;
                case "--now":
                    request.now = numberOr(value, request.now);
                    break;
                case "--reason":
                    request.shape = Shape.REASON;
                    break;
                case "--item":
                    request.shape = Shape.ITEM;
                    break;
                default:
                    System.err.println("loop-core: budget does not know '" + arg + "'");
                    return LoopCore.USAGE;
            }
        }
        if (request.state.isEmpty()) {
            System.err.println("loop-core: budget needs --state");
            return LoopCore.USAGE;
        }

        Map<String, Object> state;
        try {
            state = Json.object(Json.parseFile(java.nio.file.Path.of(request.state)));
        } catch (IOException e) {
            System.err.println("loop-core: the state cannot be read (" + request.state + "): " + e.getMessage());
            return LoopCore.REFUSED;
        }

        Answer answer = decide(state, request);
        switch (request.shape) {
            case REASON:
                System.out.println(answer.reason);
                break;
            case ITEM:
                System.out.println(answer.item == null ? "" : String.valueOf(answer.item));
                break;
            default:
                System.out.println(answer.toJson());
                break;
        }
        return LoopCore.OK;
    }

    /** The five conditions, in the shell's order, and the sentence each one says. */
    static Answer decide(Map<String, Object> state, Request request) {
        Map<String, Object> run = objectOr(state.get("run"));
        List<Object> items = arrayOr(state.get("items"));
        List<Object> queue = arrayOr(state.get("queue"));

        long cap = numberOrValue(run.get("items"), 0L);
        if (items.size() >= cap) {
            return new Answer("stop", "item cap reached (" + items.size() + "/" + cap + ")", null, null);
        }

        long deadline = numberOrValue(run.get("deadlineEpoch"), 0L);
        String deadlineAt = Json.string(run, "deadlineAt");
        if (deadlineAt.isEmpty()) {
            deadlineAt = String.valueOf(deadline);
        }
        if (request.now >= deadline) {
            return new Answer("stop", "deadline passed at " + deadlineAt, null, deadlineAt);
        }

        if (queue.isEmpty()) {
            return new Answer("stop", "queue empty", null, null);
        }

        // A block whose verdict is `unreadable` is no refusal either (issue #982): the item started no child, so it
        // reached none of the gate, the provider and the tree the streak's prediction is about.
        if (request.streak > 0 && items.size() >= request.streak) {
            boolean streak = true;
            for (int i = items.size() - request.streak; i < items.size(); i++) {
                Map<String, Object> item = objectOr(items.get(i));
                String result = Json.stringOr(item, "result", "");
                String stopReason = Json.stringOr(item, "stopReason", "");
                String verdict = Json.stringOr(item, "verdict", "");
                if (!"blocked".equals(result) || "bound".equals(stopReason) || "unreadable".equals(verdict)) {
                    streak = false;
                    break;
                }
            }
            if (streak) {
                return new Answer("stop", request.streak + " consecutive refusals ended blocked", null, null);
            }
        }

        long minutesLeft = Math.floorDiv(deadline - request.now, 60L);
        long floor = request.floorMinutes;
        long count = 0;
        long cheapest = 0;
        Long cheapestSeconds = null;
        for (Object raw : items) {
            Object wall = Json.path(raw, "metrics", "wallSeconds");
            if (wall instanceof Number) {
                long seconds = ((Number) wall).longValue();
                if (seconds > 0 && (cheapestSeconds == null || seconds < cheapestSeconds)) {
                    cheapestSeconds = seconds;
                }
            }
        }
        if (cheapestSeconds != null) {
            double minutes = cheapestSeconds / 60.0;
            floor = (long) Math.ceil(minutes * 1.5);
            count = 0;
            for (Object raw : items) {
                Object wall = Json.path(raw, "metrics", "wallSeconds");
                if (wall instanceof Number && ((Number) wall).longValue() > 0) {
                    count++;
                }
            }
            cheapest = Math.round(minutes);
        }
        if (minutesLeft < floor) {
            String head = "only " + minutesLeft + " min left, below the " + floor + " min floor for the next item (";
            if (count == 0) {
                return new Answer("stop",
                        head + "no finished item records a wall time, configured minimum " + request.floorMinutes + ")",
                        null, null);
            }
            String word = count == 1 ? "finished item" : "finished items";
            return new Answer("stop",
                    head + "cheapest " + cheapest + " min over " + count + " " + word
                            + ", configured minimum " + request.floorMinutes + ")",
                    null, null);
        }

        return new Answer("continue", "", Json.get(objectOr(queue.get(0)), "issue"), null);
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

    private static long numberOrValue(Object value, long fallback) {
        return value instanceof Number ? ((Number) value).longValue() : fallback;
    }
}
