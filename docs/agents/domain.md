# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

## Where domain docs live

Domain documentation for project-99 (the glossary, project context, ADRs and architecture overviews) lives in the GitHub wiki, which is cloned as the `project-99.wiki/` submodule. It is committed separately from the code and published as wiki pages. Agent steering (`CLAUDE.md`, `docs/agents/`) stays in this repo, not the wiki. This **overrides** the default locations the skills assume:

| Skills' default        | In this repo                                  |
| ---------------------- | --------------------------------------------- |
| `GLOSSARY.md` (root)   | `project-99.wiki/Glossary.md`                 |
| `docs/adr/NNNN-slug.md` | `project-99.wiki/ADR-NNNN-slug.md`           |

The wiki is flat: GitHub wiki pages are addressed by file name, not folder, so don't create subdirectories. ADRs keep sequential numbering. To find the next number, scan `project-99.wiki/ADR-*.md` for the highest one. Use Title-case, hyphenated file names to match the existing pages.

## Before exploring, read these

- **`project-99.wiki/Glossary.md`**
- **`project-99.wiki/Context.md`**: project scope and the systems in play. This is background, not the glossary.
- **`project-99.wiki/ADR-*.md`**: read ADRs that touch the area you're about to work in.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily, at the wiki paths above, when terms or decisions actually get resolved.

## File structure

Single-context repo:

```
project-99/
├── CLAUDE.md
├── docs/agents/                  ← agent steering (stays in the repo)
├── project-99.wiki/              ← git submodule (the GitHub wiki)
│   ├── Home.md
│   ├── Context.md
│   ├── Glossary.md
│   ├── Observability-service.md
│   ├── ADR-0001-Prometheus-blackbox-and-grafana.md
│   ├── ADR-0002-Service-label.md
│   └── ADR-NNNN-<Title-case-slug>.md
└── src/
```

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `Glossary.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0002 (Service label), but worth reopening because…_

## Committing

Wiki changes are committed and pushed from inside `project-99.wiki/` (its own git repo), separately from code changes. The parent repo only records the submodule pointer.
