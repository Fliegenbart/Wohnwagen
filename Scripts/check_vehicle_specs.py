"""Validate the offline catalog. Use --write to refresh the model-by-model report."""
from collections import defaultdict
import argparse
import json
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / "CamperReady/Resources"
REPORT = ROOT / "Docs/Datenabdeckung.md"
WEIGHTS = {"gross", "running"}
TANKS = {"fresh", "grey"}
FIELDS = WEIGHTS | TANKS


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def validate(models, data):
    sources = data["sources"]
    groups = defaultdict(list)
    identities = set()
    for rec in data["records"]:
        key = rec["model"]
        source = sources[rec["source"]]
        identity = (key, rec["source"], rec["variant"])
        require(identity not in identities and rec["variant"].strip(), f"Duplicate or empty variant {identity}")
        identities.add(identity)
        require(key in models and source["brand"] == models[key]["brand"], f"Unexpected model {identity}")
        require(models[key].get("kind"), f"Ambiguous base vehicle {identity}")
        url = urlparse(source["url"])
        require(url.scheme == "https" and url.netloc and source["market"] and
                isinstance(source["year"], int) and 1900 <= source["year"] <= 2100, f"Bad source {identity}")
        require(0 < rec["page"] <= rec.get("lastPage", rec["page"]), f"Bad PDF range {identity}")
        values = FIELDS.intersection(rec)
        require(values and rec.keys() <= FIELDS | {"model", "source", "page", "lastPage", "variant",
                                                 "withBoilerL", "minimumKg"}, f"Unexpected fields {identity}")
        for field in values | ({"withBoilerL", "minimumKg"} & rec.keys()):
            require(type(rec[field]) in (int, float) and rec[field] > 0, f"Bad value {identity} {field}")
        require(not ("withBoilerL" in rec and "fresh" in rec), f"Combined water figure {identity}")
        require(not ("minimumKg" in rec and "running" in rec), f"Conflicting mass types {identity}")
        for mass in ("running", "minimumKg"):
            if mass in rec:
                require(rec[mass] < rec["gross"], f"Invalid masses {identity}")
        groups[key].append(rec)
    require(set(sources) == {s for _, s, _ in identities}, "Unused source")
    return groups


def report(models, groups, sources):
    def covered(fields, records):
        return any(fields <= rec.keys() for rec in records)

    def count(fields):
        return sum(covered(fields, records) for records in groups.values())

    full = count(FIELDS)
    total = sum(len(records) for records in groups.values())
    ambiguous = sum(not model.get("kind") for model in models.values())
    summary = (f"{len(models)} Katalogeinträge, davon {len(groups)} mit technischen Daten. "
               f"{full} enthalten für mindestens eine Variante alle vier Werte. "
               f"{len(groups)-full} haben Teilangaben und {len(models)-len(groups)} sind offen.")
    lines = ["# Datenabdeckung", "", summary, "",
             f"Unter den {total} Einträgen mit Modelljahr und Variante sind "
             f"{sum(FIELDS <= r.keys() for rows in groups.values() for r in rows)} vollständig. "
             f"Beide Gewichte liegen für {count(WEIGHTS)} Modellbezeichnungen vor, "
             f"beide Tankgrößen für {count(TANKS)}. "
             f"{ambiguous} Katalogeinträge haben keine eindeutige Fahrzeugart.", "",
             "Jede Spalte erfordert einen gemeinsamen Datensatz. Die Spalten Gewichte und Tanks können "
             "sich auf verschiedene Varianten beziehen. Nur die letzte Spalte bestätigt alle vier Werte "
             "für dieselbe Variante. Jahreszahlen sind Modelljahre, keine durchgängigen Zeiträume.", "",
             "Gewichte umfassen zulässige Gesamtmasse und Masse in fahrbereitem Zustand. Tanks umfassen "
             "Frischwasser und Grauwasser. Mindestleergewicht und Vorrat inklusive Boiler zählen nicht mit. "
             "Offen bedeutet, dass die App keine passenden Werte vorschlägt.", "",
             "Erzeugt mit `python3 Scripts/check_vehicle_specs.py --write`. "
             "[Quellen und Hinweise](Camper-Katalog.md) · [Einzelwerte](../CamperReady/Resources/VehicleSpecs.json)", "",
             "| Modell | Modelljahre | Varianten | Gewichte | Tanks | Alle vier |",
             "| --- | --- | ---: | --- | --- | --- |"]
    for key in sorted(models, key=str.casefold):
        rows = groups.get(key, [])
        years = ", ".join(sorted({str(sources[row["source"]]["year"]) for row in rows})) or "offen"
        marks = ["ja" if covered(fields, rows) else "–" for fields in (WEIGHTS, TANKS, FIELDS)]
        lines.append(f"| {key} | {years} | {len(rows)} | " + " | ".join(marks) + " |")
    print(summary)
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    catalog = json.loads((RESOURCES / "CamperModels.json").read_text())
    models = {entry["brand"] + " " + entry["model"]: entry for entry in catalog}
    require(len(models) == len(catalog), "Duplicate model")
    data = json.loads((RESOURCES / "VehicleSpecs.json").read_text())
    result = report(models, validate(models, data), data["sources"])
    if parser.parse_args().write:
        REPORT.write_text(result)
    else:
        require(REPORT.read_text() == result, "Run python3 Scripts/check_vehicle_specs.py --write")
