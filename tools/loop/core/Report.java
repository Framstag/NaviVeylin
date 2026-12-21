import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * The <code>report</code> verb: the shape of a child's answer, answered once (issue #952).
 *
 * Five shell readers held this reading in {@code tools/loop/evidence.sh} — <code>report_verdict</code>,
 * <code>last_line</code>, <code>answer_complete</code>, <code>gate_answered</code> and <code>change_answered</code> — and
 * sixteen call sites in {@code run.sh} depend on them. Each re-derived the shape, so a shape none of them expected
 * printed nothing rather than failing: measured 2026-10-20, a round-2 report that ended mid-word was read as a refusal
 * and cost a worker round on work that had passed (#224), and on 2026-11-07 a 0-byte <code>worker-report.md</code> was
 * read as "reported success" because the arms read absence as content (#827).
 *
 * <pre>{@code
 * java -cp <classes> LoopCore report --file items/21/worker-report.md --role change
 * → {"bytes":1840,"complete":true,"verdict":"PASS","gate":"tests=1393 failures=0","changeAnswered":true,"lastLine":"LOOP-VERDICT: closed"}
 * }</pre>
 *
 * The rules are the readers', moved without changing a reading:
 *
 * <ul>
 * <li><b>The shape is the file's</b>: a non-empty file that ends with the newline the adapter prints after every
 * answer, and carries the closing line its phase is asked for. A report that carries none answers
 * <code>complete:false</code>, and a 0-byte report answers <code>complete:false</code> with <code>lastLine</code>
 * empty.</li>
 * <li><b>A line is read where it stands</b>: the fence a child may have written around its own line is not a fact about
 * the answer (#793), so one leading and one trailing backtick are taken off each line before the keys are read.</li>
 * <li><b>The verdict is the word alone</b>: <code>PASS</code> for a line beginning <code>VERDICT: PASS</code>,
 * <code>FAIL</code> for <code>VERDICT: FAIL</code>, and empty for a report that states neither.</li>
 * <li><b>The last line is the child's own words</b>, never a report line (#212): the last non-blank line whatever it is,
 * because the child that never got to work the item prints a complaint instead of a verdict.</li>
 * </ul>
 */
final class Report {

    private Report() {
    }

    /** What a caller asked for: the file, and the phase whose closing line it expects. */
    private static final class Request {
        String file = "";
        String state = "";
        String role = "";
        Shape shape = Shape.DOCUMENT;
    }

    private enum Shape { DOCUMENT, COMPLETE, VERDICT, LAST_LINE, CHANGE_ANSWERED, GATE_ANSWERED, COUNTS }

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
                case "--file":
                    request.file = value == null ? "" : value;
                    break;
                case "--state":
                    request.state = value == null ? "" : value;
                    break;
                case "--counts":
                    request.shape = Shape.COUNTS;
                    break;
                case "--role":
                    request.role = value == null ? "" : value;
                    break;
                case "--complete":
                    request.shape = Shape.COMPLETE;
                    break;
                case "--verdict":
                    request.shape = Shape.VERDICT;
                    break;
                case "--last-line":
                    request.shape = Shape.LAST_LINE;
                    break;
                case "--change-answered":
                    request.shape = Shape.CHANGE_ANSWERED;
                    break;
                case "--gate-answered":
                    request.shape = Shape.GATE_ANSWERED;
                    break;
                default:
                    System.err.println("loop-core: report does not know '" + arg + "'");
                    return LoopCore.USAGE;
            }
        }
        if (request.shape == Shape.COUNTS) {
            if (request.state.isEmpty()) {
                System.err.println("loop-core: report --counts needs --state <file>");
                return LoopCore.USAGE;
            }
            try {
                Object state = Json.parse(Files.readString(Path.of(request.state), StandardCharsets.UTF_8));
                System.out.println(State.render(counts(state)));
            } catch (IOException e) {
                System.err.println("loop-core: the state cannot be read (" + request.state + "): " + e.getMessage());
                return LoopCore.REFUSED;
            } catch (IllegalArgumentException e) {
                System.err.println("loop-core: the state was refused (" + request.state + "): " + e.getMessage());
                return LoopCore.REFUSED;
            }
            return LoopCore.OK;
        }
        if (request.file.isEmpty()) {
            System.err.println("loop-core: report needs --file");
            return LoopCore.USAGE;
        }
        if (!request.role.isEmpty() && closingLine(request.role) == null) {
            System.err.println("loop-core: report does not know the phase '" + request.role + "'");
            return LoopCore.USAGE;
        }

        String text;
        try {
            Path path = Path.of(request.file);
            text = Files.isRegularFile(path) ? Files.readString(path, StandardCharsets.UTF_8) : "";
        } catch (IOException e) {
            System.err.println("loop-core: the report cannot be read (" + request.file + "): " + e.getMessage());
            return LoopCore.REFUSED;
        }

        Map<String, Object> answer = read(text, request.role);
        switch (request.shape) {
            case COMPLETE:
                System.out.println(answer.get("complete"));
                break;
            case VERDICT:
                Object verdict = answer.get("verdict");
                System.out.println(verdict == null ? "" : verdict);
                break;
            case LAST_LINE:
                Object last = answer.get("lastLine");
                System.out.println(last == null ? "" : last);
                break;
            case CHANGE_ANSWERED:
                System.out.println(answer.get("changeAnswered"));
                break;
            case GATE_ANSWERED:
                System.out.println(gateAnswered(text, request.role));
                break;
            default:
                System.out.println(document(answer));
                break;
        }
        return LoopCore.OK;
    }

    /**
     * The run report's six counts, derived once from the state's recorded results and adopted closures (issue #1537).
     * The state's <code>items</code> must be an array: a reader handed some other shape is refused rather than counted
     * as zero, because a count that counted nothing is a number nobody can act on.
     */
    static Map<String, Object> counts(Object state) {
        List<Object> items = Json.array(Json.get(state, "items"));
        long closed = 0;
        long adopted = 0;
        long misdiagnosed = 0;
        long skipped = 0;
        long blocked = 0;
        long cut = 0;
        for (Object value : items) {
            Map<String, Object> item = Json.object(value);
            switch (Json.stringOr(item, "result", "")) {
                case "done":
                    closed++;
                    if (Json.bool(item, "adopted", false)) {
                        adopted++;
                    }
                    break;
                case "falsified":
                    misdiagnosed++;
                    break;
                case "skipped":
                    skipped++;
                    break;
                case "blocked":
                    blocked++;
                    break;
                case "cut":
                    cut++;
                    break;
                default:
                    break;
            }
        }
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("closed", closed);
        answer.put("adopted", adopted);
        answer.put("misdiagnosed", misdiagnosed);
        answer.put("skipped", skipped);
        answer.put("blocked", blocked);
        answer.put("cut", cut);
        return answer;
    }

    /** The closing line a phase's answer is asked for; null for a phase this verb does not know. */
    private static Pattern closingLine(String role) {
        switch (role) {
            case "reviewer":
            case "reviewer-pre-gate":
                return Pattern.compile("^VERDICT:");
            case "change":
                return Pattern.compile("^LOOP-(DIFF-READY|GATE|VERDICT):");
            case "gate":
                return Pattern.compile("^LOOP-(GATE|VERDICT):");
            case "tail":
                return Pattern.compile("^LOOP-VERDICT:");
            default:
                return null;
        }
    }

    /** The five facts, from the file's text and the phase. */
    static Map<String, Object> read(String text, String role) {
        List<String> lines = lines(text);
        long bytes = text.getBytes(StandardCharsets.UTF_8).length;
        String verdict = null;
        String gate = null;
        boolean complete = false;
        if (bytes > 0 && text.endsWith("\n")) {
            Pattern closing = role.isEmpty() ? null : closingLine(role);
            if (closing == null) {
                complete = true;
            } else {
                for (String line : lines) {
                    if (closing.matcher(line).find()) {
                        complete = true;
                        break;
                    }
                }
            }
        }
        for (String line : lines) {
            if (verdict == null && line.startsWith("VERDICT: ")) {
                String word = line.substring("VERDICT: ".length());
                if (word.startsWith("PASS")) {
                    verdict = "PASS";
                } else if (word.startsWith("FAIL")) {
                    verdict = "FAIL";
                }
            }
            if (line.startsWith("LOOP-GATE: ")) {
                gate = line.substring("LOOP-GATE: ".length());
            }
        }
        boolean changeAnswered = field(lines, "LOOP-DIFF-READY") != null
                || field(lines, "LOOP-GATE") != null
                || field(lines, "LOOP-VERDICT") != null
                || field(lines, "LOOP-TIMEOUT") != null
                || field(lines, "LOOP-DEADLINE") != null;

        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("bytes", bytes);
        answer.put("complete", complete);
        answer.put("verdict", verdict);
        answer.put("gate", gate);
        answer.put("changeAnswered", changeAnswered);
        answer.put("lastLine", lastLine(text));
        return answer;
    }

    /** Whether the gate phase answered at all (#810): no bound ended it, and its own closing line arrived whole. */
    static boolean gateAnswered(String text, String role) {
        Map<String, Object> answer = read(text, role.isEmpty() ? "gate" : role);
        List<String> lines = lines(text);
        if (field(lines, "LOOP-TIMEOUT") != null || field(lines, "LOOP-DEADLINE") != null) {
            return false;
        }
        return Boolean.TRUE.equals(answer.get("complete"));
    }

    /**
     * The lines the keys are read from: one leading and one trailing backtick taken off each, which is the fence a
     * child may have written around its own line and not a fact about the answer (#793).
     */
    static List<String> lines(String text) {
        List<String> out = new java.util.ArrayList<>();
        for (String line : text.split("\n", -1)) {
            String value = line;
            if (value.startsWith("`")) {
                value = value.substring(1);
            }
            if (value.endsWith("`")) {
                value = value.substring(0, value.length() - 1);
            }
            out.add(value);
        }
        return out;
    }

    /** The last value a `<KEY>: ` line carries, or null — the rule `report_field` always had. */
    private static String field(List<String> lines, String key) {
        String value = null;
        String prefix = key + ": ";
        for (String line : lines) {
            if (line.startsWith(prefix)) {
                value = line.substring(prefix.length());
            }
        }
        return value;
    }

    /** The child's own last words: the last non-blank line, or empty (#212). */
    private static String lastLine(String text) {
        String[] raw = text.split("\n", -1);
        for (int i = raw.length - 1; i >= 0; i--) {
            if (!raw[i].strip().isEmpty()) {
                return raw[i];
            }
        }
        return "";
    }

    private static String document(Map<String, Object> answer) {
        StringBuilder out = new StringBuilder("{");
        boolean first = true;
        for (Map.Entry<String, Object> entry : answer.entrySet()) {
            if (!first) {
                out.append(',');
            }
            out.append(Json.quote(entry.getKey())).append(':').append(Spend.write(entry.getValue()));
            first = false;
        }
        return out.append('}').toString();
    }
}
