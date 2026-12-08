#!/usr/bin/env bash
# smoke.sh - start the case tracker on a throwaway copy of data.example/ and check it answers.
# No real data, no secrets, no internet needed. Safe to run anywhere (cloud agents, laptops, the server).
#   bash scripts/smoke.sh            (exit 0 = all good)
set -euo pipefail
cd "$(dirname "$0")/.."
PORT="${PORT:-5055}"
PY="${PYTHON:-python3}"; [ -x venv/bin/python ] && PY=venv/bin/python
TMP="$(mktemp -d)"
cleanup() { [ -n "${PID:-}" ] && kill "$PID" 2>/dev/null || true; rm -rf "$TMP"; }
trap cleanup EXIT
cp -r data.example/. "$TMP/"

# Sample data folder, a known test PIN, and no Claude key (photo reading then says "not switched on").
CASES_DATA_DIR="$TMP" CASES_PIN=000000 ANTHROPIC_API_KEY="" \
  "$PY" -c "import server; server.app.run(host='127.0.0.1', port=$PORT)" >"$TMP/server.out" 2>&1 &
PID=$!
for _ in $(seq 1 40); do
  "$PY" -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$PORT/', timeout=1)" 2>/dev/null && break
  sleep 0.25
done

PORT="$PORT" TMP="$TMP" "$PY" - <<'PYEOF'
import json, os, sys, urllib.request, urllib.error
B = f"http://127.0.0.1:{os.environ['PORT']}"
fails = []
def req(path, body=None):
    r = urllib.request.Request(B + path, data=json.dumps(body).encode() if body is not None else None)
    if body is not None:
        r.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(r, timeout=10) as resp:
            return resp.status, resp.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read()
def check(label, ok):
    print(("PASS " if ok else "FAIL ") + label)
    if not ok:
        fails.append(label)

c, b = req("/"); check("home page answers with its title", c == 200 and b"<title>Hourly Case Tracker" in b)
c, b = req("/log.json"); log = json.loads(b) if c == 200 else []
check("log.json comes from data.example (lines 1 and 2)", {"1", "2"} <= {e.get("line") for e in log})
c, b = req("/api/products"); check("product list is the sample one", c == 200 and "900000002" in json.loads(b))
for p in ("/server.py", "/.env", "/features.py", "/requirements.txt", "/data/products.json", "/.git/config"):
    check(f"private file refused: {p}", req(p)[0] == 404)
c, b = req("/add", {"line": "zz", "action": "delete"}); check("delete line without PIN refused", c == 403)
c, b = req("/add", {"line": "zz", "pin": "000000", "entry": {"date": "x", "time": "Init", "material": "-", "count": 0, "diff": 0, "line": "zz"}})
check("create line with PIN works", c == 200)
c, b = req("/add", {"line": "1", "entry": {"date": "x", "time": "10:00 am", "material": "Sample Oatmeal Apple (900000002)", "count": 2300, "diff": 390, "line": "1"}})
check("hourly entry saves", c == 200 and any(e.get("count") == 2300 for e in json.loads(req("/log.json")[1])))
c, b = req("/add", {"line": "zz", "action": "delete", "pin": "000000"}); check("delete line with PIN works", c == 200)
c, b = req("/add", {"line": "1", "action": "endrun"}); check("end of run works", c == 200 and json.loads(b).get("last_run"))
c, b = req("/suggestions", {"suggestion": "smoke test", "user": "smoke"}); check("suggestion saves", c == 200)
check("suggestion written to the sample folder, not the real one",
      "smoke test" in open(os.path.join(os.environ["TMP"], "suggestions.txt")).read())
c, b = req("/api/photo/save", {"line": "3", "sku": "900000001", "count": 10, "plan": "start"}); check("new line via photo needs the PIN", c == 403)
print("\nSMOKE " + ("FAILED: " + ", ".join(fails) if fails else "OK"))
sys.exit(1 if fails else 0)
PYEOF
