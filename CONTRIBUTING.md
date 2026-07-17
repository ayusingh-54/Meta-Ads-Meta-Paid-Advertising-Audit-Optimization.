# Contributing to Meta Ads

Thanks for your interest! Whether you found a bug, have a feature idea, or want
to extend the skill for your own use, here's how to get involved.

## Reporting Bugs

Email **ayusingh693@gmail.com** with:

- Your OS and Python version
- The full error output (copy from terminal)
- The command or step that failed
- The Meta objective / account context (if applicable)

## Suggesting Features

Email **ayusingh693@gmail.com** with your idea. For larger proposals (new
sub-skills, new audit checks), describe the use case first so we can align on
scope before you build.

## Making Changes

1. Work on a copy of the package
2. Make your changes
3. Test with a sample Meta ad account before sharing
4. Send the change (or a description of it) to **ayusingh693@gmail.com** with a
   clear summary of what changed and why

### Development Setup

```bash
cd meta-ads
bash install.sh
```

### General Guidelines

- All Python scripts should output JSON for the host CLI to parse
- Shell scripts should use `set -euo pipefail` for safety
- SKILL.md files must stay under 500 lines / 5000 tokens
- Reference files (`meta-ads/references/*.md`) should be focused and under 350 lines
- Follow kebab-case naming for all directories and files
- Keep dependencies minimal — prefer stdlib over third-party where possible
- All checks are Meta-specific (M-series IDs); the catalog is the single source of truth

## Adding a New Sub-Skill

Sub-skills live under `skills/meta-<name>/` and follow a strict structure. To add one:

1. **Pick a name.** Kebab-case, prefixed with `meta-`. Example: `meta-attribution`.
2. **Mirror an existing sub-skill** as a template — `skills/meta-math/` is a clean,
   simple example; `skills/meta-analyze/` is one of the densest.
3. **Required frontmatter** in `skills/meta-<name>/SKILL.md`:
   ```yaml
   ---
   name: meta-<name>
   description: "<Functional summary of what the skill does>. Use when user says <trigger1>, <trigger2>, ..., or <triggerN>."
   user-invokable: false
   tested_date: YYYY-MM-DD
   tested_with: claude-code v2.x
   ---
   ```
   The `user-invokable: false` flag means the skill is dispatched by the `meta-ads`
   orchestrator, not invoked directly.
4. **Trigger discipline.** The `description:` field is what the LLM uses to route.
   Include 6–12 trigger synonyms (feature names, colloquial phrasings, abbreviations).
5. **Update the orchestrator.** Add a row to the routing table in `meta-ads/SKILL.md`
   and update the routing logic if needed.
6. **Add a reference file** if your skill needs domain knowledge — see below.
7. **Test it** by invoking the orchestrator with one of your trigger phrases —
   confirm your sub-skill loads.

## Adding a Reference File

Reference files in `meta-ads/references/` are loaded on-demand by sub-skills
(progressive disclosure). Use them for:

- Audit checklists (e.g., `meta-audit.md`)
- Creative specs per placement (e.g., `meta-creative-specs.md`)
- Decision trees, benchmarks, compliance tables

Guidelines:

- Keep each file focused so it fits in the dispatching agent's context.
- Add a dated header comment: `<!-- Updated: YYYY-MM-DD | v<x.y> -->`.
- Cite sources inline where possible.
- For audit checks, follow the existing Meta ID convention (M01, M02, …).

## Testing Audit Checks

The `tests/` pytest harness pins the Meta check catalog bidirectionally against
`meta-ads/references/meta-audit.md`, verifies the scoring math, and snapshot-tests
routing. Run it with:

```bash
pip install -r requirements-dev.txt
pytest -q
```

New checks should have a corresponding fixture and deterministic pass/warn/fail
conditions.

## Security

For security issues, **do not post publicly**. Email **ayusingh693@gmail.com**
privately. See `SECURITY.md`.
