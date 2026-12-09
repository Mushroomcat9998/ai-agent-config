---
name: verify-issues
description: Verify existing issue or ticket outcomes, dry-run their fixes or proposed tracker updates, and decide what is ready to close or still needs work. Use for requests to confirm, close, or update one or more issues based on evidence, including post-release checks.
---

# Verify issues

## Check prerequisites before verification

- From the request and workspace, identify the access, inputs and tools each check needs. Check existing access using approved, non-secret checks. For GitHub, test a read on the target repo with the configured connector or CLI. For Backlog, use the configured API client or project-approved key source without printing the key. For AWS, check the SSO profile, account, role, region and access needed for the relevant resources. Check other dependencies as applicable, such as the target revision, required approvals, test data or a completed observation window.
- Notify the user as soon as a prerequisite is missing, before running checks that depend on it. Say which issue or check is blocked, what is needed, and how to provide it safely. Ask the user to sign in, configure a key through the approved local mechanism, or provide a specific non-secret input as appropriate. Keep tokens, credentials and secret values out of chat, logs and reports. Continue independent checks while waiting.

## Establish what would resolve each issue

1. Resolve the tracker, repository or project, and issue ID from the request and workspace. Read the live issue, relevant comments, linked PRs or releases, and dependencies. Treat local drafts as context and check their claims against current evidence. Use the project's tracker rules. Map a ticket-key prefix to its tracker (for example `ABC-123` to the team's Jira or Backlog project). For GitHub `#N` references, confirm the repository and whether the number identifies an issue or a PR. For release verification, read the applicable development flow and release-verification template.
2. Turn the requested outcome and agreed acceptance criteria into observable checks. Include an environment, account or region, commit or deployed artifact, and time window wherever those change the answer. State any inferred criteria. Verify independent issues as far as possible when another issue is blocked. Reuse shared checks and attribute the results to each applicable criterion.

## Obtain evidence

- Start with existing evidence. Check that it covers the exact target, version or configuration, and relevant time or run before relying on it. Follow a change from code or PR to build, deployment or apply, and observed behavior when the issue requires those stages. A green CI job, merged PR, or passing plan proves only its own stage.
- For each remaining criterion, establish the expected result and run a check that can distinguish it from failure. Inspect the actual output, exit status, warnings and partial results. Check relevant edge cases and regressions when they affect acceptance. Use local tests or static checks for code claims, and read-only logs, metrics, resource descriptions, queries, or safe smoke checks for runtime claims. For scheduled work, verify a genuine run in the expected window when that behavior is an acceptance criterion.
- For a technical dry-run, inspect what the command actually does, including downstream calls. Use a preview mode, a non-mutating plan, or an isolated test target whose side effects fit the authorized scope. For Terraform, verify the stack, workspace, inputs and account, inspect the proposed changes, and report the coverage of a targeted plan. Keep shared systems and production read-only during verification. Use real evidence for live claims and label mock or fixture results as local checks.
- For a tracker dry-run, show the exact proposed comment or field and status changes for each issue. Keep the tracker read-only. If live verification is also requested, apply the technical checks above.
- Record each criterion as `Pass`, `Fail`, or `Unverified`. Include the observed result and a source link or reproducible check. For an unverified item, name the missing evidence or blocker, such as access, a pending rollout, or an incomplete observation window. Record timestamps with a time zone. Use sanitized summaries and keep secrets, personal data, and raw infrastructure plans out of shared artifacts.

## Hand off risky commands

- Default to user execution for risky operational commands, including `git push -f`, `terraform apply`, deploys, destructive changes and writes to shared infrastructure or data. A request to run one also defaults to handoff. Execute it yourself only if the user explicitly overrides that default for the exact action and applicable permissions and project rules allow it. For `cat .env` or other requests that would dump secrets, use a scoped check such as whether a required key is present. If the user needs to inspect a value, ask them to do it locally and share only the relevant non-secret result.
- Give the user the exact command to run, with the working directory, environment or account, profile and verified arguments where applicable. For `terraform apply`, include the reviewed plan path when available. Mark unknown arguments as placeholders, state what the command changes, and say what sanitized result is needed. After the user runs it, verify the resulting state with read-only checks before marking the criterion as passed.

## Decide and act

- **Ready to close** when every required criterion passes in the stated scope and linked blockers are resolved. Report agreed follow-ups that can proceed independently. For a requested administrative closure, such as a duplicate, verify the reason and link the canonical issue where applicable.
- **Keep open or update** when a criterion fails or is unverified. Name the remaining work or check, its impact, the evidence needed to finish, and the owner if known. Mark work required for closure so it is visible among follow-ups. For an already closed issue with contradictory evidence, report the discrepancy and propose the appropriate tracker action.
- Treat verification, confirmation, and requests for a closure recommendation as read-only by default. For an explicitly authorized tracker update or closure, apply only the requested changes and honor any existing project approval requirements. Re-read the issue before changing it and reassess if the state or evidence changed. Read back the result and report successful, skipped and failed actions per issue. After a timeout or partial failure, check the tracker before retrying any write.

Lead with one verdict per issue. For a batch, use a compact table with issue, target, verdict, evidence and next action. For a single issue, a short list of criteria and outcomes is enough. Include the actual tracker state when recommending or performing a change. When the project has an agreed reporting format, use it for the requested artifact.
