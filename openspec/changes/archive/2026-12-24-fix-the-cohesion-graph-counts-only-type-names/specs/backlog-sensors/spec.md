## ADDED Requirements

### Requirement: The cohesion graph reads declared type names, never keywords

A package's cohesion metric SHALL connect two files only when one file's text carries the other's declared
top-level type name. A declaration modifier or declaration keyword SHALL NOT be recorded as a declared type name.

#### Scenario: A declaration keyword is not a type name

- **WHEN** a package's files declare types with modifiers (`data class`, `sealed class`, `internal enum class`,
  `internal object`) and none names another file's type
- **THEN** no two files are connected and the largest connected component holds one of the four files (share
  0.250)
- **Case**: `packageCohesion#aDeclarationKeywordIsNotATypeName`
