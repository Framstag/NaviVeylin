package com.framstag.libosmscout.client;

import com.framstag.libosmscout.client.BasemapManager.BasemapArchive;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Parses a basemap provider's directory listing into {@link BasemapManager.BasemapArchive} entries.
 * <p>
 * The listing grammar the manager carried inline has one owner here: the Apache 2.x table form, the
 * pre-formatted (FancyIndex) form, and the size column both carry. The parse is static and holds no state,
 * so the manager keeps only the network fetch and the archives it produced (issue #1304).
 */
final class BasemapListingParser {

    private BasemapListingParser() {
    }

    /** Pattern to extract date from Apache-style listing (e.g., "2026-02-23 00:15"). */
    private static final DateTimeFormatter APACHE_DATE_FORMAT =
        DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm", Locale.US);
    /**
     * Parse an Apache-style HTML directory listing for tar.gz entries.
     * <p>
     * Supports both table-based format (Apache 2.x) and pre-formatted format.
     * <p>
     * Table row example:
     * {@code <tr><td>...<a href="BaseMap-2026-02-23.tar.gz">name</a></td><td align="right">2026-02-24 00:16</td><td align="right">39M</td></tr>}
     *
     * @param html the HTML directory listing
     * @return parsed archive entries
     */
    static List<BasemapArchive> parseDirectoryListing(String html) {
        // Try table-based format first (Apache 2.x); the pre-formatted listing only when the table names nothing
        List<BasemapArchive> archives = parseTableListing(html);
        if (archives.isEmpty()) {
            archives.addAll(parsePreformattedListing(html));
        }

        // Sort by date descending (newest first)
        archives.sort((a, b) -> {
            if (a.getLastModified() != null && b.getLastModified() != null) {
                return b.getLastModified().compareTo(a.getLastModified());
            }
            return a.getFileName().compareTo(b.getFileName());
        });

        return archives;
    }

    /**
     * Read the table-based listing: one {@code <tr>} per entry, its name in an {@code href} and its date and size
     * in the third and fourth {@code <td>}.
     *
     * @param html the HTML directory listing
     * @return the entries the table rows name, in the order the listing states them
     */
    private static List<BasemapArchive> parseTableListing(String html) {
        List<BasemapArchive> archives = new ArrayList<>();
        // Find all <tr> elements and extract href, date, size from <td> children
        Matcher rowMatcher = Pattern.compile(
            "<tr[^>]*>(.*?)</tr>",
            Pattern.DOTALL | Pattern.CASE_INSENSITIVE
        ).matcher(html);

        while (rowMatcher.find()) {
            BasemapArchive archive = parseTableRow(rowMatcher.group(1));
            if (archive != null) {
                archives.add(archive);
            }
        }
        return archives;
    }

    /**
     * Read one table row into an archive entry.
     * <p>
     * Table row example:
     * {@code <tr><td>...<a href="BaseMap-2026-02-23.tar.gz">name</a></td><td align="right">2026-02-24 00:16</td><td align="right">39M</td></tr>}
     *
     * @param row the HTML of one row
     * @return the entry the row names, or {@code null} when the row links to no tar.gz archive
     */
    private static BasemapArchive parseTableRow(String row) {
        Matcher hrefMatcher = Pattern.compile(
            "<a\\s+href=\"([^\"]+\\.tar\\.gz)\"",
            Pattern.CASE_INSENSITIVE
        ).matcher(row);
        if (!hrefMatcher.find()) {
            return null;
        }

        // cells: [0]=icon, [1]=name+link, [2]=date, [3]=size, [4]=description
        List<String> cells = tableCells(row);
        LocalDateTime lastModified = cells.size() >= 3 ? parseTableDate(cells.get(2)) : null;
        long sizeBytes = cells.size() >= 4 ? parseSizeBytes(cells.get(3).trim()) : 0;
        return new BasemapArchive(hrefMatcher.group(1), sizeBytes, lastModified);
    }

    /**
     * Read a row's {@code <td>} children, each trimmed.
     *
     * @param row the HTML of one row
     * @return the cells' text, in document order
     */
    private static List<String> tableCells(String row) {
        List<String> cells = new ArrayList<>();
        Matcher tdMatcher = Pattern.compile(
            "<td[^>]*>(.*?)</td>",
            Pattern.DOTALL | Pattern.CASE_INSENSITIVE
        ).matcher(row);
        while (tdMatcher.find()) {
            cells.add(tdMatcher.group(1).trim());
        }
        return cells;
    }

    /**
     * Read a table's date cell — the one cell whose date and time the listing states.
     *
     * @param cell the date cell's text
     * @return the parsed date and time, or {@code null} when the cell states none the format reads
     */
    private static LocalDateTime parseTableDate(String cell) {
        String dateStr = cell.replaceAll("\\s+", " ").trim();
        Matcher dateMatcher = Pattern.compile(
            "(\\d{4}-\\d{2}-\\d{2})\\s+(\\d{2}:\\d{2})"
        ).matcher(dateStr);
        if (!dateMatcher.find()) {
            return null;
        }
        return parseApacheDate(dateMatcher.group(1) + " " + dateMatcher.group(2));
    }

    /**
     * Parse a listing's date and time in the Apache form.
     *
     * @param dateText the date and time as the listing states them
     * @return the parsed value, or {@code null} when the text is not that form
     */
    private static LocalDateTime parseApacheDate(String dateText) {
        try {
            return LocalDateTime.parse(dateText, APACHE_DATE_FORMAT);
        } catch (DateTimeParseException e) {
            // A cell that states no readable date is an entry without one, not a failed listing
            return null;
        }
    }

    /**
     * Parse pre-formatted Apache directory listing (older format).
     *
     * @param html the HTML directory listing
     * @return parsed archive entries
     */
    private static List<BasemapArchive> parsePreformattedListing(String html) {
        List<BasemapArchive> archives = new ArrayList<>();
        String[] lines = html.split("\n");
        for (String line : lines) {
            BasemapArchive archive = parsePreformattedLine(line.trim());
            if (archive != null) {
                archives.add(archive);
            }
        }
        return archives;
    }

    /**
     * Read one line of the pre-formatted listing: an {@code <a href>} for the archive, and the date and size that
     * follow it.
     *
     * @param line one trimmed line of the listing
     * @return the entry the line names, or {@code null} when the line links to no tar.gz archive
     */
    private static BasemapArchive parsePreformattedLine(String line) {
        if (line.isEmpty()) {
            return null;
        }

        int hrefStart = line.toLowerCase().indexOf("<a href=\"");
        if (hrefStart < 0) {
            return null;
        }

        int quoteStart = line.indexOf('"', hrefStart + 9);
        if (quoteStart < 0) {
            return null;
        }
        int quoteEnd = line.indexOf('"', quoteStart + 1);
        if (quoteEnd < 0) {
            return null;
        }

        String href = line.substring(quoteStart + 1, quoteEnd);
        if (!href.endsWith(".tar.gz")) {
            return null;
        }

        String rest = line.substring(quoteEnd + 1);
        return new BasemapArchive(href, parseSizeBytes(rest), parsePreformattedDate(rest));
    }

    /**
     * Read the date and time a pre-formatted line states after its link.
     *
     * @param rest the line's text after the closing quote of the link
     * @return the parsed date and time, or {@code null} when the text states none the format reads
     */
    private static LocalDateTime parsePreformattedDate(String rest) {
        Matcher dateMatcher = Pattern.compile(
            "(\\d{4}-\\d{2}-\\d{2}\\s+\\d{2}:\\d{2})"
        ).matcher(rest);
        if (!dateMatcher.find()) {
            return null;
        }
        return parseApacheDate(dateMatcher.group(1));
    }

    /**
     * Read a listing's size column — a number with an optional {@code K}, {@code M} or {@code G} unit — in one
     * forward pass over the text.
     * <p>
     * The scan never restarts inside a run of digits and dots: every start position inside such a run answers what
     * its first character answers, so the work is bounded by the text's length. That is the whole of the difference
     * from the expression this replaced, whose {@code find()} paid one backtracking step per digit at every start
     * position in a column that named no unit (java:S8786, issue #1196). Both listing formats read their size here.
     *
     * @param text the size cell, or the line remainder that holds it
     * @return the size in bytes, or {@code 0} when the text names no unit or the number does not parse
     */
    private static long parseSizeBytes(String text) {
        int index = 0;
        int length = text.length();

        while (index < length) {
            char c = text.charAt(index);
            if (!isAsciiDigit(c) && c != '.') {
                index++;
                continue;
            }

            int runStart = index;
            while (index < length && (isAsciiDigit(text.charAt(index)) || text.charAt(index) == '.')) {
                index++;
            }

            int unitAt = skipAsciiWhitespace(text, index);
            if (unitAt >= length) {
                return 0;
            }
            long scale = sizeUnitScale(text.charAt(unitAt));
            if (scale == 0) {
                continue;
            }
            return scaledSize(text.substring(runStart, index), scale);
        }
        return 0;
    }

    /** @param text the text being read; @param from the index the whitespace run starts at; @return the first index that is not whitespace */
    private static int skipAsciiWhitespace(String text, int from) {
        int at = from;
        while (at < text.length() && isAsciiWhitespace(text.charAt(at))) {
            at++;
        }
        return at;
    }

    /** @param unit the character naming a size unit; @return the scale it names in bytes, or {@code 0} for none */
    private static long sizeUnitScale(char unit) {
        switch (unit) {
            case 'K': return 1024L;
            case 'M': return 1024L * 1024;
            case 'G': return 1024L * 1024 * 1024;
            default: return 0;
        }
    }

    /** @param number the digits and dots a listing states; @param scale the unit's scale in bytes; @return the size in bytes, or {@code 0} when the number does not parse */
    private static long scaledSize(String number, long scale) {
        try {
            return (long) (Double.parseDouble(number) * scale);
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    /** @param c one character of the text being read; @return whether {@code \d} reads it as a digit */
    private static boolean isAsciiDigit(char c) {
        return c >= '0' && c <= '9';
    }

    /** @param c one character of the text being read; @return whether {@code \s} reads it as whitespace */
    private static boolean isAsciiWhitespace(char c) {
        return c == ' ' || c == '\t' || c == '\n' || c == '\u000B' || c == '\f' || c == '\r';
    }
}
