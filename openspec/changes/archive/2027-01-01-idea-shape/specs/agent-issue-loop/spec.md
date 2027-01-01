## ADDED Requirements

### Requirement: An unshaped idea is not work and is not refused

The pre-screen SHALL leave a candidate whose class is the profile's `roles.unshapedClass` out of the queue with
the verdict `unshaped`, neither refused nor settled, and SHALL write no refusal label for it. A project that
declares no unshaped class SHALL keep the class vocabulary and the refusal branches unchanged.

#### Scenario: An idea is excluded with its own verdict and no refusal label

- **WHEN** an eligible candidate carries the profile's `roles.unshapedClass` and the profile declares one
- **THEN** the pre-screen gives it the verdict `unshaped`, names the class in its reason, leaves it out of the
  queue, and writes no refusal label on the tracker
- **Case**: `prescreen#anIdeaIsNotWorkAndWritesNoRefusal`
