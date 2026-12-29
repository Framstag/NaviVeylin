## MODIFIED Requirements

### Requirement: A database download keeps several file transfers open

The downloader SHALL keep more than one data-file transfer open at a time, up to a bound of four streams, and SHALL
NOT exceed it. When a data-file transfer finishes while another data file is still pending, the downloader SHALL
start the next pending data file as soon as a slot frees, without waiting for the other transfers of a batch to
finish. It SHALL install the database's type configuration last, request every file the metadata names exactly once,
and remove the target directory when any file fails or the download is cancelled.

#### Scenario: Several data files are fetched at the same time

- **WHEN** a download's plan names at least two data files
- **THEN** more than one of those files' requests is open at the same moment
- **Case**: `RepositoryDownloadTest#filesAreFetchedConcurrently`

#### Scenario: The bound caps the open transfers

- **WHEN** a download's plan names more data files than the bound
- **THEN** no more than four transfers are open at the same moment
- **AND** every planned file is still requested and installed
- **Case**: `RepositoryDownloadTest#theConcurrencyBoundCapsOpenTransfers`

#### Scenario: The type configuration is still installed last

- **WHEN** a download's plan names a type configuration
- **THEN** its request starts only after every data file has been installed
- **AND** the type configuration is written last
- **Case**: `RepositoryDownloadTest#theTypeConfigurationIsWrittenLast`

#### Scenario: A freed slot starts the next data file

- **WHEN** a download's plan holds one data file open while the other three streams finish and another data file is
  still pending
- **THEN** the pending data file's request starts before the held file finishes
- **Case**: `RepositoryDownloadTest#aFreedSlotStartsTheNextFile`
