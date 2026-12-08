# Working on the Hourly Case Tracker (cloud agents: read this first)

A small Flask site where production-line operators log hourly case counts, track runs, read a case count
from a photo of the case coder screen, and leave suggestions. Live at cases.hytalesanarchy.com; it runs on
the owner's own server, and **this repository is public**.

## Run it (no real data, no secrets)
```bash
python3 -m venv venv && venv/bin/pip install -r requirements.txt
bash scripts/smoke.sh                     # starts it on a throwaway copy of data.example/ and checks it
```
To click around yourself:
```bash
cp -r data.example /tmp/cases-data
CASES_DATA_DIR=/tmp/cases-data CASES_PIN=000000 venv/bin/python -c "import server; server.app.run(port=5055)"
# open http://127.0.0.1:5055  - the PIN for deleting/creating a line is 000000 here
```
- `CASES_DATA_DIR` points the app at a folder holding `log.json`, `suggestions.txt`, `products.json` and
  `photos/`. Always use a **copy** of `data.example/` so the sample files stay clean.
- Reading a case count from a photo calls Claude and needs `ANTHROPIC_API_KEY`. Without it the button
  answers "Photo reading isn't switched on yet", which is expected; don't add a key.

## Files
| File | What it is |
|---|---|
| `server.py` | app, case log, runs, PIN for deleting/creating lines. **CRLF line endings: keep them.** |
| `features.py` | photo case counts (`/api/photo/*`) and the product list |
| `index.html` | the whole page (plain HTML/CSS/JS, no build step) |
| `data.example/` | made-up sample data (fake products `9000000xx`, fake lines) |
| `scripts/smoke.sh` | the check to run before every PR |
| `scripts/update.sh` | the owner's deploy script: **do not touch** |

## Rules
1. **Work on a branch and open a pull request against `main`.** Never push to `main`. Explain the change in plain language in the PR.
2. **Run `bash scripts/smoke.sh` before the PR and paste its result into the PR.** If you add a feature, add a check for it there.
3. **No real data, ever** (this repo is public): no real people's names, employee IDs, real product codes/SKUs,
   photos from work, schedules or anything from an employer. Use `data.example/` and invent new fake values
   (product codes starting `9000000`).
4. **Never touch deploy or secrets:** `scripts/update.sh`, `.env`, systemd/nginx/server settings, keys, PINs.
   Never commit `data/`, `log.json`, `suggestions.txt` or `.env` (they're git-ignored; keep it that way).
5. Keep it simple and match the existing style (plain Flask + one HTML page). Don't add frameworks, build steps
   or new services; ask in the PR before adding a dependency.
6. Security basics stay: only the files in the static allowlist are served, deleting/creating a line needs the
   PIN, and the PIN tries stay rate-limited.

The owner reviews the branch on his own server, runs the smoke test there, and deploys it himself.
