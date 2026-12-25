# project-99

## Ground rules

- **Git:** agents may commit, but must never push. This applies to this repo and to the `project-99.wiki/` submodule. Pushing is always done by a human.
- **Testing:** work test-first (TDD), and keep the tests *lean*. Write unit tests, plus a few basic integration tests for only the most essential behaviour. Use the ecosystem's standard test runner with its default setup.
- **Automation:** when a task is likely to repeat, capture it once as a script in `scripts/` or a skill in `.claude/skills/`. Prefer deterministic scripts over agent skills.
- **As code:** wherever the tool supports it, define infrastructure, configuration, dashboards and other setup as code committed to the repo, so a fresh clone plus one command reproduces it. Host-specific settings (bind address, ports, later secrets) live in an uncommitted `.env` that the human copies from `.env.development`; that copy is an accepted manual step, and Compose fails fast if it is missing. Use a tool's UI only to explore, then capture the result in files.
- **Tools:** use established, industry-standard tools and libraries before building your own.
- **Design:** build for the problem in front of you (YAGNI), and defer what is invisible to stakeholders and cheap to change later. Spend ahead in two cases. The first is *one-way doors*, decisions that are expensive to reverse, such as data models, storage, public interfaces and external contracts; record them as ADRs in the wiki. The second is what stakeholders see, because this solo project lives on their buy-in, so polish they will see is worth paying for early.
- **Sources:** when discussing a decision, back each option with high-trust sources the user can read: official docs, specs and RFCs, vendor engineering blogs, or well-regarded books and papers. Link only to pages you have actually opened and confirmed. Carry the sources into any ADR the decision produces.

## Documentation

- **Domain and architecture docs** (glossary, project context, ADRs, architecture overviews) live in the GitHub wiki, cloned as the `project-99.wiki/` submodule, and are committed there separately from code. Write them as flat, Title-case, hyphenated pages in `project-99.wiki/`.
- **Agent steering** (`CLAUDE.md`, `docs/agents/`) lives in this repo. Don't put it in the wiki.

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues for `szeyoong-low/project-99` using the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default triage labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human` and `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context, in the wiki: use `project-99.wiki/Glossary.md` in place of a root `GLOSSARY.md`, and `project-99.wiki/ADR-NNNN-slug.md` in place of `docs/adr/`. See `docs/agents/domain.md`.
