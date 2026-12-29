## ADDED Requirements

### Requirement: The check's engine surface includes the portable skills

`tools/check-portability.sh` SHALL read the skills the profile declares portable from the profile's
`portableSkills` key and add their documents (`.pi/skills/<name>/SKILL.md`, `.pi/skills/<name>/REFERENCE.md`) to
the engine set, so that a project value inside a portable skill is a leak the check names with the value, the file
and the line, exactly as in any other engine.

#### Scenario: A project value in a portable skill fails the check

- **WHEN** a project value appears in a skill the profile declares portable
- **THEN** the check names the value, the file and the line, and passes when the declared skills name no project value
- **Case**: `portability#theSkillSurfaceIsCovered`
