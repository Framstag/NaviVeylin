package com.framstag.libosmscout.client;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

/**
 * The conveniences {@link OSMScoutClient} exposes beside its native surface: the standalone search entry points
 * that open a search slot and close it in a {@code finally}, the style-sheet listing and the default-vehicle
 * navigation start. They are plain Java over the binding's own calls, and they live here so the binding class
 * stays what the submodule mirrors — every {@code native} declaration stays in {@code OSMScoutClient}, and this
 * half is a move: the public methods keep their names, signatures and callers.
 */
final class OSMScoutClientConveniences {

    private OSMScoutClientConveniences() {
    }

    /**
     * List the style sheets the open database directory carries. The names are the files' base names, so a
     * caller can pass one straight to {@link OSMScoutClient#loadStyleSheet(String)}.
     *
     * @param client the binding whose native directory this reads
     * @return sorted style names, or an empty list when no stylesheet files exist or the directory cannot be read
     */
    static List<String> getAvailableStyleSheets(OSMScoutClient client) {
        String directory = client.getStyleSheetDirectory();
        if (directory == null || directory.isEmpty()) {
            return List.of();
        }
        Path dir = Path.of(directory);
        if (!Files.isDirectory(dir)) {
            return List.of();
        }
        List<String> styles = new ArrayList<>();
        try (var stream = Files.list(dir)) {
            stream
                .filter(Files::isRegularFile)
                .map(p -> p.getFileName().toString())
                .filter(name -> name.endsWith(".oss"))
                .map(name -> name.substring(0, name.length() - 4))
                .sorted()
                .forEach(styles::add);
        } catch (IOException e) {
            return List.of();
        }
        return styles;
    }

    /**
     * A standalone location search, for a caller that owns no request of its own: it begins and ends a request
     * for the place slot, so it supersedes nothing a search gate is running and leaves no request behind.
     * <p>
     * The address book's contact fallback uses this form. A surface whose search is superseded by typing passes
     * a generation to the overload instead (spec: {@code search-request-lifecycle}).
     */
    static LocationEntry[] searchLocations(OSMScoutClient client, String query, int limit,
                                           long adminRegionHandle) {
        final long generation = client.beginSearch(OSMScoutClient.SEARCH_SLOT_PLACES);

        try {
            return client.searchLocations(query, limit, adminRegionHandle, generation);
        } finally {
            client.cancelSearch(generation);
        }
    }

    /**
     * A standalone structured address search, for a caller that owns no request of its own: it begins and ends a
     * request for the place slot. The string search of the same query has ended its own request by then, so
     * beginning this one supersedes nothing that is still running.
     */
    static LocationEntry[] searchLocationByForm(OSMScoutClient client, String adminRegion,
                                                String postalArea, String location, String address,
                                                int limit) {
        final long generation = client.beginSearch(OSMScoutClient.SEARCH_SLOT_PLACES);

        try {
            return client.searchLocationByForm(adminRegion, postalArea, location, address, limit,
                                               generation);
        } finally {
            client.cancelSearch(generation);
        }
    }

    /**
     * Search for POIs of the given category within a radius around a coordinate: resolves the category to its
     * hardcoded OSM type names via {@link PoiCategories} and begins and ends the POI slot's request itself, for
     * a caller that owns no request of its own.
     */
    static PoiEntry[] searchPOIs(OSMScoutClient client, String category, double lat, double lon,
                                 double radiusMeters, int limit) {
        String[] typeNames = PoiCategories.getTypeNames(category);
        if (typeNames == null || typeNames.length == 0 || radiusMeters <= 0) {
            return new PoiEntry[0];
        }

        final long generation = client.beginSearch(OSMScoutClient.SEARCH_SLOT_POI);

        try {
            return client.searchPOIsByTypes(typeNames, lat, lon, radiusMeters, limit, generation);
        } finally {
            client.cancelSearch(generation);
        }
    }

    /** Start navigation with the default vehicle (car). */
    static NavigationController startNavigation(OSMScoutClient client, long routeHandle,
                                                NavigationListener listener) {
        return client.startNavigationWithVehicle(routeHandle, Vehicle.CAR, listener);
    }

    /** Render with a route overlay and no POI markers: the parameter form most callers use. */
    static int[] renderWithRoute(OSMScoutClient client, int width, int height,
                                 double lat, double lon,
                                 double angle,
                                 double magnification,
                                 double dpi,
                                 double[] routeLats,
                                 double[] routeLons) {
        return client.renderWithRouteAndPois(width, height, lat, lon, angle, magnification, dpi,
                                             routeLats, routeLons,
                                             null, null,
                                             Double.NaN, Double.NaN,
                                             null, null, 0);
    }
}
