# Tasks

- [x] 1.1 Split `tools/loop/state.sh` by line into the five family files, with the reassembly asserted against the
      original before anything was written (`.pi/tmp/split-state.sh`, 1 821 lines in, six files out)
- [x] 1.2 Keep the entry: the docstring, the profile's settings, the `--slot` parse and the verb table — 177 lines
- [x] 1.3 Source the families in the order their calls need (`common`, `readers`, `queue`, `run`, `item`), so
      `state-item.sh` reads `child_usage_json` from a file it has sourced
- [x] 2.1 Row each new file in `layout.tsv`: bound, order 11–15, and the functions it owns
- [x] 2.2 Restate `state.sh`'s row: bound 1 821 → 177, owners moved to the file each function lives in
- [x] 3.1 Regenerate `shared.tsv` from the suite's own derivation (`layout_shared_awk … rows`), because ~50 reader sets
      changed and five assigners are new
- [x] 3.2 Retarget the mutation records whose expression no longer matches `state.sh`: 36 records, 34 moved by applying
      each expression to the families, 2 by hand (one moved to `state-common.sh`, one read apart from the two files that
      carry the same phrase)
- [x] 4.1 Teach `layout_order_refusals` that the order is one list with the entry's chain at its head, and refuse an
      ordered row no script sources
- [x] 4.2 Teach `print_site_refusals` to read the entry's chain rather than every ordered row
- [x] 5.1 Driver probes for both rules: a second entry sourcing a later block accepted, an orphan row refused by name, a
      hole in the head refused; and the print-site fixture sources its chain
- [x] 5.2 `bash tools/loop/tests/loop-selftest.sh --tier fast` — 305 cases pass
- [x] 5.3 `bash tools/loop/tests/loop-mutations.sh --check` — 573 records apply
- [x] 5.4 `bash tools/loop/tests/loop-selftest.sh --group state` — 42 cases pass, which is the split's own proof that the
      verbs answer as they did
