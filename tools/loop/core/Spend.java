import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * The <code>spend</code> verb: one fold of a child's event stream, one object (issue #1121).
 *
 * The fold lived in a 249-line <code>jq</code> expression in {@code tools/loop/state.sh}, called once per item, and
 * it was the largest single block of the stringly protocol. It answers turns, tokens, the context worst case, tool
 * calls, the phases, the roles and the models behind them, the share after the first gate, the reads a session
 * repeated and what a rotation of the stream took — all from one pass over the records.
 *
 * <pre>{@code
 * java -cp <classes> LoopCore spend --events items/21/events.jsonl --gate gate.sh --checks "loop-selftest.sh,…"
 * → {"tools":{…},"calls":312,"turns":118,"tokens":{…},"context":200949,…}
 * }</pre>
 *
 * The rules are the expression's, moved without changing a figure:
 *
 * <ul>
 * <li><b>A turn is the usage its last <code>message_update</code> carried</b>, or the one its <code>turn_end</code>
 * carries when no update survived a rotation.</li>
 * <li><b>A session is a phase</b>: its prompt names the role, its turns carry the spend and the clock, and the turns
 * before any <code>session</code> record are the <code>unattributed</code> region rather than a gap.</li>
 * <li><b>A bound is counted where the work was</b>: the calls that run the gate and the checks it would run are the
 * gate's bucket, a check a child ran by hand is <code>gateRepeat</code>, and a call narrowed to a case is the
 * iteration — one set of rules, shared with the run's live count.</li>
 * <li><b>A rotated stream is a lower bound</b> (issue #841): every figure is summed from what survived, so the object
 * names the rotation rather than reporting a quietly smaller maximum.</li>
 * </ul>
 */
final class Spend {

    private Spend() {
    }

    /** One call a turn made: the id it is attributed by, and whether it runs the gate or one of its checks. */
    private static final class Call {
        final String id;
        final boolean gate;

        Call(String id, boolean gate) {
            this.id = id;
            this.gate = gate;
        }
    }

    /** One turn: the usage it ended on, its clock, the model that answered it, and the calls it made. */
    private static final class Turn {
        Object usage;
        long ms;
        String model;
        final List<Call> calls = new ArrayList<>();

        long tokens() {
            return Spend.tokens(usage);
        }
    }

    /** One phase: the prompt that named it, its turns, and whether it stands before any session record. */
    private static final class Session {
        String prompt;
        boolean orphan = true;
        Object pendingUsage;
        final List<Turn> turns = new ArrayList<>();

        String role() {
            if (orphan) {
                return "unattributed";
            }
            String p = prompt == null ? "" : prompt.toLowerCase();
            if (p.contains("worker-tail")) {
                return "tail";
            }
            if (p.contains("pre-gate")) {
                return "reviewer-pre-gate";
            }
            if (p.contains("reviewer")) {
                return "reviewer";
            }
            return "worker";
        }
    }

    private static final class Request {
        String events = "";
        String gate = "";
        List<String> checks = List.of();
        Object withheld;
        Object repeats;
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
                case "--events":
                    request.events = value == null ? "" : value;
                    break;
                case "--gate":
                    request.gate = value == null ? "" : value;
                    break;
                case "--checks":
                    request.checks = split(value);
                    break;
                case "--withheld":
                    request.withheld = jsonOrNull(value);
                    break;
                case "--repeats":
                    request.repeats = jsonOrNull(value);
                    break;
                default:
                    System.err.println("loop-core: spend does not know '" + arg + "'");
                    return LoopCore.USAGE;
            }
        }
        if (request.events.isEmpty()) {
            System.err.println("loop-core: spend needs --events");
            return LoopCore.USAGE;
        }

        List<Object> events = new ArrayList<>();
        Path path = Path.of(request.events);
        if (Files.isRegularFile(path)) {
            try {
                for (String line : Files.readAllLines(path, StandardCharsets.UTF_8)) {
                    String text = line.strip();
                    if (text.isEmpty()) {
                        continue;
                    }
                    try {
                        events.add(Json.parse(text));
                    } catch (IllegalArgumentException ignored) {
                        // A record the stream could not close is not a record: the expression read the stream with
                        // `jq -s`, which drops a line it cannot parse the same way.
                    }
                }
            } catch (IOException e) {
                System.err.println("loop-core: the stream cannot be read (" + request.events + "): " + e.getMessage());
                return LoopCore.REFUSED;
            }
        }
        System.out.println(fold(events, request));
        return LoopCore.OK;
    }

    /** The whole object, in the order the expression emitted its fields. */
    static String fold(List<Object> events, Request request) {
        List<Turn> turns = turnsOf(events);
        List<Session> sessions = sessionsOf(events, request);

        long modelMs = 0;
        Set<String> gateIds = new LinkedHashSet<>();
        Set<String> checkIds = new LinkedHashSet<>();
        Map<String, Long> tools = new LinkedHashMap<>();
        long calls = 0;
        long turnEnds = 0;
        Map<String, String> readPaths = new LinkedHashMap<>();
        Long compacted = null;
        List<Map<String, Object>> rotations = new ArrayList<>();

        for (Object raw : events) {
            Map<String, Object> event = asObject(raw);
            String type = Json.stringOr(event, "type", "");
            switch (type) {
                case "turn_end": {
                    turnEnds++;
                    modelMs += Json.path(event, "message", "durationMs") instanceof Number n ? n.longValue() : 0;
                    for (Object content : contentOf(event)) {
                        Map<String, Object> call = asObject(content);
                        if (!"toolCall".equals(Json.stringOr(call, "type", ""))) {
                            continue;
                        }
                        String id = Json.stringOr(call, "id", "");
                        String command = commandOf(call);
                        boolean check = isCheck(command, request);
                        boolean gate = isGate(command, request);
                        if (gate) {
                            gateIds.add(id);
                        }
                        if (check) {
                            checkIds.add(id);
                        }
                        String name = Json.stringOr(call, "name", "");
                        if ("ctx_read".equals(name) || "read".equals(name)) {
                            String p = Json.path(call, "arguments", "path") != null
                                    ? String.valueOf(Json.path(call, "arguments", "path"))
                                    : Json.path(call, "arguments", "file_path") != null
                                            ? String.valueOf(Json.path(call, "arguments", "file_path"))
                                            : "";
                            if (!p.isEmpty()) {
                                readPaths.put(id, p);
                            }
                        }
                    }
                    break;
                }
                case "tool_execution_start": {
                    String name = Json.stringOr(event, "toolName", "");
                    if ("ctx_read".equals(name) || "read".equals(name)) {
                        Object p = Json.path(event, "args", "path");
                        if (p == null) {
                            p = Json.path(event, "args", "file_path");
                        }
                        String text = p == null ? "" : String.valueOf(p);
                        if (!text.isEmpty()) {
                            readPaths.put(Json.stringOr(event, "toolCallId", ""), text);
                        }
                    }
                    break;
                }
                case "tool_execution_end": {
                    calls++;
                    String name = Json.stringOr(event, "toolName", "");
                    tools.merge(name, 1L, Long::sum);
                    break;
                }
                case "compaction_end": {
                    Object before = Json.path(event, "result", "tokensBefore");
                    if (before instanceof Number n) {
                        long value = n.longValue();
                        compacted = compacted == null ? value : Math.max(compacted, value);
                    }
                    break;
                }
                case "stream_rotation":
                    rotations.add(event);
                    break;
                default:
                    break;
            }
        }

        long gateMs = 0;
        long otherMs = 0;
        long repeatCalls = 0;
        long repeatMs = 0;
        for (Object raw : events) {
            Map<String, Object> event = asObject(raw);
            if (!"tool_execution_end".equals(Json.stringOr(event, "type", ""))) {
                continue;
            }
            String id = Json.stringOr(event, "toolCallId", "");
            long ms = Json.path(event, "durationMs") instanceof Number n ? n.longValue() : 0;
            boolean gate = gateIds.contains(id) || checkIds.contains(id);
            if (gate) {
                gateMs += ms;
            } else {
                otherMs += ms;
            }
            if (checkIds.contains(id) && !gateIds.contains(id)) {
                repeatCalls++;
                repeatMs += ms;
            }
        }

        // The reads a session repeated: a path the same session had already read, with the characters the call
        // returned. A reviewer reading what the worker read is a new conversation, so the session is the scope.
        Map<String, Integer> seen = new LinkedHashMap<>();
        long dupReads = 0;
        long dupChars = 0;
        long reads = 0;
        // What the item's own reading cost (issue #1502): the bytes every read answered and the paths that answered the
        // most of them. `dupChars` says what was paid twice; this says what was paid at all, which is the figure a
        // child that opened `run.sh`, `state.sh` and `child.sh` cannot show anywhere else — the three are ~101 000
        // tokens, 40 % of a 250 000 window, spent before the child reasons about the item.
        long readChars = 0;
        Map<String, Long> pathChars = new LinkedHashMap<>();
        // The walk the expression makes: the session counter advances on a `session` record and a read is priced when
        // its `tool_execution_end` arrives. The path a call named is collected over the whole stream first — from its
        // `tool_execution_start` or, for a harness that reports the call only in the turn, from its `toolCall` block —
        // because a real stream closes the call before it closes the turn that names it.
        long s = 0;
        Map<String, String> paths = new LinkedHashMap<>();
        for (Object raw : events) {
            Map<String, Object> event = asObject(raw);
            if ("tool_execution_start".equals(Json.stringOr(event, "type", ""))) {
                String name = Json.stringOr(event, "toolName", "");
                if ("ctx_read".equals(name) || "read".equals(name)) {
                    Object p = Json.path(event, "args", "path");
                    if (p == null) {
                        p = Json.path(event, "args", "file_path");
                    }
                    if (p != null && !String.valueOf(p).isEmpty()) {
                        paths.put(Json.stringOr(event, "toolCallId", ""), String.valueOf(p));
                    }
                }
                continue;
            }
            if (!"turn_end".equals(Json.stringOr(event, "type", ""))) {
                continue;
            }
            for (Object content : contentOf(event)) {
                Map<String, Object> call = asObject(content);
                if (!"toolCall".equals(Json.stringOr(call, "type", ""))) {
                    continue;
                }
                String name = Json.stringOr(call, "name", "");
                if (!("ctx_read".equals(name) || "read".equals(name))) {
                    continue;
                }
                Object p = Json.path(call, "arguments", "path");
                if (p == null) {
                    p = Json.path(call, "arguments", "file_path");
                }
                String text = p == null ? "" : String.valueOf(p);
                if (!text.isEmpty()) {
                    paths.put(Json.stringOr(call, "id", ""), text);
                }
            }
        }
        for (Object raw : events) {
            Map<String, Object> event = asObject(raw);
            String type = Json.stringOr(event, "type", "");
            if ("session".equals(type)) {
                s++;
                continue;
            }
            if (!"tool_execution_end".equals(type)) {
                continue;
            }
            String name = Json.stringOr(event, "toolName", "");
            String p = paths.getOrDefault(Json.stringOr(event, "toolCallId", ""), "");
            if (!(("ctx_read".equals(name) || "read".equals(name)) && !p.isEmpty())) {
                continue;
            }
            reads++;
            long chars = resultChars(event);
            readChars += chars;
            if (chars > 0) {
                pathChars.merge(p, chars, Long::sum);
            }
            String key = s + "|" + p;
            Integer already = seen.get(key);
            if (already != null && already > 0) {
                dupReads++;
                dupChars += chars;
                seen.put(key, already + 1);
            } else {
                seen.put(key, 1);
            }
        }

        long turnMax = 0;
        for (Turn turn : turns) {
            long input = usageField(turn.usage, "input") + usageField(turn.usage, "cacheRead");
            turnMax = Math.max(turnMax, input);
        }
        long context = Math.max(turnMax, compacted == null ? 0 : compacted);

        Map<String, Object> roles = new LinkedHashMap<>();
        roles.put("worker", null);
        roles.put("reviewer", null);
        roles.put("reviewer-pre-gate", null);
        roles.put("tail", null);
        roles.put("unattributed", null);
        Map<String, Map<String, Long>> roleModels = new LinkedHashMap<>();
        for (String role : List.of("worker", "reviewer", "reviewer-pre-gate", "tail", "unattributed")) {
            roleModels.put(role, null);
        }
        long gatedAfter = 0;
        long gatedTotal = 0;
        long gatedSessions = 0;
        for (Session session : sessions) {
            long sessionTokens = 0;
            Map<String, Long> models = new LinkedHashMap<>();
            for (Turn turn : session.turns) {
                long t = turn.tokens();
                sessionTokens += t;
                if (turn.model != null) {
                    models.merge(turn.model, t, Long::sum);
                }
            }
            String role = session.role();
            if (sessionTokens > 0) {
                long previous = roles.get(role) instanceof Number n ? n.longValue() : 0;
                roles.put(role, previous + sessionTokens);
            }
            if (!models.isEmpty()) {
                Map<String, Long> into = roleModels.get(role);
                if (into == null) {
                    into = new LinkedHashMap<>();
                    roleModels.put(role, into);
                }
                for (Map.Entry<String, Long> entry : models.entrySet()) {
                    into.merge(entry.getKey(), entry.getValue(), Long::sum);
                }
            }
            if (!session.orphan) {
                int gateAt = -1;
                for (int i = 0; i < session.turns.size(); i++) {
                    for (Call call : session.turns.get(i).calls) {
                        if (call.gate) {
                            gateAt = i;
                            break;
                        }
                    }
                    if (gateAt >= 0) {
                        break;
                    }
                }
                if (gateAt >= 0) {
                    long after = 0;
                    long total = 0;
                    for (int i = 0; i < session.turns.size(); i++) {
                        total += session.turns.get(i).tokens();
                        if (i >= gateAt) {
                            after += session.turns.get(i).tokens();
                        }
                    }
                    gatedAfter += after;
                    gatedTotal += total;
                    gatedSessions++;
                }
            }
        }

        StringBuilder out = new StringBuilder("{");
        field(out, "tools", tools.isEmpty() ? null : toolsOf(tools));
        field(out, "calls", turnEnds > 0 ? calls : null);
        field(out, "turns", turnEnds > 0 ? turnEnds : null);
        field(out, "tokens", tokensOf(turns));
        field(out, "cost", costOf(turns));
        field(out, "context", context > 0 ? context : null);
        field(out, "reads", reads > 0 ? reads : null);
        field(out, "dupReads", reads > 0 ? dupReads : null);
        field(out, "dupChars", reads > 0 ? dupChars : null);
        field(out, "readChars", reads > 0 ? readChars : null);
        field(out, "readFiles", reads > 0 ? readFilesOf(pathChars) : null);
        field(out, "withheld", request.withheld);
        field(out, "repeatReads", request.repeats);
        field(out, "phases", (modelMs + gateMs + otherMs) == 0 ? null : phasesOf(modelMs, gateMs, otherMs));
        field(out, "roles", anyNonNull(roles) ? roles : null);
        field(out, "roleModels", anyNonNull(roleModels) ? roleModels : null);
        field(out, "afterGate", gatedSessions == 0 ? null : afterGateOf(gatedAfter, gatedTotal, gatedSessions));
        field(out, "gateRepeat", repeatCalls == 0 ? null : repeatOf(repeatCalls, repeatMs));
        field(out, "streamRotation", rotations.isEmpty() ? null : rotationOf(rotations));
        out.append('}');
        return out.toString();
    }

    // ---------------------------------------------------------------- the stream's shapes

    private static List<Object> contentOf(Map<String, Object> event) {
        Object content = Json.path(event, "message", "content");
        return content instanceof List ? Json.array(content) : List.of();
    }

    private static String commandOf(Map<String, Object> call) {
        Object arguments = Json.get(call, "arguments");
        Object command = arguments == null ? null : Json.get(asObject(arguments), "command");
        return command == null ? "" : String.valueOf(command);
    }

    private static long resultChars(Map<String, Object> event) {
        Object content = Json.path(event, "result", "content");
        if (!(content instanceof List)) {
            return 0;
        }
        long chars = 0;
        for (Object part : Json.array(content)) {
            Object text = Json.get(asObject(part), "text");
            if (text != null) {
                chars += String.valueOf(text).length();
            }
        }
        return chars;
    }

    static List<String> split(String value) {
        List<String> out = new ArrayList<>();
        if (value == null || value.isEmpty()) {
            return out;
        }
        for (String item : value.split("[,\\s]+")) {
            if (!item.isEmpty()) {
                out.add(item);
            }
        }
        return out;
    }

    private static Object jsonOrNull(String value) {
        if (value == null || value.isEmpty() || "-".equals(value)) {
            return null;
        }
        if ("null".equals(value)) {
            return null;
        }
        try {
            String text = value.trim();
            if (text.matches("[0-9]+")) {
                return Long.parseLong(text);
            }
            return Json.parse(text);
        } catch (IllegalArgumentException e) {
            return null;
        }
    }

    // ---------------------------------------------------------------- the gate and its checks

    /** The words a command narrows to, split the way the shell's own rule splits them. */
    static List<String> words(String command) {
        List<String> out = new ArrayList<>();
        if (command == null) {
            return out;
        }
        for (String word : command.split("[ \\t;|&]+")) {
            if (!word.isEmpty()) {
                out.add(word);
            }
        }
        return out;
    }

    private static boolean assignment(String word) {
        return word.matches("^[A-Za-z_][A-Za-z0-9_]*=.*");
    }

    private static boolean wrapper(String word) {
        return List.of("bash", "sh", "exec", "command", "timeout", "env", "nohup").contains(word);
    }

    /** The programme a segment runs, once its assignments and wrappers are read past. */
    private static String runWord(List<String> segment) {
        int i = 0;
        if (!segment.isEmpty() && "cd".equals(segment.get(0))) {
            i = 2;
        }
        while (i < segment.size()) {
            String word = segment.get(i);
            if (assignment(word) || wrapper(word)) {
                if ("timeout".equals(word) && i + 1 < segment.size() && segment.get(i + 1).matches("^[0-9].*")) {
                    i += 2;
                } else {
                    i += 1;
                }
                continue;
            }
            break;
        }
        return i < segment.size() ? segment.get(i) : "";
    }

    private static boolean whole(List<String> segment) {
        for (String word : segment) {
            if (word.matches("^--(case|tests)=.*") || "".equals(word)) {
                return false;
            }
            if ("--case".equals(word) || "--tests".equals(word) || "--plan".equals(word)
                    || "--list".equals(word) || "--help".equals(word) || "-h".equals(word)) {
                return false;
            }
        }
        return true;
    }

    private static List<List<String>> segments(String command) {
        List<List<String>> out = new ArrayList<>();
        if (command == null || command.isEmpty()) {
            return out;
        }
        for (String part : command.split("[;&|]+")) {
            List<String> words = words(part);
            if (!words.isEmpty()) {
                out.add(words);
            }
        }
        return out;
    }

    private static boolean matches(String programme, String wanted) {
        return programme.equals(wanted) || programme.endsWith("/" + wanted);
    }

    static boolean isCheck(String command, Request request) {
        for (List<String> segment : segments(command)) {
            String programme = runWord(segment);
            for (String check : request.checks) {
                if (matches(programme, check)) {
                    return !words(command).contains("--plan");
                }
            }
        }
        return false;
    }

    static boolean isWholeCheck(String command, Request request) {
        for (List<String> segment : segments(command)) {
            String programme = runWord(segment);
            for (String check : request.checks) {
                if (matches(programme, check) && whole(segment)) {
                    return true;
                }
            }
        }
        return false;
    }

    static boolean isGate(String command, Request request) {
        boolean gate = false;
        if (!request.gate.isEmpty()) {
            for (List<String> segment : segments(command)) {
                if (matches(runWord(segment), request.gate) && !words(command).contains("--plan")) {
                    gate = true;
                    break;
                }
            }
        }
        return gate || isWholeCheck(command, request);
    }

    // ---------------------------------------------------------------- turns and sessions

    private static List<Turn> turnsOf(List<Object> events) {
        List<Turn> done = new ArrayList<>();
        Object current = null;
        for (Object raw : events) {
            Map<String, Object> event = asObject(raw);
            String type = Json.stringOr(event, "type", "");
            if ("message_update".equals(type) && Json.get(event, "usage") instanceof Map) {
                current = Json.get(event, "usage");
            } else if ("turn_end".equals(type)) {
                Object usage = current != null ? current : Json.path(event, "message", "usage");
                if (usage != null) {
                    Turn turn = new Turn();
                    turn.usage = usage;
                    done.add(turn);
                }
                current = null;
            }
        }
        if (current != null) {
            Turn turn = new Turn();
            turn.usage = current;
            done.add(turn);
        }
        return done;
    }

    private static List<Session> sessionsOf(List<Object> events, Request request) {
        List<Session> done = new ArrayList<>();
        Session current = new Session();
        for (Object raw : events) {
            Map<String, Object> event = asObject(raw);
            String type = Json.stringOr(event, "type", "");
            if ("session".equals(type)) {
                if (!current.turns.isEmpty()) {
                    done.add(current);
                }
                current = new Session();
                current.orphan = false;
            } else if ("message_start".equals(type)
                    && "user".equals(Json.path(event, "message", "role") == null ? "" : String.valueOf(Json.path(event, "message", "role")))
                    && current.prompt == null) {
                Object content = Json.path(event, "message", "content");
                if (content instanceof List) {
                    StringBuilder text = new StringBuilder();
                    for (Object part : Json.array(content)) {
                        Object piece = Json.get(asObject(part), "text");
                        if (piece != null) {
                            text.append(String.valueOf(piece));
                        }
                    }
                    current.prompt = text.toString();
                } else {
                    current.prompt = content == null ? "" : String.valueOf(content);
                }
            } else if ("message_update".equals(type) && Json.get(event, "usage") instanceof Map) {
                current.pendingUsage = Json.get(event, "usage");
            } else if ("turn_end".equals(type)) {
                Turn turn = new Turn();
                turn.usage = current.pendingUsage != null ? current.pendingUsage : Json.path(event, "message", "usage");
                turn.ms = Json.path(event, "message", "durationMs") instanceof Number n ? n.longValue() : 0;
                Object model = Json.path(event, "message", "responseModel");
                if (model == null) {
                    model = Json.path(event, "message", "model");
                }
                turn.model = model instanceof String text && !text.isEmpty() ? text : null;
                for (Object content : contentOf(event)) {
                    Map<String, Object> call = asObject(content);
                    if ("toolCall".equals(Json.stringOr(call, "type", ""))) {
                        turn.calls.add(new Call(Json.stringOr(call, "id", ""), isGate(commandOf(call), request)));
                    }
                }
                current.turns.add(turn);
                current.pendingUsage = null;
            }
        }
        if (current.pendingUsage != null) {
            Turn turn = new Turn();
            turn.usage = current.pendingUsage;
            current.turns.add(turn);
        }
        if (!current.turns.isEmpty()) {
            done.add(current);
        }
        return done;
    }

    // ---------------------------------------------------------------- the figures

    static long tokens(Object usage) {
        if (usage == null) {
            return 0;
        }
        Map<String, Object> map = asObject(usage);
        return usageField(usage, "input") + usageField(usage, "output")
                + usageField(usage, "cacheRead") + usageField(usage, "cacheWrite");
    }

    private static long usageField(Object usage, String key) {
        if (!(usage instanceof Map)) {
            return 0;
        }
        Object value = Json.get(asObject(usage), key);
        return value instanceof Number n ? n.longValue() : 0;
    }

    private static Object tokensOf(List<Turn> turns) {
        if (turns.isEmpty()) {
            return null;
        }
        long input = 0;
        long output = 0;
        long cacheRead = 0;
        long cacheWrite = 0;
        for (Turn turn : turns) {
            input += usageField(turn.usage, "input");
            output += usageField(turn.usage, "output");
            cacheRead += usageField(turn.usage, "cacheRead");
            cacheWrite += usageField(turn.usage, "cacheWrite");
        }
        if (input + output + cacheRead + cacheWrite == 0) {
            return null;
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("input", input);
        out.put("output", output);
        out.put("cacheRead", cacheRead);
        out.put("cacheWrite", cacheWrite);
        return out;
    }

    private static Object costOf(List<Turn> turns) {
        if (turns.isEmpty()) {
            return null;
        }
        double total = 0;
        for (Turn turn : turns) {
            Object cost = Json.path(turn.usage, "cost", "total");
            if (cost instanceof Number n) {
                total += n.doubleValue();
            }
        }
        return total > 0 ? total : null;
    }

    private static Object toolsOf(Map<String, Long> tools) {
        Map<String, Object> out = new LinkedHashMap<>();
        List<String> names = new ArrayList<>(tools.keySet());
        names.sort(String::compareTo);
        for (String name : names) {
            out.put(name, tools.get(name));
        }
        return out;
    }

    private static Object phasesOf(long modelMs, long gateMs, long otherMs) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("modelMs", modelMs);
        out.put("gateMs", gateMs);
        out.put("otherMs", otherMs);
        return out;
    }

    private static Object afterGateOf(long after, long total, long sessions) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("tokens", after);
        out.put("total", total);
        out.put("sessions", sessions);
        return out;
    }

    // The files a reading spent its characters on (issue #1502): the three that answered the most, largest first, with
    // the share each is of the whole. Three and not all of them, because the line exists to name the file a child could
    // not afford — a tree's tail of one-line files is what `readChars` already totals.
    private static Object readFilesOf(Map<String, Long> pathChars) {
        List<Map<String, Object>> all = new ArrayList<>();
        for (Map.Entry<String, Long> entry : pathChars.entrySet()) {
            Map<String, Object> one = new LinkedHashMap<>();
            one.put("path", entry.getKey());
            one.put("chars", entry.getValue());
            all.add(one);
        }
        all.sort((a, b) -> Long.compare((Long) b.get("chars"), (Long) a.get("chars")));
        return all.size() <= 3 ? all : new ArrayList<>(all.subList(0, 3));
    }

    private static Object repeatOf(long calls, long ms) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("calls", calls);
        out.put("ms", ms);
        return out;
    }

    private static Object rotationOf(List<Map<String, Object>> rotations) {
        long droppedTurnEnds = 0;
        long droppedBytes = 0;
        long turnsSummarised = 0;
        long turnsKept = 0;
        for (Map<String, Object> record : rotations) {
            droppedTurnEnds = Math.max(droppedTurnEnds, Json.integer(record, "dropped_turn_ends", 0));
            droppedBytes += Json.integer(record, "dropped_bytes", 0);
            turnsSummarised = Math.max(turnsSummarised, Json.integer(record, "turns_summarised", 0));
            turnsKept = Math.max(turnsKept, Json.integer(record, "turns_kept", 0));
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("droppedTurnEnds", droppedTurnEnds);
        out.put("droppedBytes", droppedBytes);
        out.put("turnsSummarised", turnsSummarised);
        out.put("turnsKept", turnsKept);
        return out;
    }

    private static boolean anyNonNull(Map<String, ?> map) {
        for (Object value : map.values()) {
            if (value != null) {
                return true;
            }
        }
        return false;
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> asObject(Object value) {
        return value instanceof Map ? (Map<String, Object>) value : Map.of();
    }

    // ---------------------------------------------------------------- the writer

    private static void field(StringBuilder out, String key, Object value) {
        if (out.charAt(out.length() - 1) != '{') {
            out.append(',');
        }
        out.append(Json.quote(key)).append(':').append(write(value));
    }

    static String write(Object value) {
        if (value == null) {
            return "null";
        }
        if (value instanceof String text) {
            return Json.quote(text);
        }
        if (value instanceof Boolean || value instanceof Number) {
            return String.valueOf(value);
        }
        if (value instanceof Map<?, ?> map) {
            StringBuilder out = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                if (!first) {
                    out.append(',');
                }
                out.append(Json.quote(String.valueOf(entry.getKey()))).append(':').append(write(entry.getValue()));
                first = false;
            }
            return out.append('}').toString();
        }
        if (value instanceof List<?> list) {
            StringBuilder out = new StringBuilder("[");
            boolean first = true;
            for (Object item : list) {
                if (!first) {
                    out.append(',');
                }
                out.append(write(item));
                first = false;
            }
            return out.append(']').toString();
        }
        return Json.quote(String.valueOf(value));
    }
}
