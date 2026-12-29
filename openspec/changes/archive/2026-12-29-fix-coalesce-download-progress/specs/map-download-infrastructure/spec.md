# Spec Delta — map-download-infrastructure

## ADDED Requirements

### Requirement: Download progress is coalesced

A download's progress reporting SHALL coalesce UI-state updates to a percent change or one elapsed
second and SHALL forward at most one foreground-service update per second on every download path
(provider basemap, repository basemap, repository map and repository update transfers).

#### Scenario: Repository update transfer progress is coalesced

- **WHEN** 50 progress chunks arrive within one second for a repository update transfer whose
  percent has not changed, and a later chunk arrives after the injected clock advances one second
- **THEN** the foreground service is updated once during that second
- **AND** the chunk after the second elapses updates it again
- **Case**: `DownloadProgressCoalescingTest#aRepositoryUpdateThrottlesTheServiceNotificationToOnePerSecond`

#### Scenario: Provider basemap download progress is coalesced

- **WHEN** the provider basemap listener receives 50 progress chunks within one second whose percent
  has not changed, and a later chunk arrives after the injected clock advances one second
- **THEN** the foreground service is updated once during that second
- **AND** the chunk after the second elapses updates it again
- **Case**: `DownloadProgressCoalescingTest#aProviderDownloadThrottlesTheServiceNotificationToOnePerSecond`

#### Scenario: Repository basemap download progress is coalesced

- **WHEN** a repository basemap download delivers its data file in 8 KB chunks within one second
- **THEN** the foreground service is updated once, not once per chunk
- **Case**: `DownloadProgressCoalescingTest#aRepositoryBasemapDownloadThrottlesTheServiceNotificationToOnePerSecond`
