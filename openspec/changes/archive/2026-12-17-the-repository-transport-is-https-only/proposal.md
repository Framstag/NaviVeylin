# The shipped build permits cleartext repository transport

Re-authored 2026-12-16 from the item: the first version of this change was lost with the untracked
`openspec/changes/` directory it lived in.

## Why

The app-wide network security config permits cleartext traffic, so a repository download's declared size and CRC-32
travel unauthenticated beside the data they describe. A mirror on the network can rewrite both, and the verification the
download performs then verifies the attacker's file.

## What changes

1. **Cleartext is refused app-wide** in the shipped build, and the one host a development build needs is a debug-only
   exception rather than a shipped permission.
2. **The download's verification travels over the same transport as the data**, so its answer is authenticated by the
   same channel.
3. **A repository whose URL is not `https`** is refused at the source's own validation, named in the message.

## Impact

- The network security config, the release and debug manifests, and `core`'s repository source validation.
- Cases: a cleartext source is refused; an `https` one is accepted; the debug exception stays debug-only.

## surface

surface: 2 cases added (`RepositoryUrlPlannerTest#aCleartextSourceIsRefused`,
`CleartextTransportPolicyScannerTest#theShippedConfigDeniesCleartext`), 2 host fixtures rewritten onto a TLS loopback
server with a new `LoopbackTlsServer` helper, 1 Compose expectation reworded, 1 route-map rule reworded — counted with
`tools/look.sh 'leartext' --files`, which names the shipped config, both manifests, `app/lint.xml`, the `buildSrc`
scanner and its nine cases, `RepositoryUrlPlanner` and its nine, and the two app fixtures.

LOOP-ROUTE: guidelines/Regulatory.md §6
