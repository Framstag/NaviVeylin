## ADDED Requirements

### Requirement: A database download keeps several file transfers open

The downloader SHALL keep more than one data-file transfer open at a time, up to a bounded number of concurrent
streams, and SHALL NOT exceed that bound. The bound SHALL be four streams, because the repository's aggregate
throughput plateaus at ~1.5-1.7 MB/s at four and does not grow above it.

The download SHALL still install the database's type configuration last, request every file the metadata names
exactly once, and remove the target directory when any file fails or the download is cancelled.

#### Scenario: Several data files are fetched at the same time

- **WHEN** a download's plan names at least two data files
- **THEN** more than one of those files' requests is open at the same moment

#### Scenario: The bound caps the open transfers

- **WHEN** a download's plan names more data files than the bound
- **THEN** no more than four transfers are open at the same moment
- **AND** every planned file is still requested and installed

#### Scenario: The type configuration is still installed last

- **WHEN** a download's plan names a type configuration
- **THEN** its request starts only after every data file has been installed
- **AND** the type configuration is written last
