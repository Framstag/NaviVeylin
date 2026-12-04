The owner waived round 1 on 2026-12-04: the round was announced at 17:22:21Z, its reviewer wrote 36 B and no
verdict, and its restart wrote 0 B — both children of this item died of the very bound this change removes,
because a review round runs on the base's tooling, not the branch's.

Decision (issue #1156, option A — "land it now, read it afterwards"): the change lands on its own gate (774
tests, 0 failures, `evidence/gate.log`), its red proof (`evidence/red-on-head.log`) and its revert-check
(`evidence/mutation-1156.log`, file restored byte-for-byte); the independent read it owes is taken afterwards,
against the fixed rules.
