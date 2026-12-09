<!--
Template for the top-level review comment (`review-summary.md`), posted as one general note on the PR/MR.
Rules: English, no hard-wrap, no em/en dash. Replace every <...>. Drop a severity section when it is empty, but keep its row in the count table (count 0).
IDs: one prefix per area, numbered from 1 within the prefix, never reused in the same review. Default prefixes: S security, A architecture and behaviour, L logic, T tests, M other Minor items. Use only the prefixes you need and list them in the legend line.
The same ID starts the matching inline comment (`[S2] Major (security): ...`), so the checklist and the threads line up. A finding with no single line to point at (config, design, docs) lives only here.
GitLab and GitHub both count `- [ ]` items, so the PR shows "x of y" as the author ticks them.
-->
## Review summary: <PR/MR reference>

**Verdict: <approve | approve with comments | request changes>.** <Two or three sentences: what is good, the main reason for the verdict, the IDs that drive it.> Details for each item are in the inline comments, tagged with the same ID.

| Severity | Count | IDs |
|---|---|---|
| Blocker | <n> | <IDs> |
| Major | <n> | <IDs> |
| Minor | <n> | <IDs> |
| Nit | <n> | <IDs> |
| Total | <n> | |

ID prefixes: <**S** security, **A** architecture and behaviour, **T** tests, **M** other Minor items>.

Evidence: "verified" means reproduced against <throwaway resources: what was real, for example a real database, the branch's own server, the real model>; "reading" means found by reading the code.

Please tick an item when it is fixed, or reply on its inline comment if you disagree.

### Blocker

- [ ] **<ID>** (<area>, <verified | verified live | reading>): <one-sentence problem, plus the fix when it fits in a few words>. `<path:line>`

### Major

- [ ] **<ID>** (<area>, <evidence>): <problem>. `<path:line>`

### Minor

- [ ] **<ID>** (<area>, <evidence>): <problem>. `<path:line>`

### Nit

- [ ] **<ID>** (<area>, <evidence>): <problem>. `<path:line>`

### Suggested order

1. <IDs to fix first, grouped when they touch the same code>
2. <...>

### What was verified

All runs used <throwaway resources, and the PR's own code>.

- **Lint and tests:** <commands and counts; name pre-existing failures and say they also fail on the base branch; give the skip count for suites that need Docker or services>.
- **<Component>:** <claims that held at runtime, in a short list>.
- **<Live runs, if any>:** <what ran, how many LLM or paid calls, the headline result>.

Not covered: <what was not checked and why, in one line>.
