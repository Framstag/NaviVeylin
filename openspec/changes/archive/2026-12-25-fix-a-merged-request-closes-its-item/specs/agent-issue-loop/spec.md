## ADDED Requirements

### Requirement: A merged standing request closes its item at the boundary

The run SHALL read the owner's merged change requests at each item boundary and SHALL close the item each branch
names, with the forge's merge commit as the closure's evidence, when that item is open and the merge commit is an
ancestor of the base branch. A request that is merely open, is authored by another login, names no item, names an
item already closed, or whose merge commit the base does not carry SHALL close nothing.

#### Scenario: A merged request closes its open item on the merge commit

- **WHEN** the boundary reads an owner's request that reads `MERGED`, whose branch names an open item, and whose
  merge commit is an ancestor of the base
- **THEN** the boundary closes that item through the closure path with the merge commit as the landing and as its
  evidence, advances the base to the fetched base that carries the commit, records `landing-merged`, and leaves a
  merely open request, another author's request and a merged request whose commit is not on the base unclosed
- **Case**: `land#aMergedRequestClosesItsItem`
