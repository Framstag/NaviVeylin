import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * The <code>agent-command</code> verb: the chain a child's command is read from, in the order it is read, and the key
 * that fired (issue #1133).
 *
 * The shell spelled this chain itself — <code>child_agent_cmd_key</code> in {@code tools/loop/child.sh} built four
 * candidates with <code>tr</code> and <code>sed</code> and took the first the profile records — and no case could see
 * the chain without starting a whole run: the five <code>state#</code> cases prove it through a child's command line,
 * and no project records a class-refined command, so the class arm of the chain is a value nothing anywhere records.
 *
 * One call answers the whole chain, because a phase pays <b>one</b> JVM start and not one per candidate (design D2):
 *
 * <pre>{@code
 * java -cp <classes> LoopCore agent-command --profile loop.conf --role reviewer-pre-gate --class improvement \
 *      --prefix LOOP_AGENT_CMD
 * → {"candidates":["LOOP_AGENT_CMD_REVIEWER_PRE_GATE_IMPROVEMENT","LOOP_AGENT_CMD_REVIEWER_PRE_GATE",
 *    "LOOP_AGENT_CMD_REVIEWER_IMPROVEMENT","LOOP_AGENT_CMD_REVIEWER"],
 *    "key":"LOOP_AGENT_CMD_REVIEWER_PRE_GATE","fired":true}
 * }</pre>
 *
 * The rules are the ones the shell reader had, moved without changing what a project sees:
 *
 * <ul>
 * <li><b>The role's spelling is upper-cased and its <code>-</code> becomes <code>_</code></b>, so
 * <code>reviewer-pre-gate</code> is read as <code>REVIEWER_PRE_GATE</code>.</li>
 * <li><b>The head is the role up to its first hyphen</b>, so a qualifier inherits the command of the role it qualifies
 * by one rule and not by a case per family.</li>
 * <li><b>A class refines the name it is spelled after</b>: upper-cased, every character that is neither a letter nor a
 * digit becomes <code>_</code>, and the run of them at the end is dropped — <code>needs-decision</code> is
 * <code>NEEDS_DECISION</code>. An empty class adds no candidate of its own, exactly as the shell's
 * <code>${cls:+_$cls}</code> added none.</li>
 * <li><b>The order is the specificity's</b>: the role with the class, the role, the head with the class, the head — a
 * role that records a command of its own beats its head's class key.</li>
 * <li><b>A candidate fires when the profile records a value for it</b>; a key recorded empty, or as whitespace, does
 * not — the shell reader's own test. When none fires the key is the prefix itself, the project's single command, and
 * <code>fired</code> says which of the two happened.</li>
 * </ul>
 */
final class AgentCommand {

    /** The chain in the order it is read, the key that fired, and whether a recorded key decided it. */
    private static final class Answer {
        final List<String> candidates;
        final String key;
        final boolean fired;

        Answer(List<String> candidates, String key, boolean fired) {
            this.candidates = candidates;
            this.key = key;
            this.fired = fired;
        }

        String toJson() {
            StringBuilder out = new StringBuilder("{\"candidates\":[");
            for (int i = 0; i < candidates.size(); i++) {
                if (i > 0) {
                    out.append(',');
                }
                out.append(Json.quote(candidates.get(i)));
            }
            out.append("],\"key\":").append(Json.quote(key));
            out.append(",\"fired\":").append(fired);
            return out.append('}').toString();
        }
    }

    /** What a caller asked for: the role, the item's class, the key prefix, and the shape of the answer. */
    private static final class Request {
        String profile = "";
        String role = "";
        String cls = "";
        String prefix = "";
        Shape shape = Shape.DOCUMENT;
    }

    /** The three shapes a caller may ask for: the whole document, the key, or the chain one candidate per line. */
    private enum Shape { DOCUMENT, KEY, CANDIDATES }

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
                case "--class":
                    request.cls = value == null ? "" : value;
                    break;
                case "--prefix":
                    request.prefix = value == null ? "" : value;
                    break;
                case "--key":
                    request.shape = Shape.KEY;
                    break;
                case "--candidates":
                    request.shape = Shape.CANDIDATES;
                    break;
                default:
                    System.err.println("loop-core: agent-command does not know '" + arg + "'");
                    return LoopCore.USAGE;
            }
        }
        if (request.role.isEmpty() || request.prefix.isEmpty()) {
            System.err.println("loop-core: agent-command needs --role and --prefix");
            return LoopCore.USAGE;
        }

        Map<String, String> profile;
        try {
            profile = Bounds.readProfile(request.profile);
        } catch (IOException e) {
            System.err.println("loop-core: the profile cannot be read (" + request.profile + "): " + e.getMessage());
            return LoopCore.REFUSED;
        }

        List<String> candidates = candidates(request.role, request.cls, request.prefix);
        String key = request.prefix;
        boolean fired = false;
        for (String candidate : candidates) {
            String recorded = profile.get(candidate);
            if (recorded != null && !recorded.trim().isEmpty()) {
                key = candidate;
                fired = true;
                break;
            }
        }
        Answer answer = new Answer(candidates, key, fired);

        switch (request.shape) {
            case KEY:
                System.out.println(answer.key);
                break;
            case CANDIDATES:
                for (String candidate : candidates) {
                    System.out.println(candidate);
                }
                break;
            default:
                System.out.println(answer.toJson());
                break;
        }
        return LoopCore.OK;
    }

    /**
     * The chain, most specific first: the role's class key, the role's key, the head's class key and the head's key. An
     * empty class adds nothing, so a role with no class reads two candidates and not four with two of them repeated.
     */
    private static List<String> candidates(String role, String cls, String prefix) {
        String roleKey = prefix + "_" + spelled(role);
        String headKey = prefix + "_" + spelled(head(role));
        String refinement = classSuffix(cls);
        List<String> chain = new ArrayList<>();
        if (!refinement.isEmpty()) {
            chain.add(roleKey + refinement);
        }
        chain.add(roleKey);
        if (!refinement.isEmpty()) {
            chain.add(headKey + refinement);
        }
        chain.add(headKey);
        return chain;
    }

    /** The role up to its first hyphen: the role a qualified name belongs to, `reviewer-pre-gate` → `reviewer`. */
    private static String head(String role) {
        int hyphen = role.indexOf('-');
        return hyphen < 0 ? role : role.substring(0, hyphen);
    }

    /** A role's spelling in a key: upper-cased, its `<code>-</code>` read as `<code>_</code>`. */
    private static String spelled(String role) {
        return role.toUpperCase(Locale.ROOT).replace('-', '_');
    }

    /**
     * The refinement a class adds to a key, or the empty string for a class that adds none: the underscore the shell's
     * <code>${cls:+_$cls}</code> wrote, then the class upper-cased, every character outside <code>A-Z</code> and
     * <code>0-9</code> read as <code>_</code>, and the run of them at the end dropped. The letters are folded one at a
     * time rather than by {@link String#toUpperCase(Locale)} over the whole word, because the shell reader folded ASCII
     * bytes and a class whose upper case is two characters would otherwise spell a candidate that reader never built.
     */
    private static String classSuffix(String cls) {
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < cls.length(); i++) {
            char c = cls.charAt(i);
            char upper = c >= 'a' && c <= 'z' ? (char) (c - 'a' + 'A') : c;
            out.append(upper >= 'A' && upper <= 'Z' || upper >= '0' && upper <= '9' ? upper : '_');
        }
        int end = out.length();
        while (end > 0 && out.charAt(end - 1) == '_') {
            end--;
        }
        return end == 0 ? "" : "_" + out.substring(0, end);
    }
}
