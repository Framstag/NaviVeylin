# Design — the portable skills are declared in the profile and read as engines

## Root cause

The check knows its engine surface by location: `list_engines()` walks `tools/issues tools/sensors tools/loop`
(`tools/check-portability.sh:226`), `list_templates()` walks `tools/loop/prompts/*.md` (`:235`), and everything
under `.pi/**` is printed as machine-local state (`:248`). A skill is copied into the second project with the
tooling, but no path in the surface names one, so a project value inside a portable skill is invisible to the
rule.

## The single fix

`tools/tooling.json` gains a `portableSkills` array naming the 18 skills a copy takes with it. The check gains
`list_portable_skills()`, which reads that array and prints the documents that exist
(`.pi/skills/<name>/SKILL.md`, `.pi/skills/<name>/REFERENCE.md`); the engine set becomes the production tool
directories plus those documents, scanned with the same value set and the same `file:line` report. The header and
the printed exclusions say the declared portable skills are the exception to the `.pi/**` exclusion.

Each of the 18 declared skills is rephrased to configured/generic wording, never a list of the check's own: a
concrete label form such as `status/open` becomes `status/<value>`, a flag argument `--class bug` becomes
`--class <value>`, a JSON field value `"class": "bug"` becomes `"class": "<value>"`, and the project's identity —
repository, an author, the app name, the package segment and the build path — becomes `<owner>/<repo>`,
`<author>`, `<app>`, `<pkg>` and `<module>`. The 12 skills the profile does not declare stay as they are: they
are this project's own documentation and may name its values.

## Blast radius

The check, one profile key, one case and its mutation, 13 portable skill documents, one guideline paragraph,
`PORTING.md` and 2 existing selftest expectations realigned to the generic wording. No compiled file and no production behaviour changes: the check's value set is unchanged and the
scanned surface only grows. A second project that copies the tooling reads its own profile's `portableSkills`, or
none (an absent key adds nothing).

## Rollback

Revert the diff. The profile key is additive; nothing reads it but the check, and the skill rephrasings are valid
documentation either way.

## Alternatives the tree eliminated

- **A prefix convention for portable skill names** (`.pi/skills/al-*`) — that is the sibling #1536's piece and is
  not implemented here; the recorded decision (2026-12-25) chose an explicit list in this child so the two
  siblings do not invent two declaration shapes.
- **A hard-coded list inside the check** — refused by the check's own requirement that the value set be read from
  the profile, and by the case `portability#valueSetIsReadNotHardCoded`.
- **Leaving the vocabulary's label forms out of the skill scan** — refused: a portable skill must not name the
  project's vocabulary either, and the rephrase is the point of declaring the surface at all.
