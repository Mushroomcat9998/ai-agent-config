<!--
Template for one inline review comment (one block per finding in `review-comments.md`), posted on the diff line it names.
Rules: English, polite, concrete, no hard-wrap, no em/en dash. One finding per comment. The ID matches the summary checklist.
The location must be a line the PR adds or changes, or the host cannot anchor it. When the real cause sits outside the diff, anchor on the nearest changed line that leads to it and name the outside location in the text ("`path:line`, outside this diff").
Evidence sentence: say what was run and what came out ("Reproduced against a throwaway database: ..."), or say it is from reading. Never claim "this works" or "this cannot happen" without having run it.
End with the fix as a question or a short suggestion, not an order. Add a snippet only when it is shorter than the explanation.
`review-comments.md` layout: a title, one line saying the tag at the start of each comment is the finding ID used in the summary, then the blocks below separated by `---`.
-->
**`<path>:<line>`** (`<symbol>`)

[<ID>] <Severity> (<area, when not obvious>): <what is wrong, in one or two sentences>. <Evidence: what was run and what happened, or "By reading only">. <Why it matters: who or what is affected>. <Fix, as a question: "Could we ...?">
