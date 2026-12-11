package com.framstag.libosmscout.client;

import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * The basemap manager's file is the unit the `source-size` row of `tools/sensors/sensors.json` measures, one item
 * per path past its bound (issue #1304). The bound is the row's and this case does not restate it: it reads the
 * row's `threshold` from the registry, so retuning the row retunes the case.
 * <p>
 * The paths are relative to this module's directory, which is the test task's working directory.
 */
class BasemapManagerSourceSizeTest {

    private static final Path MANAGER = Path.of(
        "src/main/java/com/framstag/libosmscout/client/BasemapManager.java");

    private static final Path REGISTRY = Path.of("../tools/sensors/sensors.json");

    @Test
    void basemapManagerFileIsWithinTheSourceSizeRowsBound() throws IOException {
        assertTrue(Files.exists(MANAGER), "the manager's source is where the row measures it: " + MANAGER.toAbsolutePath());
        assertTrue(Files.exists(REGISTRY), "the sensor registry is at " + REGISTRY.toAbsolutePath());

        long lines = Files.readAllLines(MANAGER, StandardCharsets.UTF_8).size();
        long bound = sourceSizeBound(Files.readString(REGISTRY, StandardCharsets.UTF_8));

        assertTrue(lines <= bound,
            "BasemapManager.java has " + lines + " lines, over the source-size row's bound of " + bound);
    }

    /** The `source-size` row's `threshold`, read as the number that follows the row's id in the registry. */
    private static long sourceSizeBound(String registry) {
        Matcher row = Pattern.compile(
            "\"id\"\\s*:\\s*\"source-size\"[\\s\\S]*?\"threshold\"\\s*:\\s*(\\d+)").matcher(registry);
        assertTrue(row.find(), "the registry carries a source-size row with a threshold");
        return Long.parseLong(row.group(1));
    }
}
