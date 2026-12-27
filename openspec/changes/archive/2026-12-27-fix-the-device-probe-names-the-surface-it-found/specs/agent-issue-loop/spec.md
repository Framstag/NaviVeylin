## ADDED Requirements

### Requirement: A device's answer serves an item only for the surface its category needs

A device answer SHALL make an item workable only when the surface the project's probe reported serves every
category the profile names a surface for; a category it names none for SHALL be served by any answer, and a profile
that names none SHALL keep serving every device item as before.

#### Scenario: A car item keeps its verdict on a phone's answer while a category with no surface is offered

- **WHEN** the project's probe answers for the slot reporting a phone surface, the profile ties `car` to
  `automotive`, and the queue holds a `category/car` item beside a `category/verification` item
- **THEN** the car item keeps its device verdict and spends no child, and the verification item — a category the
  profile names no surface for — is offered by the very same answer
- **Case**: `prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork`
