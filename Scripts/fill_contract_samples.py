"""Generate fictional, unsigned scanner fixtures from the pinned public forms (PyMuPDF 1.24.14)."""
import hashlib
from pathlib import Path

import fitz

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / ".build/contracts"
OUT = BASE / "filled"
OUT.mkdir(exist_ok=True)
SCALE = 0.88  # Coordinates in the reference renders of these specific editions.
hashes = dict(line.split("\t")[:2] for line in (ROOT / "Docs/Vertragstest.tsv").read_text().splitlines())


def template(name):
    data = (BASE / (name + ".pdf")).read_bytes()
    if hashlib.sha256(data).hexdigest() != hashes[name]:
        raise ValueError(f"{name}: edition changed, check positions first")
    return fitz.open(stream=data, filetype="pdf")


def put(page, x, y, value, size=9):
    page.insert_text((x / SCALE, y / SCALE), value, fontsize=size / SCALE,
                     fontname="helv", color=(0.03, 0.15, 0.45))


def clear(page, *boxes):
    for box in boxes:
        page.add_redact_annot(fitz.Rect(*(v / SCALE for v in box)), fill=(1, 1, 1))
    page.apply_redactions(images=0, graphics=0)


def finish(doc, name):
    for page in doc:
        page.insert_text((page.rect.width - 130, 10), "TEST / FIKTIV / FICTION / FICTIEF", fontsize=7, color=(0.74, 0.15, 0.12))
    doc.save(OUT / f"{name}-{batch}.pdf", garbage=4, deflate=True)
    doc.close()


for batch in ("A", "B"):
    a = batch == "A"
    first, last = ("Mira", "Musterwald") if a else ("Noah", "Testmeer")
    name = f"{first} {last}"
    start, end = ("03.07.2027", "10.07.2027") if a else ("28.08.2027", "04.09.2027")
    pickup, drop = ("15:45", "09:15") if a else ("14:25", "10:05")
    station = "Testhafen 17, Kiel" if a else "Musterkai 6, Bremen"
    phone = "+49 0000 123456" if a else "+49 0000 987654"
    doc = template("paul")
    p = doc[0]
    put(p, 131, 178, "Camper Demo 600")
    put(p, 131, 363, name)
    put(p, 131, 394, "00000 Teststadt")
    put(p, 131, 409, "0000 112233")
    put(p, 267, 535, "7")
    put(p, 334, 535, "134,00")
    put(p, 418, 535, "938,00")
    put(p, 215, 550, "1680 km" if a else "2240 km")
    p = doc[1]
    clear(p, (406, 426, 424, 438), (145, 478, 161, 488), (237, 491, 254, 501))
    put(p, 406, 436, "1.350,00" if a else "925,00", 10)
    put(p, 145, 486, "750", 8)
    put(p, 237, 499, "350", 8)
    for y, day, time in [(258, start, pickup), (277, end, drop)]:
        put(p, 263, y, day)
        put(p, 370, y, time)
    put(p, 130, 570, "Rückgabeort: " + station)
    put(p, 130, 583, "Höhe: 3,04 m   Breite: 2,32 m   Länge: 6,98 m" if a else
        "Höhe: 2,86 m   Breite: 2,09 m   Länge: 5,99 m")
    finish(doc, "paul")

    doc = template("camper")
    p = doc[0]
    put(p, 156, 205, "DE-TEST-8462")
    put(p, 195, 464, name)
    put(p, 195, 487, "Musterweg 3, 00000 Teststadt")
    put(p, 195, 510, "test@example.invalid")
    put(p, 195, 530, "01.03.1980")
    put(p, 196, 620, start)
    put(p, 339, 620, pickup)
    put(p, 196, 643, end.replace(".", "/"))
    put(p, 339, 643, "11:35" if a else "08:40")
    finish(doc, "camper")

    doc = template("pervenio")
    p = doc[0]
    put(p, 132, 147, "AT-TEST-309")
    put(p, 132, 162, "Camper Demo 680")
    put(p, 150, 333, name)
    put(p, 150, 379, "0000 111222")
    put(p, 150, 393, "18.05.1982")
    put(p, 150, 456, "test@example.invalid")
    put(p, 131, 543, "Pannenhilfe: " + phone)
    put(p, 263, 595, start)
    put(p, 370, 595, pickup)
    put(p, 263, 614, end)
    put(p, 370, 614, "10:20" if a else "09:55")
    finish(doc, "pervenio")

    doc = template("nova")
    p = doc[0]
    for x, y, value in [(434, 60, "TEST-307"), (136, 116, last), (136, 129, first),
                        (136, 165, "02.04.1981"), (136, 178, "test@example.invalid"),
                        (284, 263, "1960"), (184, 340, start), (285, 340, "16:00"),
                        (184, 353, end), (285, 353, drop), (441, 300, "Demo 600"),
                        (440, 325, "2,95 m"), (92, 782, "Rückgabeort: " + station)]:
        put(p, x, y, value, 8)
    finish(doc, "nova")

    doc = template("campercar")
    p = doc[0]
    clear(p, (270, 467, 325, 479), (377, 467, 419, 479))
    put(p, 182, 234, name)
    put(p, 182, 269, "0000 555123")
    put(p, 271, 477, "04-07" if a else "29-08")
    put(p, 379, 477, "10-07" if a else "04-09")
    put(p, 389, 534, "965")
    put(p, 383, 557, "1750" if a else "1480")
    put(p, 388, 594, "175")
    finish(doc, "campercar")

    doc = template("dream")
    p = doc[0]
    clear(p, (357, 129, 421, 140), (357, 152, 421, 163))
    put(p, 358, 138, start.replace(".", "-"))
    put(p, 358, 161, end.replace(".", "-"))
    put(p, 102, 228, name, 8)
    put(p, 102, 268, "0000 123456", 8)
    put(p, 102, 282, "test@example.invalid", 8)
    put(p, 360, 214, "960")
    put(p, 292, 603, "Pechhulp: " + phone)
    finish(doc, "dream")

    doc = template("meca")
    p = doc[0]
    for x, y, value in [(203, 246, last), (203, 258, first), (203, 281, "0000 Ville-Test"),
                        (203, 313, "3"), (203, 342, "0000 222333"), (206, 368, "38741"),
                        (206, 380, "1320"), (295, 445, "7 jours"), (295, 458, start),
                        (295, 470, "1540" if a else "2030"), (295, 484, "France"),
                        (295, 497, end), (384, 567, "1320"), (384, 584, "80"),
                        (384, 601, "1500"), (384, 617, "2900")]:
        put(p, x, y, value)
    finish(doc, "meca")

    doc = template("passion")
    p = doc[0]
    put(p, 54, 337, first)
    put(p, 252, 337, last)
    put(p, 129, 433, "test@example.invalid")
    p = doc[1]
    put(p, 110, 236, "Demo 610")
    clear(p, (123, 338, 202, 342))
    put(p, 125, 341, "47360")
    p = doc[2]
    clear(p, (98, 125, 275, 136), (286, 125, 390, 136), (98, 142, 275, 153), (286, 142, 390, 153),
          (90, 210, 153, 214), (90, 251, 153, 254), (50, 391, 469, 402), (50, 490, 469, 501))
    for x, y, value in [(104, 134, start.replace(".", "/")), (292, 134, pickup),
                        (104, 151, end.replace(".", "/")), (292, 151, drop),
                        (98, 214, "210" if a else "280"), (99, 255, "1470" if a else "1960"),
                        (54, 400, "8 rue du Test, Lyon"),
                        (54, 499, "12 rue Exemple, Nantes" if a else "5 quai Fictif, Lille")]:
        put(p, x, y, value, 10)
    p = doc[8]
    clear(p, (407, 65, 460, 78))
    put(p, 410, 76, "1250" if a else "870", 10)
    finish(doc, "passion")
