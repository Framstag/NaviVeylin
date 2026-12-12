import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * The <code>classify</code> verb: the class of a block and the reason its site writes (issue #1173).
 *
 * The ten class functions and the nineteen sites they answer lived in {@code tools/loop/evidence.sh} as shell: a
 * function per class, every fact through {@code step_input_field}, the verdict printed for the caller. They are one
 * decision of the step — which class a site stopped an item on, and what a person reads beside it — so they are the
 * core's now, and the shell keeps the entry: {@code class_<class>} is a line that hands the record to this verb and
 * prints what it answers, which is the shape {@link AgentCommand} already has (issue #1133).
 *
 * One call answers one site, because a site is called once and the phase pays one JVM start for it:
 *
 * <pre>{@code
 * java -cp <classes> LoopCore classify --class outside-write --site review-round \
 *      --field outside_write_note=" M tools/loop/evidence.sh" --field outside_write_attributed="the worker pid" --verdict
 * → outside-write
 *   the review round was discarded: the project's own tree changed while the reviewer ran —  M tools/loop/evidence.sh
 *    (attributed to this round: the worker pid)
 * }</pre>
 *
 * The rules are the ones the shell functions had, moved without changing what a person reads:
 *
 * <ul>
 * <li><b>A field the record carries nothing for is empty</b>, and a class reads its fields by name: the record's
 * twenty-five names are {@link #FIELDS}, so a name outside that set is refused rather than read as empty — a typo
 * would otherwise answer a sentence built on nothing.</li>
 * <li><b>A site a class does not know, and a class this core does not carry, are refusals</b> (exit 2) and never a
 * guessed verdict.</li>
 * <li><b>The wording is the arms' own, byte for byte</b>, because a class that rewords a reason changes what a person
 * reads on the item. The conditional suffixes stay conditional: a clause the record does not carry is absent from the
 * sentence rather than empty inside it.</li>
 * </ul>
 */
final class Classify {

    private Classify() {
    }

    /**
     * The record's field names, in the order {@code step_input_read} fills them ({@code tools/loop/evidence.sh}).
     * The list is the record's own vocabulary and the only names a caller may hand this verb.
     */
    static final List<String> FIELDS = List.of(
            "report", "tally", "tree", "retries_child_start", "retries_answer_empty", "child",
            "outside_write_note", "outside_write_attributed", "commit_status", "commit_words", "head",
            "write_clause", "change_seen", "pre_gate_refusal", "refusal_named_nothing", "rounds",
            "round_cap", "gate_field", "child_exit", "phase_failure", "gate_tally", "branch", "round",
            "root_cause", "gate_claim");

    static int run(String[] args) {
        String cls = null;
        String site = null;
        boolean verdictOnly = false;
        Map<String, String> fields = new LinkedHashMap<>();
        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            switch (arg) {
                case "--class":
                    if (++i >= args.length) {
                        return refuse("--class needs a value");
                    }
                    cls = args[i];
                    break;
                case "--site":
                    if (++i >= args.length) {
                        return refuse("--site needs a value");
                    }
                    site = args[i];
                    break;
                case "--field":
                    if (++i >= args.length) {
                        return refuse("--field needs a <name>=<value> pair");
                    }
                    int eq = args[i].indexOf('=');
                    if (eq < 0) {
                        return refuse("--field " + args[i] + " is not a <name>=<value> pair");
                    }
                    String name = args[i].substring(0, eq);
                    if (!FIELDS.contains(name)) {
                        return refuse(name + " is not a field the record carries");
                    }
                    fields.put(name, args[i].substring(eq + 1));
                    break;
                case "--verdict":
                    verdictOnly = true;
                    break;
                default:
                    return refuse(arg + " is not an argument of this verb");
            }
        }
        if (cls == null || cls.isEmpty()) {
            return refuse("classify needs --class <class>");
        }
        if (site == null || site.isEmpty()) {
            return refuse("classify needs --site <site>");
        }
        String reason = reason(cls, site, fields);
        if (reason == null) {
            return refuse(unknownSite(cls, site) ? className(cls) + " names no class of this core"
                    : cls + " knows no site " + site);
        }
        if (verdictOnly) {
            System.out.println(cls);
            System.out.println(reason);
        } else {
            Map<String, String> answer = new LinkedHashMap<>();
            answer.put("class", Json.quote(cls));
            answer.put("reason", Json.quote(reason));
            StringBuilder out = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<String, String> e : answer.entrySet()) {
                if (!first) {
                    out.append(',');
                }
                out.append(Json.quote(e.getKey())).append(':').append(e.getValue());
                first = false;
            }
            out.append('}');
            System.out.println(out);
        }
        return LoopCore.OK;
    }

    /** The classes this core answers, one per line, in the order the engine's table carries them. */
    private static final List<String> CLASSES = List.of(
            "outside-write", "uncommitted", "refused", "unverified", "child-failed", "unmergeable",
            "unanswered", "reviewer-wrote", "contradicted", "child-blocked");

    private static boolean unknownSite(String cls, String site) {
        return !CLASSES.contains(cls);
    }

    private static String className(String cls) {
        return cls;
    }

    private static int refuse(String message) {
        System.err.println("classify: " + message);
        return LoopCore.USAGE;
    }

    /** The record's value for a name, empty when the record carries nothing for it. */
    private static String v(Map<String, String> fields, String name) {
        String value = fields.get(name);
        if (value == null || value.isEmpty() || value.equals("null")) {
            return "";
        }
        return value;
    }

    /** A clause the record carries, or nothing: the shell's <code>${x:+…}</code> in one place. */
    private static String clause(String prefix, String value, String suffix) {
        return value.isEmpty() ? "" : prefix + value + suffix;
    }

    /**
     * The reason a class's site writes, or <code>null</code> when the class does not know the site — the shell's
     * <code>*) return 2</code>, answered by name instead of by a subshell's exit.
     */
    private static String reason(String cls, String site, Map<String, String> f) {
        switch (cls) {
            case "outside-write":
                switch (site) {
                    case "review-round":
                        return "the review round was discarded: the project's own tree changed while the reviewer ran — "
                                + v(f, "outside_write_note")
                                + clause(" (attributed to this round: ", v(f, "outside_write_attributed"), ")");
                    case "child":
                        return "the " + v(f, "child")
                                + " wrote outside the worktree — the project's own tree changed while it ran: "
                                + v(f, "outside_write_note")
                                + clause(" (attributed to this child: ", v(f, "outside_write_attributed"), ")");
                    case "round-2-worker":
                        return "the round-2 worker wrote outside the worktree — the project's own tree changed while it ran: "
                                + v(f, "outside_write_note");
                    case "round-2-tail":
                        return "the round-2 tail worker wrote outside the worktree — the project's own tree changed while it ran: "
                                + v(f, "outside_write_note")
                                + clause(" (attributed to this child: ", v(f, "outside_write_attributed"), ")");
                    default:
                        return null;
                }
            case "uncommitted":
                switch (site) {
                    case "commit-refused":
                        return "end-item's commit was refused (status " + v(f, "commit_status") + ")"
                                + clause(": ", v(f, "commit_words"), "")
                                + " — the tree stands uncommitted at HEAD "
                                + (v(f, "head").isEmpty() ? "unknown" : v(f, "head"));
                    case "tree-at-base":
                        return "reported success but the tree is still at the base commit — nothing was committed"
                                + v(f, "write_clause");
                    case "no-archived-change":
                        return "reported success but no archived change appears in the run's diff";
                    default:
                        return null;
                }
            case "refused":
                switch (site) {
                    case "pre-gate":
                        return v(f, "pre_gate_refusal");
                    case "last-round":
                        return v(f, "refusal_named_nothing").isEmpty()
                                ? "the change failed its last review round (" + v(f, "rounds") + " of "
                                        + v(f, "round_cap") + ") — a decision is needed, not another attempt"
                                : v(f, "refusal_named_nothing");
                    case "gate-closed":
                        return "the gate did not pass (" + v(f, "gate_field")
                                + ") and the close records no waiver — LOOP-GATE-WAIVED is the one clause that stands in"
                                + " its place, and a tally the child recorded no waiver for is refused rather than"
                                + " defaulted";
                    default:
                        return null;
                }
            case "unverified":
                switch (site) {
                    case "gate-claim":
                        return "the report claims a gate result but the gate's tally directory holds no XML ("
                                + (v(f, "gate_tally").isEmpty() ? "no LOOP_GATE_TALLY_DIR is named" : v(f, "gate_tally"))
                                + ")";
                    case "cited-evidence":
                        return "the change cites a test result but carries no evidence in its own evidence/ directory";
                    default:
                        return null;
                }
            case "child-failed":
                switch (site) {
                    case "child-exited":
                        return "the " + v(f, "child") + " process exited " + v(f, "child_exit");
                    case "phase-failure":
                        return v(f, "phase_failure");
                    default:
                        return null;
                }
            case "unmergeable":
                switch (site) {
                    case "close-merge":
                        return "the branch " + (v(f, "branch").isEmpty() ? "unknown" : v(f, "branch"))
                                + " could not be merged onto the base, so the item is not closed on work that is not in"
                                + " the tree";
                    default:
                        return null;
                }
            case "unanswered":
                switch (site) {
                    case "review-cut-twice":
                        return "the reviewer's report was cut short twice — the round " + v(f, "round")
                                + " answer never arrived, so no reviewer refused this change";
                    default:
                        return null;
                }
            case "reviewer-wrote":
                switch (site) {
                    case "review-round":
                        return "the review round was discarded: the working tree changed while the reviewer ran";
                    default:
                        return null;
                }
            case "contradicted":
                switch (site) {
                    case "falsified-claim":
                        return "the falsification claimed an unchanged tree, but the tree moved during its review —"
                                + " a change exists, so the item is not mis-diagnosed";
                    default:
                        return null;
                }
            case "child-blocked":
                switch (site) {
                    case "item-blocked":
                        return clause("", v(f, "root_cause"), " — ")
                                + "the item's verdict is blocked"
                                + clause(" — the gate reported ", v(f, "gate_claim"), "");
                    default:
                        return null;
                }
            default:
                return null;
        }
    }
}
