---
name: ship-feature
description: >-
  Take a feature, issue, or review item from request to delivery in two stages with
  one human approval between them. Stage A (Phase P): draft a plan, review it once with
  a fresh large-model agent, save it to plans/ and STOP for approval. Stage B (Phases
  0-7, only after approval): implement with a small model, then loop independent
  multi-agent review (large model) → fix → test/lint → verify/dry-run until consensus,
  then fix or reject each follow-up item, then write the commit message, PR/MR description, follow-up issue content and
  team-comms update to drafts/ (English, no hard-wrap, no em/en dash). Invoke with a
  request or issue to plan, or with a plans/<file>.md path to execute an approved plan
  (Claude Code "/ship-feature ...", Codex "$ship-feature ...", OpenCode "use the
  ship-feature skill"); also "ship the plan", "thực hiện plan", "lên plan cho ...".
  Works in Claude Code, Codex and OpenCode; project-agnostic.
---

# ship-feature

Two stages, one gate between them:

- **Stage A, Plan (Phase P).** Input is a request, issue, ticket, or review item. Output is a
  reviewed plan in `plans/`. The skill then **stops**. The user reviews and edits the plan.
- **Stage B, Execute (Phases 0 to 7).** Input is the approved plan. The skill implements,
  reviews, fixes, verifies, settles follow-ups, and writes delivery drafts. No further prompts unless the
  Escalation rule fires.

The point of the two-session model this replaces is **reviewer independence**: code is
reviewed by fresh agents that did NOT write it, and the plan is reviewed by an agent that did
NOT draft it. Never let a context grade its own work.

This skill is **project-agnostic**. It carries no hardcoded repo facts. If a project has its
own project-scoped `ship-feature` skill, that one takes precedence there.

## Which stage am I in?

- Argument is a path to an existing plan file (`plans/...md`, or a plan directory) → **Stage B**.
  Invoking the skill with the plan path is the approval. A plan file merely existing, or sitting
  in `plans/`, is never approval. If the plan's `## Open questions` still has unresolved items,
  do not start Stage B: list them and ask.
- Anything else (free text, issue URL, ticket key, "review comments on PR #N") → **Stage A**.
- No argument → ask whether to plan something new or execute an existing plan (list `plans/`).
- **Multi-phase plans.** A plan may split the work into several **plan phases** (not to be confused
  with this skill's own Phases 0 to 7). Each plan phase is usually executed in a fresh session to keep
  context small. Invoke Stage B with the plan path plus a phase: `plans/x.md phase 2`, or `next` /
  nothing for the first phase not marked done. See "Multi-phase execution" under Stage B.

## Conventions (defaults, the user can override per run)

- **Conversation with the user: Vietnamese.**
- **Plans: the user's language (Vietnamese by default)**, because the user reviews and edits them.
- **Shipped artifacts: English**, never hard-wrapped (one bullet per line, prose as one
  continuous line), **no em dash or en dash** (use commas, colons, parentheses or a new
  sentence). Saved as files under `drafts/<slug>/` for the user to review. Also keep the
  dash rule in the templates of this skill: do not copy a dash back in.
- `<slug>` = the plan's file or directory name without extension.
- Before you edit the plan's Progress section, re-read the plan: the user may have edited it.
- `plans/` and `drafts/` are **untracked working files**. Never commit them unless the user
  asks. In this and many repos they are not gitignored, so: **stage explicit paths only, never
  `git add -A` or `git add .`**, and run `git status` before any commit.

## Repo facts: discover, don't assume

Establish these in Phase P and record them in the plan's **Execution settings**. Check sources in
this order and stop at the first that answers each question. A `## Ship settings` section in the
project's CLAUDE.md or AGENTS.md, if present, wins over inference.

- **Test command**: CLAUDE.md or AGENTS.md, README first; otherwise infer from the manifest of the touched
  subproject (`package.json`, `pyproject.toml` + `uv run pytest`, `Makefile`, terraform dirs, ...).
- **Lint/format command**: same sources (`ruff`, `eslint`, `terraform fmt/validate`, ...).
- **Verify/dry-run approach**: see "Verify / dry-run" below. Pick it with the user's approval in the plan.
- **Remote host and deliverable type**: `git remote -v`. GitHub → Pull Request (`gh pr create`,
  only when the user asks). GitLab → Merge Request (text only unless asked). Else text.
- **Base and target branch**: `git remote show origin` or the repo's documented flow
  (the project's AGENTS.md may define environments and release rules; follow them).
- **Commit convention**: recent `git log`; match its structure.
- **Stack skill**: the one skill that fits the tech stack, chosen from the skills that are
  actually available in the session. Typical picks: Python AI/agent code → `ai-agent-development`,
  Terraform/infra → `terraform-skill` (plus `mlops-engineer` if installed), ML serving →
  `ml-engineer`. If the natural pick is not installed, say so in the plan instead of guessing.
- **Plans location**: usually `plans/`; confirm.

## Runtimes: Claude Code, Codex, OpenCode

The skill is the same in all three. Only the mechanics differ. Work out which runtime you are in
and use its column. "Sub-agent" below means a fresh context with its own model; "ask the user"
means a plain question in chat followed by ending the turn (use a structured question tool only
if the runtime has one).

| | Claude Code | Codex | OpenCode |
|---|---|---|---|
| Spawn a fresh sub-agent with a chosen model | `Agent` tool, `model:` set explicitly on every call (custom reviewer agents otherwise use their frontmatter default) | ask for a sub-agent and name the model; if the model cannot be set per sub-agent, run the step as a separate `codex exec -m <model>` | the task/sub-agent mechanism with an agent whose `model` is set in config; otherwise a separate `opencode run -m <provider/model>` |
| Named reviewer agents | `architecture-reviewer`, `logic-reviewer`, `code-design-reviewer`, `code-security-reviewer`, `test-quality-reviewer` | none: give a generic sub-agent the lens description | none: same as Codex |
| Cross-runtime option | Codex via `codex:codex-rescue` / `codex:review` | n/a | n/a |
| Project instructions file | CLAUDE.md | AGENTS.md | AGENTS.md |

**No sub-agent support, or the chosen model cannot be set?** Fall back to sequential passes in the
same session: before each review lens, state that you discard all prior implementation reasoning and
re-derive findings from the diff, the plan and the test results only. Tell the user once that
independence and tier separation are degraded. Never skip the review or the verify step because of this.

## Model tiers

Pick the tier by the role of the step, not by habit.

| Tier | Steps | Claude Code | Codex | OpenCode |
|---|---|---|---|---|
| **Large** | draft plan, review plan, code review, second-look verification of contested findings, evaluate/benchmark, deciding what to verify | `opus` | gpt-6.2-astra, gpt-6.1-sol | a configured model the user names |
| **Small** | implement, apply fixes, run tests, run lint, write and run verify/dry-run, collect result notes, write the Phase 7 artifacts | `sonnet` | gpt-6.1-terra | a configured model the user names |

Rules:
- Use only the model names above, or ones the user gives. Do not invent versions. If a model is
  unavailable or the name is rejected, stop and ask which to use instead (do not silently fall
  back to a different tier).
- OpenCode has no default pair: read the configured models (`opencode debug config`). If only one is
  configured, use it for both tiers and apply the degradation notice above. If several, propose a
  large/small pair in the plan. Never invent a model name.
- The plan's Execution settings records the models. The user approves them with the plan, so
  there is no extra prompt in Stage B. A `Models:` line in the plan or invocation overrides this table.
  If the plan names models from another runtime (planned in Claude Code, executed in Codex), keep the
  tier and use this runtime's column. That is not an escalation.
- **Routing and decisions belong to the orchestrator**, the session's own model, which the user
  chose on purpose: which mode or path to take, triage, whether a finding is real, the consensus call,
  handling escalations. Sub-agents never route or decide. Reviewers report findings with evidence,
  coders implement what they are told, both following this skill. For a contested or high-impact
  finding the orchestrator may ask a fresh large-tier agent for a second look, but still decides.
  If the session model is clearly below large tier, say so once at the start and continue.
- Small-tier agents must return **real command output** (command, exit code, relevant tail), not
  only a verdict. The orchestrator re-runs the test and lint commands once on the final code
  before Phase 7, because a summary is not evidence.
- Reviewer independence still holds across tiers: the implementer, the fixers and the reviewers
  are always different agents.

## Escalation rule: stop and ask, do not decide

Applies in **every** phase, to the orchestrator and to every sub-agent. When any trigger below
fires, stop that line of work, do not pick an option, and ask the user (in Vietnamese). Present:
what was found, why it matters, 2 to 3 options with trade-offs, and a recommendation.

Triggers:
- **High-impact security**, concretely: IAM policy, role or trust changes that widen access;
  security group, NACL, WAF, CloudFront or allowlist changes; secrets, credentials, KMS or SSM
  handling; exposing an endpoint, bucket or port publicly; authn/authz or tenant-boundary changes;
  access to prod data or personal data; disabling or weakening a check, guard or policy; new
  dependencies with network or exec privileges; any finding the security reviewer rates High or
  Critical, or reports with low confidence or "cannot determine".
- **Unclear**: ambiguous requirement, plan contradicting the code, or two or more valid designs
  whose trade-off (cost, risk, compatibility, effort) the user owns.
- **Irreversible or shared side effects**: `terraform apply`, deploys, migrations, DB writes,
  anything on prod, force-push or history rewrite, writes to the tracker, chat or a PR.
- **Missing access**: credentials, a role, a login or network reach that verify/dry-run or benchmark
  needs and you do not have or cannot confirm. Report it before relying on it; never substitute a mock.
- **Plan deviation**: the implementation cannot follow the approved plan, or needs to change its
  scope or approach in a material way.

Handling:
- Sub-agents are told: "if you hit any of these, do not decide; return it as `ESCALATE: <what, why, options>`".
- In **Phase P**: record each as `[SECURITY]` or `[DECISION]` in `## Open questions`, with options
  and a recommendation, and present them when handing the plan over. The plan is not ready for
  approval until the user has seen them.
- In **Phases 1 to 6**: escalated items are exempt from "auto-apply Blocker + Major" and from the
  Minor/Nit rebut path. They do not count toward consensus until the user decides. Independent work
  may continue; anything that depends on the decision waits.
- Never downgrade a security finding's severity or rebut it on your own.

## Verify / dry-run

Tests and lint show the code is internally correct. Verify/dry-run shows what **applying** the change
would do. It is part of the loop, not a final extra.

- **Defined in the plan** (Execution settings), approved by the user. Examples: `terraform plan`
  against the target env, running a script against dev with read-only access, a `curl` check of an
  endpoint, a dry-run flag of a CLI, a migration on a scratch DB, rendering a template. State the
  expected result so a pass is checkable.
- **Real data and real resources, not mocks.** Verify/dry-run and any evaluate/benchmark run against
  the real thing: real data, real infrastructure or services (the env the plan names), real
  configuration. Mocks, stubs, fixtures and synthetic data are fine for unit tests, but they do not
  count as verify or benchmark evidence. If the real thing cannot be used, do not quietly fall back
  to a mock: stop and ask, and run a mock-based check only if the user explicitly accepts it (then
  label it as such in the results).
- **Access is checked up front.** In Phase P, work out what the verify needs (cloud profile or role,
  DB or warehouse login, API tokens, VPN, a credentials file) and check read-only whether you
  already have it (for example `aws sts get-caller-identity`, a connection test, `gh auth status`).
  Anything missing or unconfirmed goes into `## Open questions` as `[ACCESS]` with what is needed,
  for which step, and the least-privilege option, **before** the user approves the plan. If access is
  lost or insufficient in Stage B, stop and report it (Escalation rule). Do not request wider
  permissions, borrow other credentials you happen to find, or work around a denial on your own.
- **Handling credentials.** Use them only through the tool or CLI that needs them. Never print, log,
  paste or commit secrets, and never copy them into `drafts/`, plans or artifacts. Reading a
  credentials file or signing in is part of the verify, so the plan states it and the user approves
  it there. Real data stays where it is: results in `drafts/` and the PR carry counts, shapes and
  sanitized samples, not raw records or personal data.
- **Non-mutating by default.** It must not apply, deploy, write to a shared DB, or touch prod. Anything
  that does falls under the Escalation rule. If the plan's verify step would mutate, stop and ask.
- **Valid only for the exact code state it ran on.** Any later code change invalidates it; re-run.
- **Where things live** (untracked, never committed unless the user asks): scripts and raw output in
  `drafts/<slug>/verify/`, per-round notes (command, code state, result, key counts or diffs,
  surprises) appended to `drafts/<slug>/result.md`. Redact credentials, tokens and secrets before
  saving.
- **Failure handling**: a failed or surprising verify result is a **Blocker** finding. It feeds the
  next fix round like any review finding.
- **Into the artifacts**: after the final round, write a short, sanitized summary of the final verify
  into the PR/MR `## Verification` section (what was checked, how, against which env, expected vs
  actual, headline numbers such as "3 to add, 0 to change, 0 to destroy", and what was not verified).
  No raw logs, no account IDs or secrets, and no link or mention of `drafts/` files.

---

## Stage A: Plan

### Phase P: Plan, review once, save, STOP
1. **Understand the request.** Read the request fully. If it names a tracker ticket or issue, read it
   read-only (follow the project's AGENTS.md for how). Read the code the change touches, and trace the
   real flow before designing anything.
2. **Discover repo facts** (see above). Do not ask the user what you can look up.
3. **Draft the plan** (large tier; the orchestrator may draft if it is itself large-tier, otherwise
   delegate) using the template below. Anything security-related or uncertain goes into
   `## Open questions` per the Escalation rule, not into a decision.
4. **Review the plan once** with a **fresh large-tier agent that did not draft it**. Give it the plan,
   the request, and the repo facts. Ask it to check: scope against the request, feasibility against
   the actual code, security and risk gaps, whether the verify/dry-run step is meaningful and
   non-mutating, ambiguity, and whether every Execution setting is runnable. It returns findings by
   severity (Blocker > Major > Minor > Nit). One pass only.
5. **Update the plan** from the findings. Fixable items are fixed. Security items and real decisions
   become `## Open questions` entries, not edits that quietly choose.
6. **Save** to `plans/<slug>.md` (or `plans/<slug>/` if the repo groups multi-file plans that way)
   with a status line `Trạng thái: chờ duyệt`. Nothing is implemented in Stage A, no branch is created,
   no code is touched.
7. **Stop and hand over.** Tell the user (Vietnamese): the plan path, a 3 to 5 line summary, the open
   questions with your recommendations, and "chạy `/ship-feature plans/<slug>.md` sau khi duyệt".
   End the turn. Do not continue into Stage B.

### Plan template
Write in the user's language. Keep it as short as the work allows.
```
# Plan: <title>

- Source: <issue URL / ticket key / request>
- Base branch: <base>   Branch: <type>/<slug>
- Trạng thái: chờ duyệt

## Goal and acceptance
- <observable outcomes, checkable>

## Out of scope
- <explicit non-goals>

## Approach
- <files/areas and what changes in each, in dependency order>
- If the work is large, split it into numbered **plan phases**. Each one is separately shippable
  and checkable: its own scope, acceptance and verify step, small enough for one session.
  Single-phase plans skip the splitting and the Progress section.

## Risks and security
- <what could go wrong, blast radius, rollback>

## Open questions
- [SECURITY] <question, options, recommendation>
- [DECISION] <question, options, recommendation>
(empty means none; must be empty or answered before Stage B)

## Execution settings
- Stack skill: <skill>
- Test: <command>
- Lint/format: <command>
- Verify/dry-run: <what, exact commands, real data and resources used, why it is non-mutating, expected result>
- Access needed: <credentials/roles/logins/files per step, and whether already confirmed>
- Evaluate/benchmark (if any): <what, on which real data and resources, metric, baseline>
- Review agents: architecture-reviewer, logic-reviewer, code-design-reviewer, code-security-reviewer, test-quality-reviewer
- Models: large=<opus | gpt-...>, small=<sonnet | gpt-...>
- Target branch / deliverable: <branch, PR or MR>
- Commit convention: <style>

## Progress
(multi-phase plans only; Stage A leaves every phase "not started"; Stage B owns this section)
Branch: <branch>   Base ref: <sha>   Last updated: <date, runtime>

| Plan phase | Status | Start ref | End commit | Test / lint / verify | Deviations |
|---|---|---|---|---|---|
| 1. <name> | not started | | | | |
| 2. <name> | not started | | | | |

### Handoff
(one block per finished phase: decisions made, surprises, what the next phase must know; 3 to 5 lines)

## Implementation brief
<optional: constraints, libraries to use or avoid, focus, things to avoid>

## Review focus
<optional: what reviewers must weigh, severity bar, areas to ignore>
```

---

## Stage B: Execute (only from an approved plan)

### Phase 0: Setup
1. Read the plan fully, including Execution settings, Implementation brief and Review focus. These
   replace any per-run prompt: do not ask the user again for briefs, skills, commands or models. Echo
   a 3 to 5 line restatement (scope, acceptance, commands, models) for the record, and **continue**
   without waiting.
2. If `## Open questions` has unresolved items, stop and ask (Escalation rule).
3. Quick sanity check that the settings still hold (branch exists or can be created, commands exist,
   the plan's base is still current). If something material drifted, treat it as an Escalation.
4. Branch hygiene: if on the default branch, create the plan's branch from the base. Never implement
   onto the default branch. If already on a sensible feature branch, stay.
5. Load the stack skill named in the plan.
6. Baseline: run the test and lint commands once so regressions are attributable.

### Multi-phase execution
Applies when the plan has a `## Progress` section. Stage B then runs **one plan phase per
invocation** and stops. The plan file is the source of truth for status; git confirms it.

- **Resolve the target phase**: the one named in the invocation, else the first not marked done. If an
  earlier phase is not done, or the target is already done, ask before going on.
- **Phase 0 additions**: read Progress and the Handoff blocks of finished phases, then **cross-check
  with git**: you are on the recorded branch, the previous phase's End commit exists and is an
  ancestor of HEAD, and the working tree is clean (or holds only this phase's earlier partial work
  that Progress mentions). Any mismatch is a plan deviation: Escalation rule, do not guess. Mark the
  phase `in progress` with its **Start ref** (current HEAD) in Progress.
- **Scope**: implement only this phase. "The diff" for review is `Start ref..working tree`, "the plan"
  is the plan plus this phase's section. The 4-round cap and consensus rule apply per phase.
- **Close the phase** once consensus is reached, Phase 6 has settled this phase's follow-ups, and the
  verify passes on the final code:
  1. Commit **locally** to save the trace: explicit paths only (code and config, never `plans/` or
     `drafts/`, never `git add -A`/`.`), run `git status` first, one commit for the phase unless it has
     clearly separable concerns. Message follows the repo convention, English, no em or en dash, no
     private references (the artifact rules apply). **Never push.**
  2. Update Progress: Status `done`, End commit SHA, real test/lint/verify results (point to the round
     in `result.md`), deviations, and a Handoff block for the next phase.
  3. Report in Vietnamese: what the phase did, results, deviations, and the invocation for the next
     phase (`plans/x.md phase N+1`). Then stop. Do not continue into the next phase.
- **Follow-ups**: Phase 6 runs in every plan phase, before closing it, so its fixes land in that phase's
  commit. Kept items carry forward in `review-report.md`.
- **Last phase**: after closing it, run Phase 7 over the cumulative diff (`Base ref..HEAD`), using every
  phase's `result.md` and `review-report.md` notes. Phase 7 is skipped for earlier phases.
- If the session is interrupted mid-phase, Progress says `in progress` and the next session resumes by
  re-reading it and the working tree. Do not restart work that git already shows as done.
- Single-phase plans (no Progress section) behave as before: no commits until the user approves drafts.

### Phase 1: Implement (small tier)
1. Implement strictly to the plan's scope, following the Implementation brief and the stack skill.
   Honor Out of scope. Match surrounding code idiom. Delegate to a small-tier agent; tell it the
   Escalation rule and to return `ESCALATE:` instead of deciding.
2. Run test and lint; fix failures before review.
3. Run the **verify/dry-run** once and record it (see "Verify / dry-run").
4. Produce an **implementation summary**: what changed (files and intent), mapping to the plan, real
   test/lint/verify results, deliberate deviations. This feeds the reviewers.

### Phase 2: Independent review (large tier)
Spawn **fresh** reviewers in parallel where the runtime allows (large tier; see "Runtimes").
Give each: the **diff** (`git diff`), the **plan**, the test/lint/verify results, and the **Review
focus**, but NOT the implementer's self-justification. Reuse the same Review focus every round.

Default lenses (scale down for small diffs, up for risky ones). Claude Code has a named agent per
lens; elsewhere give a generic sub-agent the lens text:
- `logic-reviewer`: logic bugs, edge cases, plan conformance.
- `architecture-reviewer`: layering, dependency direction, module boundaries.
- `code-design-reviewer`: SOLID, coupling/cohesion, naming, API ergonomics.
- `code-security-reviewer`: input handling, authz, secrets, injection, IAM/network exposure (weight
  up for repos touching auth, infra access, payments or user data).
- `test-quality-reviewer`: coverage of new behavior, flakiness, missing edge cases.

Selection: the orchestrator picks the lenses per diff. The only fixed rule is that
`code-security-reviewer` always runs when the diff touches any security trigger in the Escalation
rule. Every other lens, including `logic-reviewer`, is optional (verify/dry-run already covers a lot
of behavioral correctness). Record which lenses were skipped and why in `review-report.md`.

**Finding format**: every finding has a **severity label** and a concrete fix, sorted highest to lowest:
**Blocker** > **Major** > **Minor** > **Nit**. Reviewers also flag any Escalation-rule trigger as
`ESCALATE`. Aggregate, dedupe, and present one ordered list with `file:line`, severity, problem, fix.

### Phase 3: Triage and verify findings (orchestrator decides)
- Drop obvious false positives (note why, don't silently cut), except security findings, which only
  the user may drop.
- Valid but out-of-scope suggestions are not dropped: add them to the follow-up list for Phase 6.
- For contested or high-impact findings, confirm the claim against the code before acting.
- Route every `ESCALATE` item to the user now (Escalation rule).

### Phase 4: Fix, test, lint, verify (small tier executes)
- No per-round user gate. The plan's approval covers auto-applying **Blocker and Major** findings
  that are not escalations. Minor and Nit go through the Phase 5 pass.
- Apply the fixes (small-tier agent, with the Escalation instruction), then run, in order:
  test → lint → **verify/dry-run**. Record real results, and append the round to `result.md`.
- A failing step is fixed before the next review round, or reported if it cannot be.

### Phase 5: Loop until consensus
- Re-run Phase 2 on the updated diff with fresh agents, passing the latest test/lint/verify results.
- **Consensus** = a round with no open Blocker, no open Major, no unresolved escalation, and a
  passing verify on the exact final code state.
- **Minor/Nit pass** in the first round that otherwise has consensus: for each remaining Minor/Nit,
  decide on the merits. Serious (real bug risk, correctness, a clear maintainability trap) → fix and
  re-review. Otherwise rebut with a short reason and remove it. Rebutted findings are dropped, not
  deferred. Security findings are never rebutted this way.
- Cap at **4 review rounds**. If the cap is hit with Blocker/Major open, stop and report the list.
- Each round, one convergence line: `round N: X Blocker, Y Major, Z Minor/Nit, verify pass|fail`.
- Record rounds and dispositions in `drafts/<slug>/review-report.md`.

### Phase 6: Settle follow-ups (orchestrator decides, small tier executes)
Runs after consensus, before any drafts. Goal: `issue-content.md` holds only items that truly must wait,
not everything the run happened to notice.
- **Input**: every follow-up collected so far (implementation deviations and notes, valid out-of-scope
  findings from Phase 3, Minor/Nit left open). Re-check each against the final code: some are already
  gone.
- **Decide each item on the merits** (orchestrator), one of:
  - **Fix now**: it is needed (real bug risk, correctness, a clear maintainability or security trap, or
    a gap in what this change ships) and fixing it does not change the plan's scope or approach in a
    material way.
  - **Reject**: not needed (speculative, style preference, already handled, cost outweighs value).
    Record a one-line reason. Rejected items are dropped, not deferred.
  - **Keep as follow-up**: needed, but separate work or a material scope change. It stays in
    `issue-content.md` with why it waits. If you are unsure whether it should be fixed now, that is a
    plan deviation: Escalation rule.
- Security findings are never rejected or deferred on your own: route them to the user (Escalation
  rule). Same for items that would hit any other Escalation trigger.
- **Fixes go through the normal loop**: small-tier agent applies them (with the Escalation
  instruction), then test → lint → verify/dry-run, then one fresh review round on the updated diff
  (Phase 2 rules, lenses picked for what the fixes touched). A new Blocker or Major goes back through
  Phases 3 to 5; this round counts toward the 4-round cap.
- Record each item's disposition (fixed, rejected with reason, kept) in `review-report.md`, and one line:
  `follow-ups: X fixed, Y rejected, Z kept`. Nothing to settle → say so and continue.

### Phase 7: Deliver drafts
Re-run test and lint yourself on the final code, and re-run verify if the code changed since the last
verify. Then have a **small-tier agent** write the artifacts as files under `drafts/<slug>/`
(give it the final diff, review report, verify notes and the rules below), and read the drafts
yourself against the artifact rules before handing them over. **Do not push, open a PR/MR, edit a PR
or issue, post to chat, or file an issue, and do not commit beyond the local phase commits of a
multi-phase plan.** The user's review of the drafts is the gate. Act only on explicit instruction.
Commits, once asked, use explicit paths (see Conventions). If local phase commits exist,
`commit-message.md` lists them, flags any whose message should be reworded, and proposes whether to
keep or squash them. It does not rewrite them unasked.

Artifact rules: **English**, **never hard-wrapped**, **no em or en dash**. No private references: the
text is read by people who never see your working files, so never mention plan files, drafts, scratch
notes, briefs, local paths or round artifacts. State the why and what in the text. A reference is fine
only if the target is pushed or already public (a tracker URL, a committed doc).

**1. `commit-message.md`**: match the repo convention's structure; English always. Split into logical
commits if concerns are separable. Default shape:
```
<type>(<scope>): <imperative summary, 72 chars max>

<why and what changed>
```
Add a `Refs:` footer only for a ticket or issue that exists in the tracker.

**2. `pr-description.md`**: Markdown, targeting the discovered target branch ("Pull Request" for GitHub,
"Merge Request" for GitLab). Follow the repo's PR template or flow doc if there is one (AGENTS.md may
require, for example, a release ticket URL and what was checked and how). `## Verification` is always
present: if no verify/dry-run ran, say so and why, never leave it out or fill it with test/lint results.
Distinguish merged, deployed/applied and verified in a real env; CI green or a health check alone is not
verification.
```
## Summary
<1 to 3 sentences: what and why>

## Changes
- <file/area>: <change>

## Testing
- <test command>: <result>
- <lint command>: <result>

## Verification
- Checked: <what behavior or outcome was checked>
- How: <command or method, env and data or resources used (real, not mocks), read-only or dry-run>
- Expected vs actual: <expected result> / <actual result, headline numbers>
- Not verified: <what is still unverified (e.g. prod, ranking quality, end-to-end), why, and who or what step covers it; "none" only if truly nothing>

## Scope
<what is covered and what is explicitly deferred, written out, not linked to a local plan>

## Review
<consensus summary: rounds, findings resolved>
```

**3. `issue-content.md`**: only the items Phase 6 kept as follow-ups, each with why it waits. Fixed,
rebutted and rejected items are not included. If nothing was kept, say so plainly.
```
Suggested title: <short, imperative>

## Follow-ups
- [Minor|Nit] <file:line>: <valid finding left for later, and why>

## Out of scope
- <area/file>: <what was noticed>. Deferred: outside plan scope.

Context: branch <branch>
```

**4. `slack-message.md`**: short, copy-paste ready. Tone: polite, friendly, humble. It is a request for
help, not an announcement. Ask for review softly, no bragging, no private references.
```
:rocket: <feature>, ready for review
• Summary: <1 line>
• Test: <test result>, <lint result>
• PR/MR: <link or branch → target branch>
<one soft closing line asking for review>
```

**5. `review-report.md` and `result.md`** (working notes, not shipped): the round-by-round findings and
dispositions, and the detailed verify/dry-run notes. They stay untracked. Mention to the user where they
are, and which parts of the final verify result you put into the PR description and why.

## Gates and safety
- Gates: **plan approval** (between Stage A and B), **Escalation rule** (any time), **draft approval**
  (before anything outward-facing). There is no per-round fix gate.
- The only automatic commit is the **local phase commit** of a multi-phase plan (see "Multi-phase
  execution"). Never auto-push, force-push, open a PR/MR, post to chat or file an issue. Never rewrite
  pushed history without asking; a follow-up fix is a new commit.
- Never `terraform apply`, deploy, or write to shared data stores as part of verify.
- Report test, lint and verify results faithfully with real output. If something was skipped, say so.
- Respect plan scope; flag scope creep instead of implementing it.

## Upgrade path to A (Workflow, Claude Code only)
A Workflow runs unattended and cannot prompt mid-run, so the approved plan already carries everything
a launch needs (`args`: plan path; models and settings are read from the plan). Phases 1 to 5 map onto
a `Workflow` script: `pipeline()` over reviewers with adversarial verification, loop until dry with the
4-round cap as a budget guard, implement and fix agents in `isolation: 'worktree'`. Phase P, the
Escalation rule, Phase 6 decisions and Phase 7 stay skill-driven because they need the human.
