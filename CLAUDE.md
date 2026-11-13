# howls-herdr

Plugin `howls-herdr` (repo + directory keep this name) contains one skill named `pm-herdr` (`SKILL.md` at the root, `name: pm-herdr`); the `howls-skills` marketplace lives in its own repo: https://github.com/howls-skills/howls-skills-marketplace.git.

Deprecated: superseded by `pm-orca` (howls-orca); bug fixes only.

## Version source

- `SKILL.md` frontmatter → `metadata.version`.
- After a release: sync the `version` of the `howls-herdr` entry in `.claude-plugin/marketplace.json` of the marketplace repo.

## Version bump + changelog rules (mandatory)

- Every commit that changes content ⇒ the same commit bumps the version and adds a `CHANGELOG.md` entry. No bump when only `CLAUDE.md` or `.gitignore` changes.
- Semver: patch = fix, docs, refactor with no behaviour change; minor = new skill/reference/flag/feature, backward-compatible behaviour change; major = changing a JSON schema, a config/env name, the skill name, a CLI flag, or default behaviour.
- Several changes in one commit ⇒ take the highest level, bump once.
- Changelog entry: `## [x.y.z] - YYYY-MM-DD` (today, ISO), groups `### Added / Changed / Fixed / Removed`, each line says what changed for the user.
- After committing: `git tag v<version>`.
- Commit messages follow Conventional Commits, in Vietnamese.

## Conventions

- CLAUDE.md in English; README + CHANGELOG follow DOC_LANG (Vietnamese); commit messages Conventional Commits in Vietnamese; skill content (SKILL.md, references) stays in Vietnamese, not translated.
- Skill names follow the `pm-evolve` constitution (howls-pm): `<role>-<function>`; this skill is `pm-herdr`, the plugin/repo stays `howls-herdr`. Keep "howls-herdr" in the trigger phrases.
- Role skills are referenced by their current names: `ba-srs`, `ba-design`, `dev-codemap`, `dev-implement`, `dev-bugfix`, `dev-review`, `dev-docs`, `tester-testcase`, `tester-run`, `tester-evidence`, `tester-report`, `devops-pipeline`, `devops-deploy`, `devops-release`, `devops-monitor`, `pm-orchestrate`.
- Never hard-code model names: pick from `agy models` by version number.
