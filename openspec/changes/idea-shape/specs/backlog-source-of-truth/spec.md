## MODIFIED Requirements

### Requirement: A finding is filed in one of two shapes, and neither is optional

The filing path SHALL accept a finding in exactly one of two shapes and SHALL refuse a finding that carries
neither: **tier A**, which owes the cause that proves it, or **tier B**, which owes the change it will be worked
as. A finding that carries both SHALL be refused rather than resolved, because which shape the work takes is not a
decision the writer may make silently. A shape-less finding whose class is the profile's `roles.unshapedClass`
SHALL instead be filed with its exemption recorded on the item; a project that declares no such class SHALL keep
the refusal unchanged.

#### Scenario: A finding with neither shape is refused

- **WHEN** a finding carries no `cause` and no `change`, and its class is not the profile's `roles.unshapedClass`
- **THEN** `tools/issues/create.sh` exits 3 with `shape-missing`, names both shapes and what each owes, and creates
  no issue
- **Case**: `create#aShapelessFindingIsRefused`

#### Scenario: A finding with both shapes is refused

- **WHEN** a finding carries a `cause` and a `change`
- **THEN** the writer exits 3 with `shape-ambiguous`, because a proven fix and a planned change are different work
  and the item may carry only the one it will be worked as
- **Case**: `create#aFindingWithBothShapesIsRefused`

#### Scenario: Either shape files

- **WHEN** a finding carries exactly one shape, complete per the requirements below
- **THEN** the issue is created, and the writer reports which shape it filed
- **Case**: `create#aTierAIsFiled`, `create#aTierBIsFiled`

#### Scenario: A shape-less idea is filed with its exemption

- **WHEN** a finding carries no `cause` and no `change`, and its class is the profile's `roles.unshapedClass`
- **THEN** `tools/issues/create.sh` files it with the body record `exempt` naming the unshaped class and writes no
  `tier` marker
- **Case**: `create#anUnshapedFindingIsExemptFromTheShape`
