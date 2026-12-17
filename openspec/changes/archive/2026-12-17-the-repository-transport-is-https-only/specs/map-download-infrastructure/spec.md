## REMOVED Requirements

### Requirement: Shipped builds permit cleartext repository transport

**Reason**: it is contradicted as written. The permission is app-wide because Android's transport policy is fixed at
build time and a `<domain-config>` can only name hosts known then, so it admits cleartext to every host the app can
reach — and it defeats the download's own integrity check: `RepositoryFailure.VerificationFailed` compares a file
against the size and CRC-32 its metadata declares, and on a cleartext transport that declaration travels inside the
same unauthenticated stream as the data, so a rewrite of both is invisible (issue #1330, `TODO.md` §163). The successor
requirement is "A repository is fetched over an authenticated transport" in `basemap-download`.

### Requirement: A denied cleartext request reports the denial itself

**Reason**: its subject no longer exists. A shipped build declares no cleartext permission at all and the source
refuses a non-`https` URL before any request is made, so no repository request ever reaches the platform's cleartext
policy to be denied by it. The failure a person reads for such a source is
`RepositoryFailure.CleartextBlocked`, raised by the source itself rather than by the platform, and it is reported by
the same surface mapping that requirement governed.
