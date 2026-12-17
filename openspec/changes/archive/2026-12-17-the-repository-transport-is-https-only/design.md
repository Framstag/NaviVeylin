# Design — the shipped build permits no cleartext transport

## The shape, in one paragraph

The release build refuses cleartext everywhere, the debug build keeps one named exception for a local mirror, and the
repository source refuses a non-`https` URL before any download starts.

## Decisions

### D1 — the permission is removed, not narrowed

A host list is a list that drifts; the shipped build permits none, and the debug manifest is where a development host
lives.

### D2 — the source validation is the second gate

A URL that reaches the downloader without a scheme check is one config change away from cleartext; the source refuses it
where a person can read why. The refusal is also felt by the host fixtures: a repository test that served its own
loopback server over plain HTTP would now be asserting the behaviour this change removes, so
`MapManagerRepositoryTreeTest` and `MapDownloadServiceRepositoryLifecycleTest` serve theirs over TLS
(`LoopbackTlsServer`, `src/test/resources/test-tls.p12`).

### D3 — the size and CRC-32 stay where they are

They are the download's own verification; over `https` they are as authenticated as the data, which is the whole change.

## Alternatives eliminated

- **A host allowlist in the shipped config.** It is a second declaration of what the source validates.
- **Pin the certificate.** It belongs to the mirror's operator, not to this app.

## Risks and their bounds

- **A user's own `http` repository** is refused with the message naming `https`; that is the item's subject.
- **A debug build that talks to a local mirror** keeps working through the debug manifest alone.

## Open decisions

none
