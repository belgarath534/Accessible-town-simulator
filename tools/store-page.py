"""Fills in Accessible Town Simulator's App Store page (com.accessible.townsimulator)
from store/: subtitle, description, keywords, promotional text, the category
(Games: Simulation and Strategy), the age rating answers, content rights, the
price (free), and the App Review details. Support, marketing and privacy
policy links, the copyright and the App Review contact are copied from
Dungeon Descent's page (com.dungeon.descent), the same developer.
Safe to run again. Run by the "App Store page" workflow.

Needs ASC_KEY_PATH, GOOD_KEY_ID and ASC_ISSUER_ID (from check_asc_key.rb).
No demo account: the game has no sign-in.

What Apple doesn't allow from a tool: making the app ("New App") and the App
Privacy answers. Those are done on the website.
"""
import os, sys, time
import jwt, requests

API = "https://api.appstoreconnect.apple.com/v1"
CHAT = "com.accessible.townsimulator"
GAME = "com.dungeon.descent"
HERE = os.path.join(os.path.dirname(__file__), "..", "store")


def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 1000,
                       "aud": "appstoreconnect-v1"}, open(os.environ["ASC_KEY_PATH"]).read(), algorithm="ES256",
                      headers={"kid": os.environ["GOOD_KEY_ID"].strip(), "typ": "JWT"})


S = requests.Session()
S.headers["Authorization"] = "Bearer " + token()
problems = []


def call(method, path, ok404=False, **kw):
    r = S.request(method, path if path.startswith("http") else API + path, timeout=60, **kw)
    if ok404 and r.status_code == 404:
        return None
    if r.status_code >= 300:
        msg = f"{method} {path.split('?')[0]} -> {r.status_code}: {r.text[:600]}"
        print("  ⚠ " + msg)
        problems.append(msg)
        return None
    return r.json() if r.text else {}


def text(name):
    return open(os.path.join(HERE, name)).read().strip()


def app_for(bundle):
    d = call("GET", "/apps", params={"filter[bundleId]": bundle})
    return next((a for a in (d or {}).get("data", []) if a["attributes"]["bundleId"] == bundle), None)


chat, game = app_for(CHAT), app_for(GAME)
if not chat:
    sys.exit("Accessible Town Simulator isn't in App Store Connect yet.")
print("Town app:", chat["attributes"]["name"], chat["id"])

# Languages with a folder in store/ (en-US first). Each gets its own subtitle, description and so on.
LOCALES = ["en-US"] + sorted(d for d in os.listdir(HERE) if os.path.isdir(os.path.join(HERE, d)) and d != "en-US"
                              and os.path.exists(os.path.join(HERE, d, "description.txt")))
print("Languages:", ", ".join(LOCALES))

# 0. The version in project.yml: make it on App Store Connect if it isn't there yet.
WANT = None
for line in open(os.path.join(HERE, "..", "project.yml")):
    if "MARKETING_VERSION" in line:
        WANT = line.split(":", 1)[1].strip().strip('"')
existing = call("GET", f"/apps/{chat['id']}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 10})["data"]
if WANT and not any(v["attributes"]["versionString"] == WANT for v in existing):
    made = call("POST", "/appStoreVersions", json={"data": {"type": "appStoreVersions",
                "attributes": {"platform": "IOS", "versionString": WANT, "releaseType": "AFTER_APPROVAL"},
                "relationships": {"app": {"data": {"type": "apps", "id": chat["id"]}}}}})
    print("Made version", WANT if made else f"{WANT}: refused")


def optional(path):
    full = os.path.join(HERE, path)
    return open(full).read().strip() if os.path.exists(full) else None

# 1. App information: category, subtitle, privacy policy link, content rights.
info = call("GET", f"/apps/{chat['id']}/appInfos")["data"]
info = next((i for i in info if i["attributes"].get("appStoreState") != "READY_FOR_SALE"), info[0])
call("PATCH", f"/appInfos/{info['id']}", json={"data": {"type": "appInfos", "id": info["id"], "relationships": {
    "primaryCategory": {"data": {"type": "appCategories", "id": "GAMES"}},
    "primarySubcategoryOne": {"data": {"type": "appCategories", "id": "GAMES_SIMULATION"}},
    "primarySubcategoryTwo": {"data": {"type": "appCategories", "id": "GAMES_STRATEGY"}},
    "secondaryCategory": {"data": {"type": "appCategories", "id": "ENTERTAINMENT"}}}}})
print("Category: Games (Simulation, Strategy), and Entertainment")

game_privacy = None
if game:
    for gi in call("GET", f"/apps/{game['id']}/appInfos")["data"]:
        for loc in call("GET", f"/appInfos/{gi['id']}/appInfoLocalizations")["data"]:
            if loc["attributes"]["locale"] == "en-US" and loc["attributes"].get("privacyPolicyUrl"):
                game_privacy = loc["attributes"]["privacyPolicyUrl"]
locs = call("GET", f"/appInfos/{info['id']}/appInfoLocalizations")["data"]
loc = next((l for l in locs if l["attributes"]["locale"] == "en-US"), None)
attrs = {"name": "Accessible Town Simulator", "subtitle": text("en-US/subtitle.txt")}
# Our own privacy policy, on the Cloudflare site (websites repo, sites/accessible-town-simulator); Dungeon Descent's if it is ever down.
OWN_PRIVACY = "https://accessible-town-simulator.leonardomachado39137.workers.dev/privacy"
try:
    own_ok = requests.get(OWN_PRIVACY, timeout=30).status_code == 200
except requests.RequestException:
    own_ok = False
if own_ok:
    attrs["privacyPolicyUrl"] = OWN_PRIVACY
elif game_privacy:
    attrs["privacyPolicyUrl"] = game_privacy
    print("  (our privacy page isn't online yet: turn on GitHub Pages for docs/ to use it)")
if loc:
    call("PATCH", f"/appInfoLocalizations/{loc['id']}", json={"data": {"type": "appInfoLocalizations", "id": loc["id"], "attributes": attrs}})
print("Name, subtitle and privacy policy link:", attrs)
for locale in LOCALES[1:]:
    la = {**attrs, "subtitle": text(f"{locale}/subtitle.txt")}
    other = next((l for l in locs if l["attributes"]["locale"] == locale), None)
    if other:
        call("PATCH", f"/appInfoLocalizations/{other['id']}", json={"data": {"type": "appInfoLocalizations", "id": other["id"], "attributes": la}})
    else:
        call("POST", "/appInfoLocalizations", json={"data": {"type": "appInfoLocalizations", "attributes": {"locale": locale, **la},
             "relationships": {"appInfo": {"data": {"type": "appInfos", "id": info["id"]}}}}})
    print(f"  {locale}: name, subtitle, privacy policy link")

call("PATCH", f"/apps/{chat['id']}", json={"data": {"type": "apps", "id": chat["id"],
     "attributes": {"contentRightsDeclaration": "USES_THIRD_PARTY_CONTENT"}}})
print("Content rights: uses third-party content (licensed music and sounds, credited in the app)")

# 2. Age rating. A gentle town game: friendly dating, no violence, no chat,
# nothing made by other players. Answered one at a time, so a question Apple has renamed or
# removed only skips itself.
age = call("GET", f"/appInfos/{info['id']}/ageRatingDeclaration")
if age:
    aid = age["data"]["id"]
    answers = {
        "alcoholTobaccoOrDrugUseOrReferences": "NONE", "contests": "NONE", "gamblingSimulated": "NONE",
        "horrorOrFearThemes": "NONE", "matureOrSuggestiveThemes": "NONE", "medicalOrTreatmentInformation": "NONE",
        "profanityOrCrudeHumor": "NONE", "sexualContentGraphicAndNudity": "NONE", "sexualContentOrNudity": "NONE",
        "violenceCartoonOrFantasy": "NONE", "violenceRealistic": "NONE",
        "violenceRealisticProlongedGraphicOrSadistic": "NONE", "gunsOrOtherWeapons": "NONE",
        "healthOrWellnessTopics": False, "gambling": False, "lootBox": False, "unrestrictedWebAccess": False,
        "messagingAndChat": False, "userGeneratedContent": False, "socialMedia": False, "advertising": False,
        "parentalControls": False, "ageAssurance": False,
    }
    # Every question the game's form has (Apple keeps adding some, like
    # dating): the same "none" / "no" unless set above.
    if game:
        for gi in call("GET", f"/apps/{game['id']}/appInfos")["data"][:1]:
            g = call("GET", f"/appInfos/{gi['id']}/ageRatingDeclaration")
            for k, v in ((g or {}).get("data", {}).get("attributes") or {}).items():
                if k in answers or "Override" in k or "AgeBand" in k:
                    continue
                if isinstance(v, bool):
                    answers[k] = False
                elif isinstance(v, str) and v in ("NONE", "INFREQUENT_OR_MILD", "FREQUENT_OR_INTENSE", "INFREQUENT", "FREQUENT"):
                    answers[k] = "NONE"
    print("Age rating questions:", ", ".join(f"{k}={v}" for k, v in sorted(answers.items())))
    # All at once (Apple wants the whole questionnaire); any question it
    # names as unknown or invalid is dropped and the rest sent again.
    for attempt in range(6):
        r = S.patch(API + f"/ageRatingDeclarations/{aid}", timeout=60, json={"data": {
            "type": "ageRatingDeclarations", "id": aid, "attributes": answers}})
        if r.ok:
            print(f"Age rating: {len(answers)} answers set, all none or no")
            break
        errs = r.json().get("errors", []) if r.text else []
        print(f"  age rating try {attempt + 1}: {r.status_code}")
        for er in errs:
            print("   ", er.get("code"), "|", er.get("detail", "")[:300], "|", (er.get("source") or {}).get("pointer"))
        named = {(er.get("source") or {}).get("pointer", "").rsplit("/", 1)[-1]: er.get("code", "") for er in errs}
        missing = [k for k, c in named.items() if "REQUIRED" in c and k and k not in answers]
        for k in missing:  # a question Apple added: "no"
            answers[k] = False
        bad = {k for k, c in named.items() if "REQUIRED" not in c} & set(answers)
        if not bad and not missing:
            problems.append("age rating: " + r.text[:600])
            break
        for k in bad:
            answers.pop(k)

# 3. Price: free, everywhere.
pts = call("GET", f"/apps/{chat['id']}/appPricePoints", params={"filter[territory]": "USA", "limit": 200})
free = next((p for p in (pts or {}).get("data", []) if float(p["attributes"].get("customerPrice") or 1) == 0), None)
if free:
    if True:
        call("POST", "/appPriceSchedules", json={
            "data": {"type": "appPriceSchedules", "relationships": {
                "app": {"data": {"type": "apps", "id": chat["id"]}},
                "baseTerritory": {"data": {"type": "territories", "id": "USA"}},
                "manualPrices": {"data": [{"type": "appPrices", "id": "${free}"}]}}},
            "included": [{"type": "appPrices", "id": "${free}", "attributes": {"startDate": None},
                          "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": free["id"]}}}}]})
        print("Price: free")

# 4. The version's store text and links.
versions = call("GET", f"/apps/{chat['id']}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 5})["data"]
ver = next((v for v in versions if v["attributes"].get("appStoreState") in
            ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", None)), None)
if not ver:
    print("No editable version (it's in review or live): store text left as it is.")
else:
    print("Version", ver["attributes"]["versionString"], ver["attributes"].get("appStoreState"))
    links, gv = {}, []
    if game:
        gv = call("GET", f"/apps/{game['id']}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 1})["data"]
        if gv:
            for gl in call("GET", f"/appStoreVersions/{gv[0]['id']}/appStoreVersionLocalizations")["data"]:
                if gl["attributes"]["locale"] == "en-US":
                    links = {k: gl["attributes"][k] for k in ("supportUrl", "marketingUrl") if gl["attributes"].get(k)}
    if own_ok:
        links = {"supportUrl": "https://accessible-town-simulator.leonardomachado39137.workers.dev/support",
                 "marketingUrl": "https://accessible-town-simulator.leonardomachado39137.workers.dev/"}
    all_vl = call("GET", f"/appStoreVersions/{ver['id']}/appStoreVersionLocalizations")["data"]
    first_version = len(versions) <= 1
    for locale in LOCALES:
        store = {"description": text(f"{locale}/description.txt"), "keywords": text(f"{locale}/keywords.txt"),
                 "promotionalText": text(f"{locale}/promotional_text.txt"), **links}
        news = optional(f"{locale}/whats_new.txt")
        if news and not first_version:
            store["whatsNew"] = news
        vl = next((l for l in all_vl if l["attributes"]["locale"] == locale), None)
        if vl:
            call("PATCH", f"/appStoreVersionLocalizations/{vl['id']}", json={"data": {
                "type": "appStoreVersionLocalizations", "id": vl["id"], "attributes": store}})
        else:
            call("POST", "/appStoreVersionLocalizations", json={"data": {"type": "appStoreVersionLocalizations",
                 "attributes": {"locale": locale, **store},
                 "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver["id"]}}}}})
        print(f"  {locale}: description, keywords, promotional text" + (", what's new" if "whatsNew" in store else ""))
    print("Description, keywords, promotional text" + (", " + ", ".join(links) if links else ""))
    cr = call("GET", f"/apps/{game['id']}/appStoreVersions", params={"limit": 1}) if game else None
    if cr and cr["data"] and cr["data"][0]["attributes"].get("copyright"):
        call("PATCH", f"/appStoreVersions/{ver['id']}", json={"data": {"type": "appStoreVersions", "id": ver["id"],
             "attributes": {"copyright": cr["data"][0]["attributes"]["copyright"]}}})
        print("Copyright:", cr["data"][0]["attributes"]["copyright"])

    # 5. App Review details: the game's contact, our notes, the demo account.
    contact = {}
    if game and gv:
        g = call("GET", f"/appStoreVersions/{gv[0]['id']}/appStoreReviewDetail", ok404=True)
        if g and g.get("data"):
            contact = {k: g["data"]["attributes"][k] for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")
                       if g["data"]["attributes"].get(k)}
    review = {**contact, "notes": text("review_notes.txt"), "demoAccountRequired": False}
    d = call("GET", f"/appStoreVersions/{ver['id']}/appStoreReviewDetail", ok404=True)
    if d and d.get("data"):
        call("PATCH", f"/appStoreReviewDetails/{d['data']['id']}", json={"data": {
            "type": "appStoreReviewDetails", "id": d["data"]["id"], "attributes": review}})
    else:
        call("POST", "/appStoreReviewDetails", json={"data": {"type": "appStoreReviewDetails", "attributes": review,
             "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver["id"]}}}}})
    print("App Review details:", ", ".join(k for k in review if k != "demoAccountPassword"))

print()
print("Still by hand on the website: App Privacy (Apple has no API for it; answer: Data Not Collected), and screenshots.")
if problems:
    print(f"{len(problems)} thing(s) Apple refused (above).")
    sys.exit(1)
