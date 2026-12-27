## MODIFIED Requirements

### Requirement: Unclassified items are classified, in the same pass

An item that carries no kind SHALL be classified by the same pass, and the classification SHALL be written
by the tooling rather than by the interpreter that proposed it. The pass SHALL propose only the classes the
profile's `roles.classifyClasses` names, so it never proposes the profile's unshaped class; an empty role leaves
the whole kind vocabulary as before.

#### Scenario: The unclassified set is the queue

- **WHEN** items without a kind are selected
- **THEN** exactly those items are classified, and an item that already carries a kind is never
  reclassified by this pass
- **Case**: `classify#selectsOnlyUnclassified`

#### Scenario: A proposal outside the vocabulary is refused

- **WHEN** a proposed kind or area is not in the project's vocabulary
- **THEN** nothing is written and the refusal names the value
- **Case**: `classify#refusesAnOutOfVocabularyProposal`

#### Scenario: An existing value outside the vocabulary is reported

- **WHEN** an item already carries an area the vocabulary does not contain
- **THEN** the pass reports it and does not silently relabel it
- **Case**: `classify#reportsAnOutOfVocabularyCategoryWithoutWriting`

#### Scenario: Classification writes nothing else

- **WHEN** an item is classified
- **THEN** only its kind and area change, so classification cannot promote an item or alter its state
- **Case**: `classify#writesOnlyClassAndCategory`

#### Scenario: The pass never proposes the unshaped class

- **WHEN** the profile declares `roles.classifyClasses` and a proposal names a kind outside it
- **THEN** nothing is written, the refusal names the value, and the plan lists only the classes the pass may
  propose
- **Case**: `classify#doesNotProposeTheUnshapedClass`
