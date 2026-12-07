package com.naviveylin.core.platform

import com.naviveylin.core.port.NavigationViewModel

import com.naviveylin.core.runtime.FreeDrivingStatusProvider

import com.naviveylin.core.port.DrivingModeProvider

import com.naviveylin.core.port.CarSessionPresence

import com.naviveylin.core.runtime.CarMapViewportProvider

import com.naviveylin.core.runtime.BasemapReloadNotifier

import com.naviveylin.core.port.AutoSettingsProvider

import com.naviveylin.core.port.AutoSearchHistoryProvider

import com.naviveylin.core.port.AutoLocationProvider

import com.naviveylin.core.port.AutoFavoritesProvider

import com.naviveylin.core.port.AutoClientProvider

import com.naviveylin.core.addressbook.AddressBookContactsProvider
import com.naviveylin.core.addressbook.AddressBookSearchProvider
import dagger.hilt.EntryPoint
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent

/**
 * Hilt entry point for Android Auto's [Session] to access shared dependencies.
 * Used via [EntryPointAccessors.fromApplication] with the application context.
 */
@EntryPoint
@InstallIn(SingletonComponent::class)
interface AutoEntryPoint {
    fun navigationViewModel(): NavigationViewModel

    /** Search locations via [OSMScoutClient.searchLocations]. */
    fun autoSearchProvider(): AutoSearchProvider

    /** Reactive snapshot of all favorite locations, grouped by group name. */
    fun autoFavoritesProvider(): AutoFavoritesProvider

    /** Search history shared with the phone app (pull-based). */
    fun autoSearchHistoryProvider(): AutoSearchHistoryProvider

    /** Contacts with postal addresses (address-book person search). */
    fun addressBookContactsProvider(): AddressBookContactsProvider

    /** Address resolution for the address-book person search. */
    fun addressBookSearchProvider(): AddressBookSearchProvider

    /** GPS position source for the car map (AA-only process has no phone UI). */
    fun autoLocationProvider(): AutoLocationProvider

    /**
     * Shared OSMScoutClient instance for map rendering.
     */
    fun autoClientProvider(): AutoClientProvider

    /** Signal for map data changes (basemap download/update/delete while running). */
    fun basemapReloadNotifier(): BasemapReloadNotifier

    /** Shared navigation settings (view + edit) for the preferences screen. */
    fun autoSettingsProvider(): AutoSettingsProvider

    /** Shared free-driving indicator (phone + car), surface-independent. */
    fun autoDrivingModeProvider(): DrivingModeProvider

    /**
     * Shared free-driving road/speed status (spec: `current-road-info` — One
     * free-driving road/speed status feeds every surface and the notification):
     * the car's free-driving screen publishes its own resolution into it.
     */
    fun autoFreeDrivingStatusProvider(): FreeDrivingStatusProvider

    /**
     * Center of the car map's last drawn frame (spec: `search-result-ranking` —
     * distance reference): published by the car map screen that drew it, read by
     * every car search screen, including the ones opened from a surface that
     * shows no map.
     */
    fun carMapViewportProvider(): CarMapViewportProvider

    /**
     * Session-scoped car surface owner (spec: car-host-fault-isolation — Single-owner
     * car surface): the car-app host registers exactly one surface callback per session.
     */
    fun autoSurfaceHost(): CarSurfaceHost

    /**
     * Publisher of the car-session-presence signal (spec: `car-session-presence`):
     * the session marks itself live on start and ended on destroy. The phone app
     * resolves the same singleton for its advisory indication.
     */
    fun carSessionPresence(): CarSessionPresence
}
