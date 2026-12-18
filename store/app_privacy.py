"""Answers App Privacy for Accessible Town Simulator: "No, we do not collect data
from this app", then publishes it. The same calls Apple's own tools use; the
website does the same thing. Run by the "Submit to App Review" workflow (privacy).
"""
import os, sys, time
import jwt, requests

BUNDLE = os.environ.get("BUNDLE", "com.accessible.townsimulator")
BASES = ["https://api.appstoreconnect.apple.com/v1", "https://appstoreconnect.apple.com/iris/v1"]


def private_key():
    key = os.environ["APP_STORE_CONNECT_PRIVATE_KEY"].strip()
    if key.startswith("@file:"):
        key = open(os.path.expanduser(key[6:])).read()
    return key.strip()


def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["APP_STORE_CONNECT_ISSUER_ID"], "iat": now, "exp": now + 1000,
                       "aud": "appstoreconnect-v1"}, private_key(), algorithm="ES256",
                      headers={"kid": os.environ["APP_STORE_CONNECT_KEY_IDENTIFIER"], "typ": "JWT"})


S = requests.Session()
S.headers["Authorization"] = "Bearer " + token()


def call(method, base, path, **kw):
    r = S.request(method, base + path, timeout=60, **kw)
    print(f"{method} {base.split('//')[1].split('/')[0]}{path} -> {r.status_code}")
    if r.status_code >= 400:
        print("   ", r.text[:500].replace("\n", " "))
        return None
    return r.json() if r.content else {}


app = next(a["id"] for a in call("GET", BASES[0], "/apps", params={"filter[bundleId]": BUNDLE})["data"]
           if a["attributes"]["bundleId"] == BUNDLE)

for base in BASES:
    usages = call("GET", base, f"/apps/{app}/dataUsages", params={"include": "category,grouping,purpose,dataProtection", "limit": 500})
    if usages is None:
        continue
    have = [u.get("relationships", {}).get("dataProtection", {}).get("data", {}) for u in usages.get("data", [])]
    print(f"Answers so far: {len(usages.get('data', []))}, {[h.get('id') for h in have]}")
    if not any(h and h.get("id") == "DATA_NOT_COLLECTED" for h in have):
        if usages.get("data"):
            sys.exit("There are already other App Privacy answers. Not changing them.")
        made = call("POST", base, "/appDataUsages", json={"data": {"type": "appDataUsages", "relationships": {
            "app": {"data": {"type": "apps", "id": app}},
            "dataProtection": {"data": {"type": "appDataUsageDataProtections", "id": "DATA_NOT_COLLECTED"}}}}})
        if made is None:
            continue
        print("Answered: No, we do not collect data from this app.")
    state = call("GET", base, f"/apps/{app}/dataUsagePublishState")
    if state is None:
        continue
    sid = state["data"]["id"]
    print("Published already:", state["data"]["attributes"].get("published"))
    done = call("PATCH", base, f"/appDataUsagesPublishState/{sid}", json={"data": {
        "type": "appDataUsagesPublishState", "id": sid, "attributes": {"published": True}}})
    if done is not None:
        print("App Privacy published.")
        sys.exit(0)

sys.exit("Apple didn't accept these calls with the API key. App Privacy has to be done on the website.")
