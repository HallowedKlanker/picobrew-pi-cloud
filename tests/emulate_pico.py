#!/usr/bin/env python3
"""Pretends to be a Pico S/Pro talking to the server, using the same HTTP calls the real machine makes
(taken from upstream app/main/routes_pico_api.py). Usage: RECIPE_FILE=/path/to/recipe.json emulate_pico.py http://127.0.0.1:18080
Exit code 0 = every check passed."""
import json, os, sys, urllib.parse, urllib.request

base = sys.argv[1].rstrip("/")
UID = "0123456789abcdef0123456789abcdef"
fails = 0


def get(path, **params):
    q = urllib.parse.urlencode(params)
    with urllib.request.urlopen(f"{base}{path}?{q}" if q else f"{base}{path}", timeout=10) as r:
        return r.read().decode("utf-8", "replace")


def post(path, data):
    req = urllib.request.Request(base + path, data=urllib.parse.urlencode(data).encode(), method="POST")
    with urllib.request.urlopen(req, timeout=10) as r:
        return r.status


def check(name, cond, detail=""):
    global fails
    print(("PASS " if cond else "FAIL ") + name + ("" if cond else f"  -> {detail!r}"))
    fails += 0 if cond else 1


check("web UI home", "PicoBrew Server" in get("/"))
check("web UI /devices", "Machine Type" in get("/devices"))
r = get("/API/pico/register", uid=UID)
check("register -> #T#", r.strip() == "#T#", r)
r = get("/API/pico/checkFirmware", uid=UID, version="0.1.34")
check("checkFirmware current -> #F#", r.strip() == "#F#", r)
r = get("/API/pico/getActionsNeeded", uid=UID)
check("getActionsNeeded -> ##", r.strip() == "##", r)
r = get("/API/pico/getSession", uid=UID, sesType=1)
check("getSession returns token", r.strip().startswith("#") and len(r.strip()) > 4, r)

# type the machine as "Picobrew Pro/S" through the same form the web UI posts
st = post("/devices", {"machine_type": "PicoBrew", "uid": UID, "alias": "Test Pico"})
check("devices form accepted", st in (200, 302), st)
r = get("/API/pico/checkFirmware", uid=UID, version="0.0.5")
check("old firmware -> update offered (#T#)", r.strip() == "#T#", r)
fw = get("/API/pico/getFirmware", uid=UID)
check("firmware download is non-empty", len(fw) > 1000, len(fw))

# recipes: smoke_test.sh copied ONE base recipe into the Pico recipe folder BEFORE the server started
# (upstream loads the recipe folder into memory at startup; files added later need a restart or the Upload button)
rf = os.environ.get("RECIPE_FILE")
if rf:
    rec = json.load(open(rf))
    rid, name = rec.get("id"), rec.get("name")
    r = get("/API/pico/getAssociatedPaks", uid=UID)
    check("recipe appears in Pico menu list", rid in r and name in r, r[:200])
    r = get("/API/pico/getRecipe", uid=UID, rfid=rid, ibu="-1", abv="-1")
    check("getRecipe returns steps", r.startswith("#") and "preparing to brew" in r.lower(), r[:200])
else:
    print("SKIP recipe checks (RECIPE_FILE not set)")

# live brew log line like the machine sends
r = get("/API/pico/log", uid=UID, sesId="abcdef12345678", wort=70, therm=72, step="Heating", event="Heating",
        error=0, sesType=0, timeLeft=300, shutScale=0.5)
check("log accepted", r.strip() == "", r)
print("FAILURES:", fails)
sys.exit(1 if fails else 0)
