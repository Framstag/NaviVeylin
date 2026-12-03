import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * The <code>bounds</code> verb: which bound applies to a child of a role, the value it answers, and whether the recorded
 * key fired (issue #1132).
 *
 * The shell resolved this twice — <code>child_turn_bound</code> and <code>child_context_bound</code> in
 * {@code tools/loop/child.sh} each concatenated a key and <code>case</code>-d on its digits — and the two readers had no
 * case between them: a role whose key stopped matching the profile kept reading the fallback and nothing reddened.
 *
 * One call answers all three facts, because a phase pays <b>one</b> JVM start and not one per value (design D2):
 *
 * <pre>{@code
 * java -cp <classes> LoopCore bounds --profile loop.conf --role worker --prefix LOOP_CHILD_TURNS_MAX --fallback 0
 * → {"key":"LOOP_CHILD_TURNS_MAX_WORKER","value":200,"fired":true}
 * }</pre>
 *
 * The rules are the ones the two shell readers already had, moved without changing what a project sees:
 *
 * <ul>
 * <li><b>The key is the prefix and the role</b>: the role is upper-cased and its <code>-</code> becomes <code>_</code>,
 * so <code>reviewer-pre-gate</code> reads <code>LOOP_CHILD_TURNS_MAX_REVIEWER_PRE_GATE</code>. A bound that carries no
 * role is the key alone — <code>LOOP_CHILD_CHECKS_MAX</code> is one global and answers without a role (issue #1134) — so
 * the plain-default arm is the empty role rather than a second reader beside this one.</li>
 * <li><b>A value that is absent, empty or not a number is the fallback</b>, never zero by accident: the readers' own
 * rule, and the reason <code>--fallback</code> is an argument rather than a constant — the context reader falls back to
 * the item's bound and the turns reader to <code>0</code>.</li>
 * <li><b>{@code fired} says whether the recorded key decided it</b>: a key the profile records with a usable number
 * fired; a key that is missing, empty or unreadable did not, and the answer came from the fallback. <code>0</code> is a
 * value a project may record — "this role has no bound" — and it fired.</li>
 * <li><b>The profile is read here</b> and not in the caller: one reader, one rule about quoting and the last record
 * winning, exactly as {@code loop.conf} is read everywhere else.</li>
 * </ul>
 */
final class Bounds {

    private Bounds() {
    }

    /** The answer: the key that was looked for, the value that applies, and whether the key decided it. */
    static final class Answer {
        final String key;
        final long value;
        final boolean fired;

        Answer(String key, long value, boolean fired) {
            this.key = key;
            this.value = value;
            this.fired = fired;
        }

        String toJson() {
            Map<String, String> fields = new LinkedHashMap<>();
            fields.put("key", Json.quote(key));
            fields.put("value", Long.toString(value));
            fields.put("fired", Boolean.toString(fired));
            StringBuilder out = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<String, String> e : fields.entrySet()) {
                if (!first) {
                    out.append(',');
                }
                out.append(Json.quote(e.getKey())).append(':').append(e.getValue());
                first = false;
            }
            return out.append('}').toString();
        }
    }

    /** What a caller asked for: the role, the key prefix, the fallback, and the shape of the answer. */
    private static final class Request {
        String profile = "";
        String role = "";
        String prefix = "";
        String fallback = "0";
        Shape shape = Shape.DOCUMENT;
    }

    /** The three shapes a caller may ask for: the whole document, or one field of it. */
    private enum Shape { DOCUMENT, VALUE, KEY }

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
                case "--profile":
                    request.profile = value == null ? "" : value;
                    break;
                case "--role":
                    request.role = value == null ? "" : value;
                    break;
                case "--prefix":
                    request.prefix = value == null ? "" : value;
                    break;
                case "--fallback":
                    request.fallback = value == null ? "0" : value;
                    break;
                case "--value":
                    request.shape = Shape.VALUE;
                    break;
                case "--key":
                    request.shape = Shape.KEY;
                    break;
                default:
                    System.err.println("loop-core: bounds does not know '" + arg + "'");
                    return LoopCore.USAGE;
            }
        }
        if (request.prefix.isEmpty()) {
            System.err.println("loop-core: bounds needs --prefix");
            return LoopCore.USAGE;
        }
        long fallback = numberOr(request.fallback, 0L);

        Map<String, String> profile;
        try {
            profile = readProfile(request.profile);
        } catch (IOException e) {
            System.err.println("loop-core: the profile cannot be read (" + request.profile + "): " + e.getMessage());
            return LoopCore.REFUSED;
        }

        String key = request.role.isEmpty()
                ? request.prefix
                : request.prefix + "_" + request.role.toUpperCase().replace('-', '_');
        String recorded = profile.get(key);
        Long value = recorded == null || recorded.trim().isEmpty() ? null : numberOrNull(recorded.trim());
        Answer answer = new Answer(key, value == null ? fallback : value, value != null);

        switch (request.shape) {
            case VALUE:
                System.out.println(answer.value);
                break;
            case KEY:
                System.out.println(answer.key);
                break;
            default:
                System.out.println(answer.toJson());
                break;
        }
        return LoopCore.OK;
    }

    /**
     * The profile as one map: <code>KEY=value</code> lines, the last record winning, quotes and a leading
     * <code>export</code> tolerated, comments and blank lines skipped. Only what the two readers of it need — the
     * <code>bounds</code> verb and the <code>agent-command</code> verb beside it — because this is not a shell and must
     * not try to be one.
     */
    static Map<String, String> readProfile(String path) throws IOException {
        Map<String, String> values = new LinkedHashMap<>();
        if (path.isEmpty()) {
            return values;
        }
        for (String line : Files.readAllLines(Path.of(path), StandardCharsets.UTF_8)) {
            String text = line.strip();
            if (text.isEmpty() || text.startsWith("#")) {
                continue;
            }
            if (text.startsWith("export ")) {
                text = text.substring("export ".length()).strip();
            }
            int eq = text.indexOf('=');
            if (eq <= 0) {
                continue;
            }
            String key = text.substring(0, eq).strip();
            String value = text.substring(eq + 1).strip();
            if (value.length() >= 2 && (value.charAt(0) == '"' || value.charAt(0) == '\'')
                    && value.charAt(value.length() - 1) == value.charAt(0)) {
                value = value.substring(1, value.length() - 1);
            }
            if (!key.isEmpty() && key.chars().allMatch(c -> Character.isLetterOrDigit(c) || c == '_')) {
                values.put(key, value);
            }
        }
        return values;
    }

    private static long numberOr(String text, long fallback) {
        Long value = numberOrNull(text);
        return value == null ? fallback : value;
    }

    /** A whole, non-negative number, or <code>null</code> — an empty or non-numeric record is not a zero. */
    private static Long numberOrNull(String text) {
        if (text == null || text.isEmpty()) {
            return null;
        }
        for (int i = 0; i < text.length(); i++) {
            if (!Character.isDigit(text.charAt(i))) {
                return null;
            }
        }
        try {
            return Long.parseLong(text);
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
