#!/usr/bin/env python3
"""App Store signing without a registered device.

setup:   makes sure both bundle IDs exist with HealthKit, creates an Apple
         Distribution certificate and an App Store profile for each bundle ID,
         puts the certificate in a temporary keychain and installs the profiles.
cleanup: deletes the certificate and profiles this run made (App Store builds
         that were already uploaded are not affected).
"""
import base64, json, os, sys, time, pathlib, urllib.request, urllib.error
import jwt
from cryptography import x509
from cryptography.x509.oid import NameOID
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives.serialization import pkcs12

API = "https://api.appstoreconnect.apple.com/v1"
TMP = pathlib.Path(os.environ.get("RUNNER_TEMP", "/tmp"))
IDS_FILE = TMP / "asc_ids.json"
BUNDLES = {"app": "com.kangparwinder03.gymweek",
           "watch": "com.kangparwinder03.gymweek.watchkitapp"}
NAMES = {"app": "Gym Week", "watch": "Gym Week Watch"}
PREFIX = "GymWeek CI"


def token():
    key = open(os.environ["ASC_KEY_PATH"]).read()
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ISSUER_ID"], "iat": now, "exp": now + 1000,
                       "aud": "appstoreconnect-v1"}, key, algorithm="ES256",
                      headers={"kid": os.environ["KEY_ID"], "typ": "JWT"})


def call(method, path, body=None):
    url = path if path.startswith("http") else API + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers={
        "Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        msg = e.read().decode(errors="replace")
        print(f"!! {method} {path} -> HTTP {e.code}\n{msg}", file=sys.stderr)
        raise SystemExit(1)


def bundle_id(identifier, name):
    res = call("GET", f"/bundleIds?filter[identifier]={identifier}&limit=200")
    for b in res["data"]:
        if b["attributes"]["identifier"] == identifier:
            return b["id"]
    print(f"Registering bundle ID {identifier}")
    res = call("POST", "/bundleIds", {"data": {"type": "bundleIds", "attributes": {
        "identifier": identifier, "name": name, "platform": "IOS"}}})
    return res["data"]["id"]


def ensure_healthkit(bid):
    caps = call("GET", f"/bundleIds/{bid}/bundleIdCapabilities")
    if any(c["attributes"]["capabilityType"] == "HEALTHKIT" for c in caps["data"]):
        return
    print("Turning on HealthKit for", bid)
    call("POST", "/bundleIdCapabilities", {"data": {"type": "bundleIdCapabilities",
         "attributes": {"capabilityType": "HEALTHKIT"},
         "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bid}}}}})


def remove_leftovers():
    res = call("GET", "/profiles?limit=200")
    for p in res["data"]:
        if p["attributes"]["name"].startswith(PREFIX):
            print("Removing old profile", p["attributes"]["name"])
            call("DELETE", f"/profiles/{p['id']}")


def setup():
    remove_leftovers()
    ids = {"profiles": []}
    bids = {k: bundle_id(v, NAMES[k]) for k, v in BUNDLES.items()}
    for b in bids.values():
        ensure_healthkit(b)

    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    csr = (x509.CertificateSigningRequestBuilder()
           .subject_name(x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "Gym Week CI")]))
           .sign(key, hashes.SHA256()))
    res = call("POST", "/certificates", {"data": {"type": "certificates", "attributes": {
        "csrContent": csr.public_bytes(serialization.Encoding.PEM).decode(),
        "certificateType": "DISTRIBUTION"}}})
    cert_id = res["data"]["id"]
    ids["certificate"] = cert_id
    IDS_FILE.write_text(json.dumps(ids))
    cert = x509.load_der_x509_certificate(base64.b64decode(res["data"]["attributes"]["certificateContent"]))
    print("Created certificate:", cert.subject.rfc4514_string())

    pw = os.environ["P12_PASSWORD"].encode()
    enc = (serialization.PrivateFormat.PKCS12.encryption_builder()
           .kdf_rounds(50000)
           .key_cert_algorithm(pkcs12.PBES.PBESv1SHA1And3KeyTripleDESCBC)
           .hmac_hash(hashes.SHA1()).build(pw))
    (TMP / "dist.p12").write_bytes(pkcs12.serialize_key_and_certificates(
        b"Gym Week CI", key, cert, None, enc))

    dirs = [pathlib.Path.home() / "Library/MobileDevice/Provisioning Profiles",
            pathlib.Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"]
    for d in dirs:
        d.mkdir(parents=True, exist_ok=True)
    env = open(os.environ["GITHUB_ENV"], "a")
    run = os.environ.get("GITHUB_RUN_NUMBER", "0")
    for k, b in bids.items():
        name = f"{PREFIX} {k} {run}"
        res = call("POST", "/profiles", {"data": {"type": "profiles",
               "attributes": {"name": name, "profileType": "IOS_APP_STORE"},
               "relationships": {
                   "bundleId": {"data": {"type": "bundleIds", "id": b}},
                   "certificates": {"data": [{"type": "certificates", "id": cert_id}]}}}})
        ids["profiles"].append(res["data"]["id"])
        IDS_FILE.write_text(json.dumps(ids))
        content = base64.b64decode(res["data"]["attributes"]["profileContent"])
        uuid = res["data"]["attributes"]["uuid"]
        for d in dirs:
            (d / f"{uuid}.mobileprovision").write_bytes(content)
        env.write(f"{k.upper()}_PROFILE={name}\n")
        print("Installed profile", name, uuid)
    env.close()


def cleanup():
    if not IDS_FILE.exists():
        return
    ids = json.loads(IDS_FILE.read_text())
    for p in ids.get("profiles", []):
        call("DELETE", f"/profiles/{p}")
    if ids.get("certificate"):
        call("DELETE", f"/certificates/{ids['certificate']}")
    print("Removed this run's certificate and profiles")


if __name__ == "__main__":
    {"setup": setup, "cleanup": cleanup}[sys.argv[1]]()
