# Design — fix-the-finished-cases-viewmodel-is-joined-before-main

## Root cause

`app/src/test/java/com/naviveylin/test/MainDispatcherRule.kt:39` (`finished`) restores `Dispatchers.Main`
(`:46`) and stops only the engines a case built, not the `MapCanvasViewModel` it built. A ViewModel's
`viewModelScope` dispatches on `Dispatchers.Main`, and `cancel()` marks the job inactive immediately while a
coroutine suspended on `Dispatchers.Main` completes only when its own resumption runs. `wireFixQuality`
(`MapCanvasViewModelFollowWiring.kt:88`) runs a `viewModelScope.launch(Dispatchers.Default)` loop on the real thread
pool, so after `cancelScopeForTest()` returns a real thread can still dispatch onto `Dispatchers.Main` while the next
case installs its dispatcher: `Dispatchers.Main is used concurrently with setting it`.

## The single fix

The rule that installs Main is the rule that must join:

1. `MapCanvasViewModel.onCreatedForTest` (`MapCanvasViewModel.kt:647`) is a test-only construction seam invoked
   from `init` (`:552`). Null in production, so no instance is retained there.
2. `MainDispatcherRule.starting` points it at `ViewModelUnderTestRegistry::track`
   (`ViewModelUnderTest.kt:20`, `:33`) and `finished` clears it; `ViewModelUnderTestRegistry.shutdownAll` cancels each
   tracked ViewModel, re-runs the rule's scheduler drain until every scope is complete within
   `shutdownForTest`'s bound, and records how many did not stop (`viewModelsThatOutlivedTheirTeardownForTest()`).
3. `MapCanvasViewModel.shutdownForTest` (`MapCanvasViewModelCamera.kt:386`) cancels `viewModelScope` and its
   renderer scope, then re-runs the caller's drain and waits up to the bound for the job to complete.
4. `MainDispatcherRule.finished` calls `ViewModelUnderTestRegistry.shutdownAll` **before** `resetMain()`.

Registering in the constructor rather than at each of the 61 test construction sites keeps the fix one seam: every
existing case that builds a `MapCanvasViewModel` is covered without editing a call site.

## Alternatives the evidence eliminated

- **Joining in `cancelScopeForTest()` only.** Tests that never call the hook, and the `@After` order relative to the
  rule, would leave the join dependent on the test body; the rule that restores Main is the one that owns the join.
- **A constructor parameter or a `viewModelUnderTest()` helper call at every construction site.** The census counts
  69 construction sites over 61 files; a helper would touch every one of them for a fix that has one shared owner.
- **A registry in main source.** Production would retain every ViewModel process-wide; the null-by-default hook
  retains nothing outside a rule-bearing test.

## Risks and their bounds

- **A test that constructs a ViewModel without a `MainDispatcherRule`** is not tracked; that is the pre-existing
  behaviour, unchanged, and the guard cases install the rule.
- **The join bound** is 1 000 ms, the same as `NavigationEngine.shutdownForTest`; the test's uninterruptible tail is
  150 ms, well inside it, and the loop re-runs the scheduler drain rather than blocking the thread that owns it.
- **Production overhead** is one null-checked virtual call per ViewModel construction and no retained reference.

## Open decisions

none
