# Tasks — the shipped build permits no cleartext transport

LOOP-ROUTE: guidelines/Regulatory.md §6

## 1. The config and the source

- [x] 1.1 The shipped network security config permits no cleartext traffic; the development exception is the debug
      source set's overlay of the same resource (`app/src/debug/res/xml/network_security_config.xml`), so no release
      build carries it.
- [x] 1.2 A repository source validates `https` and refuses anything else — `RepositoryUrlPlanner.sourceRefusal`
      reports `CleartextBlocked` for `http`, `MalformedUrl` for any other scheme, and `RepositorySource` asks it before
      every request it makes.
- [x] 1.3 The download's size and CRC-32 travel the same transport as the data, unchanged in code.

## 2. Cases

- [x] 2.1 `RepositoryUrlPlannerTest#aCleartextSourceIsRefused`.
- [x] 2.2 `CleartextTransportPolicyScannerTest#theShippedConfigDeniesCleartext`.
- [x] 2.3 Revert-check: restoring `cleartextTrafficPermitted="true"` fails 2.2.

## 3. Documents and evidence

- [x] 3.1 `guidelines/Regulatory.md` §6 (platform contracts) and its companion `Regulatory.why.md` / `Regulatory.recipes.md`
      entries for the transport rule.
- [x] 3.2 `openspec validate the-repository-transport-is-https-only --strict` passes.
- [x] 3.3 S.1 Both manifests' configs, in the archive's `evidence/`.

## 4. The gate's own red steps, repaired in this change

- [x] 4.1 The two repository host fixtures serve their loopback server over TLS (`LoopbackTlsServer`,
      `app/src/test/resources/test-tls.p12`), so `MapManagerRepositoryTreeTest` and
      `MapDownloadServiceRepositoryLifecycleTest` no longer assert a plain-HTTP source the delta refuses — 14 of the
      gate's 15 JVM failures. Verify: `:app:testAutomotiveDebugUnitTest --tests` for both classes is green.
- [x] 4.2 `MapManagerSourceSelectorComposeTest#anUnusableUrlIsExplainedAsAUrlProblem` expects the sentence the source now
      produces (`https://host or https://host:port`), not the one that still invited `http://host`.
- [x] 4.3 `tools/doc-routes.json` reaches the reworded rule in `Regulatory.md` §6 — its entry still quoted the withdrawn
      rule text, so `tools/check-rule-routes.sh` and `routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState`
      reported one rule reached by no glob. Verify: the check prints "all 691 named rule(s) are reached".
