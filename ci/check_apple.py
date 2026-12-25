"""Prüft vor dem Hochladen, ob Apple den Schlüssel annimmt und die App kennt.

Gibt nur Ja/Nein-Aussagen aus, keine Schlüssel und keine Namen anderer Apps.
Aufruf: python3 ci/check_apple.py <Pfad zur .p8> <Bundle-ID>
"""
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import jwt  # PyJWT

key_path, bundle_id = sys.argv[1], sys.argv[2]
token = jwt.encode(
    {"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": int(time.time()), "exp": int(time.time()) + 600,
     "aud": "appstoreconnect-v1"},
    open(key_path).read(), algorithm="ES256",
    headers={"kid": os.environ["ASC_KEY_ID"].strip(), "typ": "JWT"})


def get(path, params):
    url = "https://api.appstoreconnect.apple.com" + path + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"Authorization": "Bearer " + token})
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status, json.load(resp)
    except urllib.error.HTTPError as err:
        try:
            body = json.load(err)
        except ValueError:
            body = {}
        return err.code, body


def reason(body):
    errors = body.get("errors") or [{}]
    return (errors[0].get("code") or "") + " " + (errors[0].get("title") or "")


status, body = get("/v1/apps", {"filter[bundleId]": bundle_id, "limit": 1})
if status == 401:
    print(f"::error::Apple lehnt den Schlüssel ab (401 {reason(body)}). ASC_KEY_ID, ASC_ISSUER_ID und ASC_KEY_P8 passen nicht zusammen oder der Schlüssel wurde widerrufen.")
    sys.exit(1)
if status == 403:
    print(f"::error::Der Schlüssel hat zu wenig Rechte (403 {reason(body)}). Er braucht die Rolle App Manager oder Admin, oder es sind neue Vereinbarungen bei Apple zu bestätigen.")
    sys.exit(1)
if status != 200:
    print(f"::error::Unerwartete Antwort von Apple: {status} {reason(body)}")
    sys.exit(1)
print("Apple nimmt den Schlüssel an.")

if not body.get("data"):
    s2, b2 = get("/v1/bundleIds", {"filter[identifier]": bundle_id, "limit": 5})
    registered = s2 == 200 and any(x["attributes"]["identifier"] == bundle_id for x in b2.get("data", []))
    s3, b3 = get("/v1/apps", {"limit": 1})
    visible = s3 == 200 and bool(b3.get("data"))
    print(f"::error::In App Store Connect gibt es für diesen Schlüssel keine App mit der Bundle-ID {bundle_id}. "
          f"Bundle-ID registriert: {'ja' if registered else 'nein'}. "
          f"Schlüssel sieht überhaupt Apps in diesem Konto: {'ja' if visible else 'nein'}.")
    sys.exit(1)
print(f"App mit der Bundle-ID {bundle_id} gefunden.")
