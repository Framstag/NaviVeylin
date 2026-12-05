## ADDED Requirements

### Requirement: The details input compares its resolved address by content

The details input SHALL compare its resolved address by the address's content, and SHALL NOT compare it by the
identity of the array that carries it: two inputs whose fields are equal and whose resolved addresses hold the same
street, house number, admin region and postal area in the same order SHALL be one value — equal, and with the same
hash code — and two inputs whose resolved addresses differ in any of those entries SHALL be two values. A null
resolved address SHALL equal only a null resolved address.

#### Scenario: The same resolved address is one value

- **WHEN** two details inputs carry the same label and two arrays holding the same street, house number, admin region and postal area
- **THEN** the two inputs are equal and their hash codes are equal
- **Case**: `DetailsResolverTest.testTheSameResolvedAddressIsOneValue`

#### Scenario: A different resolved address is another value

- **WHEN** two details inputs carry the same label and address arrays that differ in the house number
- **THEN** the two inputs are not equal
- **Case**: `DetailsResolverTest.testADifferentResolvedAddressIsAnotherValue`
