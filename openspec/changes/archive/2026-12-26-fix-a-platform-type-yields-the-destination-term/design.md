# Design — the platform parse result yields the domain term

## The root cause

`tools/glossary/navigation.json:45` declares the row `destination#entity` with `"surfaces": { "type": "Destination" }`.
`tools/check-glossary.sh:476` walks the census of whole type declarations; for each declaration whose spelling equals
the row's surface name (`tools/check-glossary.sh:479`) it computes the declaring package's kind from
`architecture/structure.tsv` and, where that kind cannot coin a term, emits `misplaced-term`
(`tools/check-glossary.sh:487`). The only whole declaration of `Destination` is the nested variant at
`core/src/main/java/com/naviveylin/core/platform/DeepLinkParser.kt:40`, whose package `com.naviveylin.core.platform`
is kind `platform` (`architecture/structure.tsv:160`). `platform` does not coin a term
(`guidelines/Glossary.md:62`, `guidelines/Glossary.md` §4), so the row cannot stand.

## The single fix

Rename `DeepLinkResult.Destination` to `DeepLinkResult.Place`. The variant is a parse result — its own KDoc says "the
payload names exactly one place: coordinates, a free-text query, or both" (`DeepLinkParser.kt:25`) — so `Place` names
what it is without carrying the declared term. The term `destination` stays owned by `feature/navigation`
(`tools/glossary/navigation.json:42`), and the word remains a use of the term in the platform code: the property
`DeepLinkResult.destination` (`DeepLinkParser.kt:46`) and the payload type `DeepLinkDestination`
(`DeepLinkParser.kt:13`) are untouched. The rule restricts the *declaration* of a term, not its use, and the census
records `Destination` as a `component`/`use` spelling, which `tools/check-glossary.sh` does not refuse.

The rename is source-internal: the variant carries one constructor parameter (`DeepLinkParser.kt:40`), every reference
is a qualified `DeepLinkResult.Destination`, and no import of the nested name exists. No behaviour, no threading model
and no lifecycle changes.

## Alternatives the evidence eliminated

- **Re-point the row's `type` surface at another declared type.** Eliminated: an entity row must declare a `type`
  surface (`tools/glossary/index.json:6`), and every whole type in a non-coining package fires the same refusal, so no
  other surface escapes `misplaced-term`.
- **Move the type into `com.naviveylin.feature.navigation`.** Eliminated: `feature.navigation` lives in the `:app`
  module (`architecture/structure.tsv:91`) and `:core` cannot depend on `:app`, so the parse result cannot move out of
  `core.platform`; the rename is the yielding the rule asks for, in place.
- **Re-home the row to `platform/share`.** Eliminated: `platform` is not a coining kind (`guidelines/Glossary.md` §4),
  so the refusal would follow the row wherever its home sat.

## Blast radius and rollback

Seven files: one `:core` source, three `:app`/`:auto` sources and three `:auto` test classes. The gate's own plan asks
`./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache` and `./gradlew :app:assembleMobileDebug --no-build-cache`
for the delta. Rollback is the inverse rename at the same eight sites.
