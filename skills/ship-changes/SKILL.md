---
name: ship-changes
description: >-
  Work on EXISTING code changes or a received review, in the mode inferred from a short
  request. resolve: review a PR/branch/diff, propose and fix (plan, STOP for approval,
  then review/fix/verify loop). review: review a PR only, propose without changing code,
  no approval step. respond: take one review, judge each point, fix the valid ones and
  draft rebuttals for the rest (plan, STOP, then fix and auto-review). Verifies or
  dry-runs on real data when reading is not enough. Output as drafts/ (English, no
  hard-wrap, no em/en dash), nothing posted. Invoke with a PR, diff, review or a
  plans/<file>.md path (Claude Code "/ship-changes ...", Codex "$ship-changes ...",
  OpenCode "use the ship-changes skill"); also "review PR 123", "giải quyết review này",
  "phản biện review này". Works in Claude Code, Codex and OpenCode.
---

# ship-changes

Sibling of **ship-feature**. The input is **code that already exists** or **a review someone gave**,
not a request to build something. Everything shared is **delegated to ship-feature** so the two never
drift:

- the two-stage shape (plan, STOP for approval, then execute) where a mode needs it,
- **Conventions** (Vietnamese conversation, English artifacts, no hard-wrap, no em/en dash, drafts
  under `drafts/<slug>/`, stage explicit paths only),
- **Repo facts**, **Runtimes**, **Model tiers**, the **Escalation rule**, **Verify / dry-run**,
- Phases 2 to 7 and **Gates and safety**.

Load the `ship-feature` skill first through the runtime's skill mechanism (the project-scoped one if
this repo has one, otherwise the global one; as a fallback read `../ship-feature/SKILL.md` next to
this file) and apply those sections exactly. This file only states what is different. Nothing here
overrides them.

## Roles

- The **orchestrator** is the session's own model, chosen by the user on purpose. It picks the mode,
  routes the work, triages, decides verdicts and consensus, and handles escalations.
- **Review sub-agents** and **code sub-agents** act on instructions from this skill. Reviewers report
  findings or per-point assessments with evidence, coders implement exactly the fix list they are
  given. Neither picks the mode nor makes the final call; they propose, the orchestrator decides.
- Reviewer independence holds: reviewers are fresh agents that did not write the code, and in
  `respond` they are also independent of the review's author and of the PR's author.

## Modes

The user gives a short request. Infer the mode, state it in one line (for example "Mode: review
(chỉ review PR #123, không sửa)"), and continue. Ask one question only if the request is truly
ambiguous. A wrong guess is cheap: `resolve` and `respond` stop at a plan the user approves, and
`review` changes nothing.

| Mode | Input | What it does | Approval step |
|---|---|---|---|
| **resolve** | a PR, branch, range, patch or the working tree | review, propose, and fix | yes, plan (Stage A), then Stage B |
| **review** | a PR (or any diff) | review and propose only, never changes code | none |
| **respond** | one review (comments, report, pasted text) plus the PR it is about | judge each point, fix the valid ones, draft rebuttals for the rest | yes, plan (Stage A), then Stage B |

Inference rules, in order:
1. The input is a review (a review URL or id, review comments, a review report, pasted review text) →
   **respond**.
2. A PR or diff, and the wording asks to fix or resolve ("giải quyết", "sửa", "fix", "resolve",
   "harden") → **resolve**.
3. A PR or diff, and the wording asks only to look ("review", "xem", "đánh giá", "check", "đề xuất"
   without "áp dụng") → **review**.
4. The user's own uncommitted or local changes, no qualifier → **resolve** (the original behavior).
5. A PR with no qualifier at all → **review**, because read-only is the safe default. Tell the user to
   say "giải quyết" to go on to fixes.

A `review` report can feed a later `resolve`: treat the report as external review comments.

## Evidence rule (all modes)

Reading code is not always enough. When a finding, a verdict or a rebuttal depends on runtime
behavior, the orchestrator has a sub-agent get evidence and does not argue from reading alone.

- The orchestrator decides when evidence is needed. A small-tier sub-agent runs a **non-mutating**
  check (test, script, query, dry-run, curl) under ship-feature's **Verify / dry-run** rules: real
  data and real resources, access checked first, credentials never printed, nothing applied or written.
- In `resolve` and `respond` the verify method is part of the approved plan. In `review` there is no
  plan: use only read-only checks with access already in place. Anything that needs new credentials
  or access, or would mutate, is an Escalation (ask first).
- Run code against a **throwaway worktree** of the PR, never in the user's working tree, in `review`
  and while judging in `respond`.
- Label every result as `verified: <command, outcome>` or `by reading only`. A rebuttal that claims
  "this works" or "this cannot happen" needs `verified`, or it must say it is reasoning.
- A failed or surprising check is a finding, never something to hide.

## Minor/Nit rule (all modes)

Goal: spend review and fix effort on what matters, not on every small remark. Blocker and Major are
always kept. Each **Minor** or **Nit** (rated by a reviewer sub-agent, by the external review's author,
or by the orchestrator when no severity was given) is kept only if it is worth acting on. The
orchestrator decides on the merits, with the same bar as ship-feature's Minor/Nit pass:
- **Keep**: real bug risk, correctness, a clear maintainability trap, a name or comment misleading
  enough to cause a wrong change later, missing tests for behavior this change adds.
- **Drop**: style preference the linter or formatter does not enforce, speculative "might matter
  someday", churn whose cost outweighs its value, anything already handled. Record a one-line reason.
  Dropped items are not fixed, not deferred to the issue draft, and not raised in review drafts.
- Never drop a security finding this way (Escalation rule). When unsure whether an item is worth it,
  keep it.

Where it applies: `review` step 4, `resolve` Phase P (known fixes from review comments) and Stage B
(ship-feature Phases 5 and 6), `respond` step 3.

## Mode: review (no plan, no code change)

1. **Resolve the PR**: `gh pr view`, `gh pr diff`, existing review comments read-only. Slug
   `pr-<number>`. Create a throwaway worktree only if a check needs the code to run; remove it after.
   Never touch the user's working tree or branch.
2. **Discover repo facts**, characterize the change (files, intent, how it maps to the PR description).
3. **Review**: fresh large-tier reviewers, lenses chosen per ship-feature Phase 2 (security lens
   mandatory when a security trigger is touched). **One round**, there is no fix loop.
4. **Triage** (orchestrator). Escalation items are shown prominently and never dropped. Apply the
   Minor/Nit rule: dropped items do not reach any draft.
5. **Evidence** where needed (Evidence rule).
6. **Write drafts** (English, no hard-wrap, no dash): `review-report.md` (findings highest to lowest
   severity, each with an ID, `file:line`, evidence label, and a proposed fix as text or snippet),
   `review-summary.md` (the top-level comment: verdict, count per severity, and a `- [ ]` checklist
   per severity so the host tracks progress; follow `templates/review-summary.md`) and
   `review-comments.md` (one inline comment per finding that has a line in the diff, starting with
   the same ID; follow `templates/review-comment.md`). Give each finding one ID (`S1`, `A2`, `M3`...)
   and use it in all three files. Optionally a `suggested.patch` drafted by a small-tier agent.
   **Nothing is applied, committed, pushed or posted.**
7. **Report in Vietnamese**: top findings, what was verified, the Minor/Nit dropped (count and one-line
   reason each), where the drafts are, and "nói 'giải
   quyết' để sửa theo report này".

## Mode: resolve (plan, approval, fix)

This is the original ship-changes flow, now with a PR as a first-class input.

**Input.** Resolve the source in order: explicit `<source>` (a PR number or URL, a ref range, a commit
`<sha>`, a patch file to apply to a fresh branch, `staged`, `working`); else uncommitted working-tree
changes (if clean, ask for a source); else a diff pasted inline. For a PR, check out its branch
locally (never onto the default branch). Optional **Description** (intent, focus) and **external
review comments** or a `review` report to resolve, read read-only. Fixes are local. Pushing to a PR
branch is the user's call.

### Stage A, Phase P: characterize, plan, review once, save, STOP
1. Resolve the source and produce the concrete diff. Echo what is being reviewed.
2. Discover repo facts. Do not ask what you can look up.
3. Characterize (no code is written): what changed, how it maps to the Description, baseline test/lint
   results, obvious gaps.
4. Draft the plan (large tier) with ship-feature's template, adapted: `Goal and acceptance` (what
   "done" means: no Blocker/Major, given review comments resolved, verify passes); `Approach` becomes
   **Change summary and fix list** (characterization plus the fixes already known from review comments,
   failing baseline tests, obvious gaps; Minor/Nit filtered by the Minor/Nit rule, dropped ones listed
   with their reason so the user can restore them); `Risks and security` with open items per the Escalation rule;
   `Execution settings` including verify/dry-run, access needed and models; `Review focus` in place
   of an implementation brief.
5. Review the plan once with a fresh large-tier agent that did not draft it, then update it.
6. Save to `plans/<slug>.md` with `Trạng thái: chờ duyệt`. Create no branch, change no code.
7. Stop and hand over as ship-feature step 7: path, short summary, open questions with
   recommendations, "chạy `/ship-changes plans/<slug>.md` sau khi duyệt".

## Mode: respond (judge a review, rebut or fix)

**Input.** One review: a PR review (URL or id), its comments, a review report file, or pasted text.
Find the PR or branch it is about (from the URL, else ask). The review's author may be a person or
another tool. Slug `review-<pr-number-or-short-name>`.

### Stage A, Phase P: assess every point, plan, review once, save, STOP
1. **Parse** the review into numbered points: location, claim, requested change, the author's severity
   if given. Read the PR diff and the surrounding code, plus the PR description.
2. **Assess each point** with fresh large-tier sub-agents that are independent of the review's author
   and the PR's author (one per cluster of related points, or per point for a large review). Instruct
   them to steelman the reviewer first, to be neither deferential nor defensive, and to return per
   point: verdict (`valid`, `partly valid`, `not valid`, `unclear`), reasoning, and evidence labeled per
   the Evidence rule. Behavioral claims are checked by running something, not argued from reading.
3. **Decide** (orchestrator). The final verdict per point is the orchestrator's, and it says why when it
   differs from a sub-agent. Rules:
   - A **security** point is never judged `not valid` on the orchestrator's authority alone. Escalate
     it to the user with the evidence and options.
   - `unclear` becomes a `[DECISION]` question to the user, or a clarifying question drafted to the
     reviewer.
   - A `valid` or `partly valid` point rated Minor or Nit that fails the Minor/Nit rule becomes
     `valid, not needed`: no code change, and a polite reply instead of a fix.
4. **Draft the plan** with ship-feature's template, adapted:
   - `Approach` is a **per-point table**: point, verdict, evidence, and the action.
   - `valid` / `partly valid`: the concrete fix (what changes, where), for the code sub-agent.
   - `not valid`: the **rebuttal comment**, drafted in full: English, polite, evidence-based, with
     concrete `file:line` references, acknowledging the concern it answers, no dashes.
   - `valid, not needed`: the reply, drafted in full: thank the reviewer, agree where they are right,
     and say briefly why the code stays as it is in this PR (same tone and rules as a rebuttal).
   - `unclear`: the clarifying question to post.
   - Plus Execution settings (verify with access needed, models) and Review focus.
5. **Review the plan once** with a fresh large-tier agent that did not draft it. It checks that each
   verdict is justified by its evidence, that no rebuttal is weak or wrong, that no valid point was
   dismissed (each `valid, not needed` must meet the Minor/Nit rule), and that the fix list covers every `valid` point. Update the plan.
6. Save to `plans/<slug>.md` with `Trạng thái: chờ duyệt` and **stop**. The user's step is editing the
   verdicts and rebuttals. Hand over as ship-feature step 7.

---

## Stage B: Execute (resolve and respond, only from an approved plan)

### Phase 0: Setup
As ship-feature Phase 0, with these differences:
- Source, Description, review points or comments, Review focus, commands and models all come from the
  plan. Do not ask again. Echo a short restatement and continue.
- Re-resolve the diff and compare it with the plan's characterization. If it changed materially, say so
  and treat it as an Escalation (plan deviation).
- Branch hygiene: fixes are applied, so be on a safe branch. If uncommitted changes sit on the default
  branch, create `fix/<slug>` and carry them over. For a patch or a range off the default branch, apply
  onto a fresh branch. Never apply fixes onto the default branch. **Do not commit**: fixes stay in the
  working tree until the user approves the drafts and asks. (ship-feature's multi-phase execution and
  local phase commits do not apply: these plans are a single phase.)

### Phase 1
- **resolve**: characterize. Reuse the plan's characterization against the current diff and add current
  test, lint and verify results (run verify once now). No code is written.
- **respond**: **fix the valid points.** A small-tier code sub-agent implements exactly the plan's fix
  list, one traceable change per point, nothing beyond it. Then test, lint, verify once.

### Phases 2 to 7: identical to ship-feature (delegated)
Follow ship-feature **Phase 2 (review) → 3 (triage) → 4 (fix, test, lint, verify) → 5 (loop to
consensus) → 6 (settle follow-ups) → 7 (deliver drafts)**, with these substitutions:
- **Review sub-agents always run on their own after code changes, in every mode that changes code.**
  The user never has to ask. In `respond` the reviewers also check that every `valid` point is truly
  resolved by its change and that nothing regressed.
- "the diff" = the diff captured in Phase 0 (in `respond`, the fix diff on top of the PR).
- "the plan" = the plan's goal and Description (in `respond`, the per-point table).
- Repo facts = the plan's Execution settings. Fixes are applied by the small tier. Triage and
  consensus are the orchestrator's.
- **Phase 7 artifact deltas** (no feature plan): in commit footer, PR/MR body and issue content,
  replace `Refs:` / `## Scope` / `Context:` with a `## Context` section citing the change source
  (branch, range or PR) and the Description in plain words. Never cite local patch files, plans, drafts
  or scratch notes.
- **respond adds `review-replies.md`**: one entry per review point, ready to paste, English, polite, no
  hard-wrap, no dash. `valid`: say what changed, in plain words (no private references). `not valid`:
  the rebuttal from the plan, updated if later evidence changed it. `valid, not needed`: the reply from
  the plan. `unclear`: the clarifying
  question. Nothing is posted, no thread is resolved, unless the user asks.

Everything else is unchanged: commit shape, PR/MR template (including the sanitized final verify summary
in `## Verification`), issue template, slack message tone, the 4-round cap, the Minor/Nit pass and follow-up settlement, the
Escalation rule, drafts approval before anything outward-facing, and "never auto-push, PR/MR, issue,
comment or chat".

## Upgrade path to A (Workflow, Claude Code only)
Same inner loop as ship-feature, so it shares phase A. The approved plan carries the launch inputs
(source, description or review points, review focus, settings). The script diffs the source in place of
an implement stage, then runs the review → verify → fix → verify → loop-until-dry pipeline. Mode
inference, Phase P, the Escalation rule, Phase 6 decisions and Phase 7 stay skill-driven.
