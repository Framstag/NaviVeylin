import java.util.List;

/**
 * The loop's core: one verb per invocation, one JSON document on stdout (design D2, D4).
 *
 * The boundary this file opens is deliberately small. A phase of the run pays <b>one</b> JVM start, not one per
 * value read, so a verb answers in batches — <code>state counts</code> answers six counts at once. The scripts keep
 * their process boundary and every exit code they have today: nothing here is called by a script yet, and the
 * sibling change <code>the-run-state-is-typed</code> is the one that switches them on.
 *
 * The dispatch is the whole of the extension point. <code>state</code> is the only verb today; a sibling adds a verb
 * as one arm and leaves the boundary where it is. An unknown verb is named on stderr and exits
 * {@link #UNKNOWN_VERB}, never a silent success: a script that mistypes a verb must not read an empty answer as
 * a result.
 *
 * Usage: {@code java -cp <classes> LoopCore [--cases | <verb> [args…]]}
 *
 * The verbs are documented in {@link #usage()}; the exit codes are the ones every loop script already shares
 * ({@code lib.sh}: 0 ok, 2 usage, 3 stop, 5 refuse), so a caller needs no second table.
 */
public final class LoopCore {

    /** The status every loop script shares for "this went as asked" (`lib.sh`, `LOOP_OK`). */
    static final int OK = 0;
    /** A call that asked for something the core cannot do, with the reason on stderr (`LOOP_USAGE`). */
    static final int USAGE = 2;
    /** A verb the core does not know: the run's own "stop" status, because nothing about it can be answered. */
    static final int UNKNOWN_VERB = 3;
    /** An input the core refused: malformed, or carrying a field its model does not declare (`LOOP_REFUSE`). */
    static final int REFUSED = 5;

    /**
     * The cases the core owns, in the order the suite lists them — held in {@link CaseList}, in a file of their own,
     * because they are the tooling's own vocabulary rather than code (that file says why they are separated).
     */
    private static final List<String> CASES = CaseList.NAMES;

    private LoopCore() {
    }

    public static void main(String[] args) {
        System.exit(dispatch(args));
    }

    /** The one place a verb is chosen: an arm here is a verb, and nothing else in the core decides what runs. */
    static int dispatch(String[] args) {
        if (args.length == 0) {
            System.err.print(usage());
            return USAGE;
        }
        String verb = args[0];
        String[] rest = java.util.Arrays.copyOfRange(args, 1, args.length);
        switch (verb) {
            case "--cases":
                // Not a verb: an option that lists the cases the core owns, one per line, for the suite's pool.
                for (String name : CASES) {
                    System.out.println(name);
                }
                return OK;
            case "state":
                return State.run(rest);
            case "bounds":
                // Which bound applies to a child of a role, the value it answers and whether the recorded key fired
                // (issue #1132): one call, because a phase pays one JVM start and not one per value (design D2).
                return Bounds.run(rest);
            case "agent-command":
                // The chain a child's command is read from, in the order it is read, and the key that fired
                // (issue #1133): one call, because a phase pays one JVM start and not one per candidate (design D2).
                return AgentCommand.run(rest);
            case "budget":
                // Whether the run may start another item and the sentence it says when it may not (issues #908,
                // #1120): the five conditions `cmd_next` kept in a filter and in shell arithmetic, in one call.
                return Budget.run(rest);
            case "tick":
                // Which queued item the run starts next, over the two readings the tree already records (issue
                // #1172): `.live[].lock` for readiness and the open pull requests for the bound on work in flight.
                return Tick.run(rest);
            case "spend":
                // One fold of a child's event stream, one object (issue #1121): the 249-line `jq` expression that was
                // the largest single block of the stringly protocol, answering the same figures from one pass.
                return Spend.run(rest);
            case "report":
                // The shape of a child's answer, answered once (issue #952): five shell readers re-derived it and a
                // shape none of them expected printed nothing rather than failing.
                return Report.run(rest);
            case "classify":
                // The class of a block and the reason its site writes (issue #1173): the ten `class_<name>`
                // functions and their nineteen sites, moved out of `evidence.sh` so a case can ask the classifier
                // a question without starting the engine that calls it (design D2: one arm, one JVM start).
                return Classify.run(rest);
            case "--help":
            case "help":
                System.err.print(usage());
                return USAGE;
            default:
                System.err.println("loop-core: unknown verb '" + verb + "'");
                System.err.print(usage());
                return UNKNOWN_VERB;
        }
    }

    private static String usage() {
        return String.join("\n",
                "usage: loop-core <verb> [args…]",
                "",
                "  state counts --state <file>                     the six outcome counts, as one JSON document",
                "  state write  --state <file> [--issue <n>] field=value…",
                "                                                 write one item's fields, refusing an undeclared one",
                "  bounds --profile <file> --role <r> --prefix <KEY> [--fallback <n>] [--value|--key]",
                "                                                 the bound a role's child is read under: {key, value, fired}",
                "  agent-command --profile <file> --role <r> [--class <c>] --prefix <KEY> [--key|--candidates]",
                "                                                 the chain a child's command is read from: {candidates, key, fired}",
                "  budget --state <file> [--streak <n>] [--floor-minutes <n>] [--now <epoch>] [--reason|--item]",
                "                                                 may the run start another item: {decision, reason, item, resumeAt}",
                "  tick --state <file> [--in-flight-max <n>] [--open-prs <n>]",
                "                                                 which queued item is next: {decision, reason, item, ready, inFlight}",
                "  spend --events <stream> [--gate <prog>] [--checks <a,b>] [--withheld <json>] [--repeats <n>]",
                "                                                 the fold of a child's stream: turns, tokens, context, phases",
                "  report --file <report> [--role <phase>] [--verdict|--last-line|--complete|--gate-answered|--change-answered]",
                "                                                 the shape of a child's answer: {bytes, complete, verdict, gate, …}",
                "  classify --class <c> --site <s> [--field <name>=<value>…] [--verdict]",
                "                                                 the class a site blocks with, then its reason: two lines, or one JSON object",
                "  --cases                                        list the cases the core owns, one per line",
                "",
                "exit: 0 ok, 2 usage, 3 unknown verb, 5 refused (malformed input or an undeclared field)",
                "");
    }
}
