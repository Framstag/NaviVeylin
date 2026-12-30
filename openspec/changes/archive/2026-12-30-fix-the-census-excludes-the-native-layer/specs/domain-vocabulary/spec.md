# Spec Delta — domain-vocabulary

## ADDED Requirements

### Requirement: The census reads the three main source sets

The census SHALL read the Kotlin and Java files of `app/src/main`, `auto/src/main` and `core/src/main`, and
SHALL NOT read the native layer under `app/src/main/cpp` or any test source set.

#### Scenario: A surface observed only in the native layer is not a census surface

- **WHEN** a declared surface is observed only in a file under `app/src/main/cpp`
- **THEN** the census does not observe it and the check refuses the row as `phantom`
- **Case**: `glossary#theNativeLayerIsOutsideTheCensus`
