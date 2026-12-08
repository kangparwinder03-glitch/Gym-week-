#!/usr/bin/env python3
"""Report TestFlight status; with --fix, make sure an internal tester group
exists with access to all builds and every App Store Connect user in it."""
import json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from asc_signing import call

BUNDLE = "com.kangparwinder03.gymweek"
fix = "--fix" in sys.argv
out = []
def say(*a):
    line = " ".join(str(x) for x in a); print(line); out.append(line)

apps = call("GET", f"/apps?filter[bundleId]={BUNDLE}")["data"]
if not apps:
    say("NO APP RECORD for", BUNDLE); sys.exit(0)
app = apps[0]; aid = app["id"]
say("App:", app["attributes"]["name"], aid)

builds = call("GET", f"/builds?filter[app]={aid}&sort=-uploadedDate&limit=10&include=buildBetaDetail")
details = {d["id"]: d["attributes"] for d in builds.get("included", []) if d["type"] == "buildBetaDetails"}
for b in builds["data"]:
    a = b["attributes"]
    bd = details.get(b["relationships"]["buildBetaDetail"]["data"]["id"], {}) if b["relationships"].get("buildBetaDetail", {}).get("data") else {}
    say(f"Build {a['version']}: processing={a['processingState']} expired={a['expired']} "
        f"encryption={a.get('usesNonExemptEncryption')} internal={bd.get('internalBuildState')} external={bd.get('externalBuildState')} uploaded={a['uploadedDate']}")

groups = call("GET", f"/apps/{aid}/betaGroups")["data"]
internal = [g for g in groups if g["attributes"]["isInternalGroup"]]
for g in groups:
    ga = g["attributes"]
    testers = call("GET", f"/betaGroups/{g['id']}/betaTesters")["data"]
    say(f"Group '{ga['name']}' internal={ga['isInternalGroup']} allBuilds={ga.get('hasAccessToAllBuilds')} testers={[t['attributes'].get('email') for t in testers]}")
if not groups:
    say("No TestFlight groups yet")

if fix:
    if not internal:
        g = call("POST", "/betaGroups", {"data": {"type": "betaGroups",
            "attributes": {"name": "Me", "isInternalGroup": True, "hasAccessToAllBuilds": True},
            "relationships": {"app": {"data": {"type": "apps", "id": aid}}}}})["data"]
        say("Created internal group 'Me'"); internal = [g]
    g = internal[0]
    have = {t["attributes"].get("email", "").lower() for t in call("GET", f"/betaGroups/{g['id']}/betaTesters")["data"]}
    for u in call("GET", "/users?limit=50")["data"]:
        ua = u["attributes"]; email = ua["username"]
        if email.lower() in have: continue
        call("POST", "/betaTesters", {"data": {"type": "betaTesters",
             "attributes": {"email": email, "firstName": ua.get("firstName") or "", "lastName": ua.get("lastName") or ""},
             "relationships": {"betaGroups": {"data": [{"type": "betaGroups", "id": g["id"]}]}}}})
        say("Added tester (invite email sent):", email.split("@")[0][:3] + "…@" + email.split("@")[-1])

open(os.environ.get("RUNNER_TEMP", "/tmp") + "/status.txt", "w").write("\n".join(out) + "\n")
