# Hourly Case Tracker

Read **AGENTS.md** first: how to run it on sample data, the files, and the rules.

The short version:
- Run `bash scripts/smoke.sh` (uses a copy of `data.example/`, no secrets). Paste the result into your PR.
- Work on a branch and open a PR against `main`. Never push to `main`.
- Public repo: no real names, IDs, product codes, photos or work data. Use the fake sample data only.
- Never touch `scripts/update.sh`, `.env`, deploy settings, keys or the PIN.
- `server.py` uses CRLF line endings: keep them.
