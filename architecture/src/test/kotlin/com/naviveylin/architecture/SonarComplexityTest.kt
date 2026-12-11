package com.naviveylin.architecture

import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The seven `kotlin:S3776` findings the analysis reports at HIGH on this tree are cleared at their function.
 *
 * The analyzer's own count is not readable from the tree: the scan runs in CI, its record leaves the repository,
 * and the finding's number is a property of the analysis, not of a file. So the tree carries the rule's own
 * budget — this test — which counts, per named function, at least what `kotlin:S3776` counts:
 *
 *  * each `if` (an `else if` costs one and opens no nesting), `for`, `while`, `catch` and `when` one plus one per
 *    enclosing brace block — a block is at least one nesting level, so this is never smaller than the analyzer's
 *    nesting level;
 *  * each `when` entry one, and each bare `else` one;
 *  * each `&&` and each `||` one — the analyzer counts a sequence of them once, so counting every occurrence is
 *    never smaller.
 *
 * The result is therefore an upper bound of the analyzer's own number: a function under this budget is under the
 * rule's allowance, and a function the analysis reports at or above the allowance — the seven in [findings] — is
 * over this budget too. The allowances and the reported numbers are the analysis of 2026-12-11T10:27:34Z on
 * revision 785bba2d, the record the item's decision names.
 */
class SonarComplexityTest {

    /** One reported finding: the file, the function at the reported line and the allowance it was measured against. */
    private data class Finding(val path: String, val function: String, val allowance: Int, val reported: Int)

    private val findings = listOf(
        Finding(SCREEN_CONTENT, "MapCanvasScreenContent", 45, 60),
        Finding(MAP_BAND, "MapCanvasMapBandContent", 45, 50),
        Finding(ROUTE_PANEL, "RoutePanel", 45, 48),
        Finding(RENDER_PATH, "renderFromTiles", 15, 24),
        Finding(FOLLOW_WIRING, "wireFollowMode", 15, 19),
        Finding(FOLLOW_WIRING, "wireFixQuality", 15, 16),
        Finding(ROUTE, "segmentScreenBox", 15, 17),
    )

    @Test
    fun theSevenReportedFunctionsAreUnderTheirAllowance() {
        val measured = findings.map { it to S3776.of(ProjectRoot.resolve(it.path).readText(), it.function) }
        val over = measured.filter { (finding, value) -> value > finding.allowance }
        val detail = measured.joinToString("\n") { (finding, value) ->
            "${finding.path}:${finding.function} = $value (allowance ${finding.allowance}, analysis ${finding.reported})"
        }
        assertTrue(
            "the analysis reports 7 functions at or above the allowance; ${over.size} of them are still over the " +
                "tree's own budget:\n" +
                over.joinToString("\n") { (finding, value) ->
                    "${finding.path}:${finding.function} = $value > ${finding.allowance}"
                } + "\nall measured:\n" + detail,
            over.isEmpty(),
        )
    }

    private companion object {
        const val SCREEN_CONTENT = "app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenContent.kt"
        const val MAP_BAND = "app/src/main/java/com/naviveylin/platform/map/MapCanvasMapBand.kt"
        const val ROUTE_PANEL = "app/src/main/java/com/naviveylin/ui/route/RoutePanel.kt"
        const val RENDER_PATH = "app/src/main/java/com/naviveylin/platform/map/MapRendererRenderPath.kt"
        const val FOLLOW_WIRING = "app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelFollowWiring.kt"
        const val ROUTE = "app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelRoute.kt"
    }
}

/**
 * The rule's count for one function of one source file, as an upper bound of `kotlin:S3776` (see the class note).
 */
private object S3776 {

    private val controlWords = setOf("if", "for", "while", "catch")

    fun of(source: String, function: String): Int = score(bodyOf(source, function))

    /** The body of [function]: the text between the braces that follow its parameter list. */
    private fun bodyOf(source: String, function: String): String {
        val declaration = Regex("""fun\s+(?:[\w.<>?, ]+\.)?\Q$function\E\s*\(""").find(source)
            ?: throw AssertionError("no declaration of `fun ...$function(` in the source")
        val openParen = source.indexOf('(', declaration.range.last - 1)
        val closeParen = matching(source, openParen, '(', ')')
        val openBrace = source.indexOf('{', closeParen)
        require(openBrace >= 0) { "`$function` has no body: the change is measured on a function with a body" }
        val closeBrace = matching(source, openBrace, '{', '}')
        return source.substring(openBrace + 1, closeBrace)
    }

    private fun matching(source: String, from: Int, open: Char, close: Char): Int {
        var depth = 0
        var index = from
        while (index < source.length) {
            when (val c = source[index]) {
                '"' -> index = skipQuoted(source, index)
                '\'' -> index = skipChar(source, index)
                '/' -> if (source.getOrNull(index + 1) == '/') {
                    index = source.indexOf('\n', index).let { if (it < 0) source.length else it }
                } else if (source.getOrNull(index + 1) == '*') {
                    index = source.indexOf("*/", index + 2).let { if (it < 0) source.length else it + 1 }
                }
                open -> depth += 1
                close -> {
                    depth -= 1
                    if (depth == 0) return index
                }
            }
            index += 1
        }
        throw AssertionError("unbalanced `$open` at $from")
    }

    private fun skipQuoted(source: String, from: Int): Int {
        if (source.startsWith("\"\"\"", from)) {
            val end = source.indexOf("\"\"\"", from + 3)
            return if (end < 0) source.length - 1 else end + 2
        }
        var index = from + 1
        while (index < source.length) {
            when (source[index]) {
                '\\' -> index += 1
                '"' -> return index
            }
            index += 1
        }
        return source.length - 1
    }

    private fun skipChar(source: String, from: Int): Int {
        var index = from + 1
        while (index < source.length) {
            when (source[index]) {
                '\\' -> index += 1
                '\'' -> return index
            }
            index += 1
        }
        return source.length - 1
    }

    /** `else if` and `else ->` are neither a bare `else` branch nor a cost of their own. */
    private fun elseOpensALeadingWord(body: String, afterElse: Int): Boolean {
        var index = afterElse + 1
        while (index < body.length && body[index].isWhitespace()) index += 1
        if (body.startsWith("if", index) &&
            !body.getOrNull(index + 2).let { it != null && (it.isLetterOrDigit() || it == '_') }
        ) {
            return true
        }
        return body.startsWith("->", index)
    }

    /**
     * [body]'s count: each control structure one plus one per enclosing brace block, each `when` entry and each
     * bare `else` one, each `&&` and each `||` one.
     */
    fun score(body: String): Int {
        var total = 0
        var depth = 0
        val whenBodies = mutableListOf<Int>()
        var pendingWhen = false
        var previousWord = ""
        var index = 0
        while (index < body.length) {
            when (val c = body[index]) {
                '"' -> index = skipQuoted(body, index)
                '\'' -> index = skipChar(body, index)
                '/' -> if (body.getOrNull(index + 1) == '/') {
                    index = body.indexOf('\n', index).let { if (it < 0) body.length else it }
                } else if (body.getOrNull(index + 1) == '*') {
                    index = body.indexOf("*/", index + 2).let { if (it < 0) body.length else it + 1 }
                }
                '{' -> {
                    depth += 1
                    if (pendingWhen) {
                        whenBodies.add(depth)
                        pendingWhen = false
                    }
                }
                '}' -> {
                    if (whenBodies.isNotEmpty() && whenBodies.last() == depth) whenBodies.removeAt(whenBodies.lastIndex)
                    depth -= 1
                }
                '&' -> if (body.getOrNull(index + 1) == '&') {
                    total += 1
                    index += 1
                }
                '|' -> if (body.getOrNull(index + 1) == '|') {
                    total += 1
                    index += 1
                }
                '-' -> if (body.getOrNull(index + 1) == '>') {
                    if (whenBodies.isNotEmpty() && whenBodies.last() == depth) total += 1
                    previousWord = ""
                    index += 1
                }
                else -> if (c.isLetter() || c == '_' || c.isDigit()) {
                    val start = index
                    while (index + 1 < body.length &&
                        (body[index + 1].isLetterOrDigit() || body[index + 1] == '_')
                    ) {
                        index += 1
                    }
                    val word = body.substring(start, index + 1)
                    when {
                        word == "when" -> {
                            total += 1 + depth
                            pendingWhen = true
                        }
                        word in controlWords ->
                            total += if (word == "if" && previousWord == "else") 1 else 1 + depth
                        word == "else" && !elseOpensALeadingWord(body, index) -> total += 1
                    }
                    previousWord = word
                }
            }
            index += 1
        }
        return total
    }
}
