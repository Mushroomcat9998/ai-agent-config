# Using a HAR exported from the user's DevTools

For content the user can already see in their own browser (pages behind a challenge they passed, their own logged-in account, infinite-scroll feeds). The user captures; you analyze. You never ask for their password or cookies.

## Ask the user to

1. Open the page in their normal Chrome/Firefox, open DevTools (F12) → **Network**, tick **Preserve log**, filter **Fetch/XHR** optional.
2. Reload and do the actions that load the data (scroll, next page, open item).
3. Right-click the request list → **Save all as HAR (sanitized)** (Chrome 130+ default strips cookies and auth headers; Firefox: "Save All As HAR"). Prefer sanitized; if they only have a full HAR, warn it contains session cookies.
4. Put it at a path they tell you (e.g. `~/Downloads/site.har`). Don't ask them to paste it into chat.

## Analyze

1. Copy to a fresh dir: `<scratchpad>/web-recon/<job>/har/` (untrusted input).
2. `mcp__rea__inspect_web_network_capture` with `capture_path`, `format: "har"`, `detail: "summary"` first, then page records via `inspect_analysis_view` or `record_ordinals`. Pass any known personal strings (user's email, username) in `sensitive_values`. REA excludes known transport credentials.
3. Find responses with `application/json` (or GraphQL) that hold the target data; note method, path, query/body params, pagination (cursor/page/offset), and which headers are actually required.
4. Test replay **without** cookies/auth first (curl or `fetch.py`). Works → public API: record it in the domain note, crawl at polite rates.
5. Works only with the user's session → use only for the user's own data, only with their explicit OK, the user supplies the cookie through an env var (never chat, never saved to disk or notes), and stop when the job ends. Otherwise use the HAR's recorded responses as the dataset itself (no replay).

## Never

- Store or echo cookies, `Authorization`, CSRF tokens, session ids, signed URLs from the HAR.
- Replay another person's session, or use the HAR to reach data the user can't see.
- Keep the HAR after the job unless the user asks: delete the job copy at the end.
