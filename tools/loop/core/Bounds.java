import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * The <code>bounds</code> verb's first subject: the key a role's bound is read from, the number it answers, and
 * whether a key the profile records answered it (issue #1132).
 *
 * The shell resolved these two bounds twice — <code>tools/loop/child.sh</code> composed
 * <code>LOOP_CHILD_TURNS_MAX_&lt;ROLE&gt;</code> in one function and <code>LOOP_ITEM_CONTEXT_MAX_&lt;ROLE&gt;</code>
 * in another, and reduced every shape that was not a number to one number, so absent, recorded empty and recorded
 * as a word were the same answer and no case could tell them apart. What the two readers get here is one derivation
 * with three facts in it, and one call answers every ask a phase has:
 *
 * <pre>
 * loop-core bounds key --conf &lt;profile&gt; --ask PREFIX,role,fallback [--ask …]
 * {"bounds":[{"fired":true,"key":"LOOP_CHILD_TURNS_MAX_WORKER","prefix":"LOOP_CHILD_TURNS_MAX","role":"worker","value":200}]}
 * </pre>
 *
 * <ul>
 * <li>{@code key} — <code>&lt;prefix&gt;_&lt;ROLE&gt;</code>, the role upper-cased with its hyphens read as
 * underscores, which is the shape the profile writes and the shape the shell composed before this verb existed.</li>
 * <li>{@code value} — the recorded number, or the ask's own fallback. The fallback is the caller's because the two
 * prefixes have two (<code>0</code> for the turns, the item's own stop for the context); a verb that knew which is
 * which would be a second reader.</li>
 * <li>{@code fired} — true only when the profile records a value at that key that is a number. A key recorded
 * empty, a key the profile does not record, and a value that is not a number all answer <code>false</code> and the
 * fallback; a recorded <code>0</code> answers <code>true</code> with <code>0</code>, and <code>0 = no bound</code> is
 * the reader's rule and not this verb's.</li>
 * </ul>
 *
 * The profile is read as the run sources it: one <code>KEY=VALUE</code> line per record, the last record winning, a
 * surrounding pair of quotes stripped, and a line that is not a record skipped. Nothing else is parsed — a value with
 * an inline comment is not a number and is therefore no answer, which is the rule the shell's
 * <code>case "$value" in ''|*[!0-9]*)</code> had (design, "The single fix").
 *
 * Nothing is enforced here: the fork, the wait and the kill stay in the shell, and so does the call site that decides
 * which key the transcript names. This verb answers, and the reader spends.
 */
public final class Bounds {

    /** One ask of one bound: the key prefix, the role whose number it is, and the answer when no key fires. */
    static final class Ask {
        private final String prefix;
        private final String role;
        private final long fallback;

        Ask(String prefix, String role, long fallback) {
            this.prefix = prefix;
            this.role = role;
            this.fallback = fallback;
        }

        /** The key this role's bound is read from: the prefix, an underscore, and the role as the profile spells it. */
        String key() {
            return prefix + "_" + role.toUpperCase(Locale.ROOT).replace('-', '_');
        }
    }

    /** A refusal: the call named something this verb cannot answer, and the line has already been printed. */
    static final class Refusal extends Exception {
        private static final long serialVersionUID = 1L;

        Refusal(String message) {
            super(message);
        }
    }

    /** <code>bounds key --conf &lt;file&gt; --ask &lt;prefix,role,fallback&gt;…</code> */
    public static int run(String[] args) {
        if (args.length == 0) {
            System.err.println("loop-core: bounds needs a verb (key)");
            return LoopCore.USAGE;
        }
        String verb = args[0];
        if (!verb.equals("key")) {
            System.err.println("loop-core: bounds does not know the verb '" + verb + "'");
            return LoopCore.UNKNOWN_VERB;
        }
        Path conf = null;
        List<Ask> asks = new ArrayList<>();
        for (int i = 1; i < args.length; i++) {
            String arg = args[i];
            if (arg.equals("--conf") && i + 1 < args.length) {
                conf = Path.of(args[++i]);
            } else if (arg.equals("--ask") && i + 1 < args.length) {
                try {
                    asks.add(parseAsk(args[++i]));
                } catch (Refusal refused) {
                    System.err.println("loop-core: " + refused.getMessage());
                    return LoopCore.USAGE;
                }
            } else {
                System.err.println("loop-core: bounds " + verb + " does not know the argument '" + arg + "'");
                return LoopCore.USAGE;
            }
        }
        if (conf == null) {
            System.err.println("loop-core: bounds key needs --conf <file>");
            return LoopCore.USAGE;
        }
        if (asks.isEmpty()) {
            System.err.println("loop-core: bounds key needs at least one --ask <prefix,role,fallback>");
            return LoopCore.USAGE;
        }
        try {
            System.out.println(State.render(answer(read(conf), asks)));
            return LoopCore.OK;
        } catch (Refusal refused) {
            System.err.println("loop-core: " + refused.getMessage());
            return LoopCore.REFUSED;
        } catch (IOException failed) {
            System.err.println("loop-core: " + conf + ": " + failed.getMessage());
            return LoopCore.REFUSED;
        }
    }

    /** <code>&lt;prefix&gt;,&lt;role&gt;,&lt;fallback&gt;</code> — three fields, and the fallback is a number. */
    static Ask parseAsk(String text) throws Refusal {
        String[] parts = text.split(",", -1);
        if (parts.length != 3) {
            throw new Refusal("an ask is <prefix>,<role>,<fallback> — got '" + text + "'");
        }
        String prefix = parts[0].trim();
        String role = parts[1].trim();
        String fallback = parts[2].trim();
        if (prefix.isEmpty() || role.isEmpty()) {
            throw new Refusal("an ask needs a key prefix and a role — got '" + text + "'");
        }
        Long number = number(fallback);
        if (number == null) {
            throw new Refusal("an ask's fallback is a number — got '" + text + "'");
        }
        return new Ask(prefix, role, number.longValue());
    }

    /** One answer per ask, in the caller's order: the key, the number it answered, and whether the key fired. */
    static Map<String, Object> answer(Map<String, String> profile, List<Ask> asks) {
        List<Object> answers = new ArrayList<>();
        for (Ask ask : asks) {
            String key = ask.key();
            Long recorded = number(profile.get(key));
            boolean fired = recorded != null;
            Map<String, Object> one = new LinkedHashMap<>();
            one.put("prefix", ask.prefix);
            one.put("role", ask.role);
            one.put("key", key);
            one.put("value", fired ? recorded : Long.valueOf(ask.fallback));
            one.put("fired", Boolean.valueOf(fired));
            answers.add(one);
        }
        Map<String, Object> document = new LinkedHashMap<>();
        document.put("bounds", answers);
        return document;
    }

    /**
     * The profile as the run sources it: one <code>KEY=VALUE</code> record per line, the last record winning, a
     * surrounding pair of quotes stripped, and a line that is not a record skipped. A file that cannot be read is a
     * refusal — an answer composed from half a profile is a bound nobody recorded.
     */
    static Map<String, String> read(Path file) throws IOException, Refusal {
        if (!Files.isReadable(file)) {
            throw new Refusal("the profile is not readable: " + file);
        }
        Map<String, String> profile = new LinkedHashMap<>();
        for (String line : Files.readAllLines(file, StandardCharsets.UTF_8)) {
            int equals = line.indexOf('=');
            if (equals <= 0) {
                continue;
            }
            String key = line.substring(0, equals).trim();
            if (!key.matches("[A-Za-z_][A-Za-z0-9_]*")) {
                continue;
            }
            String value = line.substring(equals + 1).trim();
            if (value.length() >= 2) {
                char first = value.charAt(0);
                char last = value.charAt(value.length() - 1);
                if ((first == '"' && last == '"') || (first == '\'' && last == '\'')) {
                    value = value.substring(1, value.length() - 1);
                }
            }
            profile.put(key, value);
        }
        return profile;
    }

    /**
     * The one shape a recorded bound may have: ASCII digits and nothing else — no sign, no space, no comment, no
     * Unicode digit — and a number the caller can hold. Anything else is no answer at all, which is the rule the
     * shell's <code>case "$value" in ''|*[!0-9]*)</code> had.
     */
    static Long number(String value) {
        if (value == null || value.isEmpty()) {
            return null;
        }
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            if (c < '0' || c > '9') {
                return null;
            }
        }
        try {
            return Long.valueOf(value);
        } catch (NumberFormatException tooLarge) {
            return null;
        }
    }
}
