# /// script
# requires-python = ">=3.10"
# dependencies = ["curl_cffi>=0.7", "trafilatura>=1.12"]
# ///
"""Polite fetcher with browser TLS impersonation.

Usage: uv run scripts/fetch.py URL [URL...] [--out DIR] [--text] [--delay 2] [--ignore-robots]
       uv run scripts/fetch.py --selftest
Exit 0 = all fetched, 3 = at least one hard block (CAPTCHA / challenge / 403 / 429): stop escalating, report.
"""

import argparse
import hashlib
import json
import sys
import time
import urllib.robotparser
from pathlib import Path
from urllib.parse import urlsplit

UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
BLOCK_MARKERS = (
    "cf-chl-",
    "challenge-platform",
    "g-recaptcha",
    "h-captcha",
    "px-captcha",
    "captcha-delivery",
    "attention required! | cloudflare",
    "access denied",
    "verify you are human",
)


def block_reason(status: int, body: str) -> str | None:
    if status in (401, 403, 429, 503):
        return f"http_{status}"
    low = body[:20000].lower()
    hit = next((m for m in BLOCK_MARKERS if m in low), None)
    return f"marker:{hit}" if hit and len(low) < 15000 else None  # big real pages may mention captcha in passing


def robots_ok(url: str, session) -> bool:
    p = urlsplit(url)
    rp = urllib.robotparser.RobotFileParser()
    try:
        r = session.get(f"{p.scheme}://{p.netloc}/robots.txt", timeout=10)
        rp.parse(r.text.splitlines() if r.status_code == 200 else [])
    except Exception:
        return True  # unreachable robots.txt = no rules
    return rp.can_fetch(UA, url)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("urls", nargs="*")
    ap.add_argument("--out", help="directory for raw bodies + index.jsonl")
    ap.add_argument("--text", action="store_true", help="print main-content text instead of raw HTML")
    ap.add_argument("--delay", type=float, default=2.0, help="seconds between requests to the same host")
    ap.add_argument("--ignore-robots", action="store_true", help="only when the user explicitly says so")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()

    if a.selftest:
        assert block_reason(403, "") == "http_403"
        assert block_reason(200, "<div class='g-recaptcha'></div>") == "marker:g-recaptcha"
        assert block_reason(200, "<html>hello</html>") is None
        assert block_reason(200, "captcha " + "x" * 20000) is None
        print("selftest ok")
        return 0

    from curl_cffi import requests as cr

    s = cr.Session(impersonate="chrome", headers={"Accept-Language": "en-US,en;q=0.9,vi;q=0.8"})
    out = Path(a.out) if a.out else None
    if out:
        out.mkdir(parents=True, exist_ok=True)
    last_hit: dict[str, float] = {}
    blocked = False
    for url in a.urls:
        host = urlsplit(url).netloc
        if not a.ignore_robots and not robots_ok(url, s):
            print(json.dumps({"url": url, "status": "robots_disallowed"}), file=sys.stderr)
            continue
        wait = a.delay - (time.monotonic() - last_hit.get(host, -1e9))
        if wait > 0:
            time.sleep(wait)
        last_hit[host] = time.monotonic()
        try:
            r = s.get(url, timeout=30, allow_redirects=True)
        except Exception as e:
            print(json.dumps({"url": url, "status": "error", "error": str(e)[:200]}), file=sys.stderr)
            continue
        body = r.text
        reason = block_reason(r.status_code, body)
        blocked |= reason is not None
        meta = {"url": url, "final_url": str(r.url), "http": r.status_code, "bytes": len(r.content), "block": reason}
        if a.text and not reason:
            import trafilatura

            body = trafilatura.extract(body, url=str(r.url), include_links=True, include_tables=True) or body
        if out:
            name = hashlib.sha1(url.encode()).hexdigest()[:12] + (".txt" if a.text else ".html")
            (out / name).write_text(body, encoding="utf-8")
            meta["file"] = name
            with (out / "index.jsonl").open("a", encoding="utf-8") as f:
                f.write(json.dumps(meta) + "\n")
        else:
            print(body)
        print(json.dumps(meta), file=sys.stderr)
    return 3 if blocked else 0


if __name__ == "__main__":
    sys.exit(main())
