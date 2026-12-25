"""Schreibt den API-Schlüssel aus ASC_KEY_P8 als saubere .p8-Datei.

Repariert typische Kopierfehler (fehlende BEGIN/END-Zeile, verlorene Umbrüche,
Leerzeichen). Gibt nie Inhalte des Schlüssels aus, nur was daran nicht stimmt.
"""
import base64
import os
import re
import subprocess
import sys


def fail(msg):
    print(f"::error::ASC_KEY_P8: {msg}")
    sys.exit(1)


raw = os.environ.get("ASC_KEY_P8", "").replace("\\n", "\n")
if raw.lstrip().startswith("{\\rtf"):
    fail("Das ist eine formatierte Textdatei (RTF), nicht der Inhalt der .p8-Datei.")

# Kopf- und Fußzeile entfernen, egal wie viele Striche oder Umbrüche übrig sind
body = re.sub(r"[-\u2010-\u2015\s]*(BEGIN|END)\s+PRIVATE\s+KEY[-\u2010-\u2015\s]*", "", raw)
body = re.sub(r"[\s\u00a0\u200b\ufeff]+", "", body)

if len(body) < 100:
    fail(f"Der Wert ist zu kurz ({len(body)} Zeichen, erwartet etwa 200). "
         "Vermutlich steht hier die Schlüssel-ID, der Dateiname oder nur ein Teil des Textes.")
if not re.fullmatch(r"[A-Za-z0-9+/]+=*", body):
    fail("Der Wert enthält Zeichen, die nicht in eine .p8-Datei gehören.")
try:
    der = base64.b64decode(body + "=" * (-len(body) % 4), validate=True)
except ValueError:
    fail("Der Text ist unvollständig kopiert.")

b64 = base64.b64encode(der).decode()
pem = "\n".join(["-----BEGIN PRIVATE KEY-----",
                 *[b64[i:i + 64] for i in range(0, len(b64), 64)],
                 "-----END PRIVATE KEY-----", ""])
fd = os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
with os.fdopen(fd, "w") as f:
    f.write(pem)

check = subprocess.run(["openssl", "pkey", "-in", sys.argv[1], "-noout"], capture_output=True)
if check.returncode != 0:
    os.remove(sys.argv[1])
    fail(f"Der Text ist beschädigt oder unvollständig ({len(body)} Zeichen, erwartet etwa 200).")
print("Schlüssel ist gültig.")
