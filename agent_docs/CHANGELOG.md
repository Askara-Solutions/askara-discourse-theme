# agent_docs Changelog

Append-only. One dated entry per rule change to `CLAUDE.md` or `agent_docs/*` — a one-line heading
(`## [date] type | summary`) plus as much explanation as the change actually needs. Never edit past
entries — if an entry turns out wrong, add a new one correcting it, don't rewrite history.

Trigger: [CLAUDE.md § Rules](../CLAUDE.md).

## [2026-12-22] chore | Git hooks enforce the branch and commit rules (BDEV-575)

`.githooks/` carries askara-workflow's git hooks (4.2.0), switched on per clone with
`git config core.hooksPath .githooks`. § Rules now names them as what enforces the `main` and commit-format rules:
the plugin stopped judging Bash commands in 5.0.0.

## [2026-10-20] docs | Drop the "ignore any Devin Review check" note now the Devin GitHub app is suspended (BDEV-500)

The `devin-ai-integration` GitHub app (installation 93266240) was suspended for the org on 2026-10-20, so its
skipped "Devin Review" check no longer posts on PRs here or in `askara-community`. Removed the "ignore it"
sentence that BDEV-499 added to § Rules (Merge gate); the rest of the gate wording is unchanged. Suspension is
reversible: if the app is reinstated, restore a note that its check is not a review. Mirrors BDEV-500 in
`askara-community`.

## [2026-10-20] docs | The `askara-pr-review` plugin replaces Devin and the `/code-review` fallback as the merge-gate review (BDEV-499)

Supersedes BDEV-248 and BDEV-270 (entries below stay as history). Devin is discontinued, so § Rules
(Merge gate) and Workflow now say the user runs `/askara-pr-review:pr-review <PR> --force` on every PR
and every finding gets a tagged reply (`[defect]`, `[improvement]`, `[noise]`, `[won't-fix]`). `--force`
is always passed: the plugin skips PRs that only touch `.md .mdx .rst .txt .json .yml .yaml` or
lockfiles as trivial, which covers docs, `about.json` and `settings.yml` PRs here, and it has no effect
on PRs with code. Enabled `askara-pr-review@askara-solutions` in `.claude/settings.json`. Mirrors
BDEV-498 in `askara-community`.

## [2026-08-18] docs | Devin now reviews this repo; added a `/code-review` fallback when Devin isn't auto-triggered (BDEV-270)

Corrects the BDEV-248 gate: this repo's CLAUDE.md said **Devin does not review this repo** (public →
self/human review only). That's now false — Devin was enabled for this repo 2026-08-18 and reviewed
PRs #26–28. Updated § Rules (Merge gate) + Workflow to say Devin auto-reviews here (at PR open; don't
bank on a re-review of later pushes). Also added a **`/code-review` fallback**: when Devin isn't
auto-triggered (out of credits, an un-re-reviewed push, or the connection lapses), run the
`/code-review` skill — log every finding (ignore the confidence-score cutoff), each as an individual PR
comment, as Devin does. Mirrors the same change in `askara-community` (BDEV-270).

## [2026-08-17] docs | Added a pre-merge gate: CI green + Devin review addressed before any merge (BDEV-248)

Mirrors the same rule added to `askara-community` in the same issue. No PR may be merged until CI is
green (`gh pr checks` — the theme `lint` job) **and** it has been reviewed, with any findings resolved,
recorded as a comment on the Linear issue, and the issue moved to **Under Review**, before
`gh pr merge --merge`. Convention only (no hook enforces it).

**Devin does not review this repo.** Devin's GitHub review runs in private mode and this repo is
**public**, so there is no automated Devin review here (confirmed while landing BDEV-248: theme PR #20
only ever ran `lint`, never a Devin review). The review half of the gate is therefore self/human review;
if Devin is ever enabled for this repo, its review becomes a required part of the gate too. The initial
draft wrongly copied `askara-community`'s "Devin auto-reviews every PR" wording — corrected here before
merge.

- `CLAUDE.md § Rules`: new **Merge gate** bullet (Devin step conditional / N-A for this public repo).
- `CLAUDE.md § Workflow`: the one-line lifecycle now names the merge gate between PR and merge.

Canonical detail lives in `askara-community` (`CLAUDE.md § Rules` + `agent_docs/checklists.md § Before
Merging`); this repo carries the mirror bullet and links there. This change is one of two PRs under
BDEV-248 — this one references the issue without `Closes`, so the community PR's `Closes BDEV-248` owns
the auto-close.

## [2026-08-13] fix | Convert component -> full theme so colour palettes register (BDEV-210)

Installing the component on the live instance revealed that current Discourse (2026, post-Horizon)
does NOT register `about.json` `color_schemes` from a theme _component_ — the imported component
reported `color_schemes: []`. Discourse's own docs describing component colour schemes are stale
(last reviewed 2022). Switched `about.json` `component` to `false` (full theme) so the three brand
palettes (Askara Light / Dark / Parchment) register and one can be set as the site default. Same
fonts + SCSS + phosphor governance otherwise. A standalone hand-made "Askara brand color palette"
already on the instance (with phosphor wrongly mapped to quaternary/highlight) is to be deleted once
the theme's palettes are in.

## [2026-08-13] chore | Repo bootstrap (BDEV-210)

Created `askara-discourse-theme` as a public standalone repo for the Askara Discourse theme
component. Mirrored askara-community's workflow discipline (`.claude/` isolation hook +
`askara-workflow` plugin, `CLAUDE.md` § Rules, PR template, `.gitignore`) and added the Discourse
theme scaffold (`about.json`, `common/common.scss`, `assets/` fonts, official CI). Brand values are
sourced from `Askara-Solutions/brand.askara.solutions` at a pinned commit — see CLAUDE.md § Brand
source. Corrected the commit/PR enforcement wording carried over from askara-community's (stale)
CLAUDE.md: in askara-workflow plugin v1.23.0 `commit-validation.sh` **is** wired (enforced);
`pr-validation.sh` is **not**.
