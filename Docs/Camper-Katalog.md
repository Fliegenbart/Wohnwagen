# Camper finden

In der Garage beim Anlegen oder Bearbeiten auf **Camper finden** tippen. Suche nach Marke, Modell oder einer Kombination, etwa „VW California“, „Poessl Summit 600“ oder „Hymer ML-T 580“. Alternativ unter **Modell vom Foto erkennen** ein Bild mit lesbarem Schriftzug auswählen. Auf einen Vorschlag tippen, die Angaben prüfen und das Profil speichern. Manuelle Eingabe bleibt möglich.

## Was die App übernimmt

- Marke, Modell und, soweit zugeordnet, den Fahrzeugtyp. Der vollständige Modellname dient als Vorschlag für den Namen. Ein eigener Spitzname bleibt erhalten.
- Bei Basisfahrzeugen oder uneindeutigen Typcodes bleibt der gewählte Fahrzeugtyp stehen. Bitte den Ausbau prüfen. Beim Wechsel des Modells werden unveränderte Herstellerwerte aus dem alten Profil entfernt. Eigene Messwerte und manuell eingetragene Tankgrößen bleiben erhalten. Für ein anderes Fahrzeug ein neues Profil anlegen.
- Keine Gewichtsschätzungen aus dem Modellnamen. Ausbau, Modelljahr, Auflastung und Sonderausstattung können sich unterscheiden.

## Baujahr und Variante

Nach der Auswahl eines unterstützten Modells öffnet sich die Vorschau. Später erreichst du sie unter **Basisdaten bearbeiten → Baujahr & Variante**. Das Baujahr ist optional. Wähle das Modelljahr aus deinen Unterlagen, auch wenn es vom Baujahr abweicht. Ist es nicht in der Liste, lass das Modelljahr offen. Die App verwendet keine Werte aus einem benachbarten Jahr.

1. Wähle die genaue Variante, einschließlich Fahrgestell und Motorisierung, soweit angegeben. DE, AT und CH bezeichnen Länderausgaben. EN bezeichnet den englischsprachigen Katalog. Beachte die jeweilige Ausgabe, auch bei Importen.
2. Vergleiche die Vorschläge mit der Zulassung und dem Datenblatt deines Fahrzeugs. Insbesondere bei Auflastung, Ablastung und Sonderausstattung können die Werte abweichen. Die Quellenangabe öffnet das Herstellerdokument online. Die Vorschläge selbst funktionieren offline.
3. Wähle die passenden Werte. Eigene Angaben sind beim ersten Import abgewählt und müssen zum Überschreiben ausdrücklich aktiviert werden. **Auswahl übernehmen** aktualisiert den Entwurf. Erst **Anlegen** oder **Fertig** speichert das Profil.

Die Masse in fahrbereitem Zustand ist ein Hersteller-Richtwert, der unter anderem den Fahrer und bestimmte Betriebsstoffe enthalten kann. Die App speichert ihn separat. Beim Berechnen der Zuladung würde eine unbereinigte Übernahme als Leergewicht einzelne Beiträge doppelt zählen. Die Tankwerte sind Nennkapazitäten. Der aktuelle Füllstand einer Reise bleibt unberührt.

## Technische Daten

Der [lokale Datensatz](../CamperReady/Resources/VehicleSpecs.json) umfasst 208 Einträge für 101 Modellbezeichnungen. 111 Kombinationen enthalten alle vier Werte, 95 nur beide Gewichte und zwei nur Tankgrößen. Eine fehlende Angabe bleibt offen. Stand 30. Dezember 2026. Die Auswahl der Modelle folgt den verfügbaren Herstellerdaten und bildet keine Zulassungsrangliste ab.

Die Seitenzahlen beziehen sich auf die PDF-Seiten. Einige Hersteller ersetzen Dokumente unter derselben Adresse. Vor einer Aktualisierung Modelljahr, Ausgabe und Fußnoten erneut prüfen. Die Prüfsummen beziehen sich auf die zum Erfassungszeitpunkt abgerufenen Dateien.

| Herstellerblatt | PDF-Seiten | SHA-256 |
| --- | --- | --- |
| [Hymer 2025 DE](https://www.hymer.com/hymer/drucksachen/2025/motorhomes/hymer-reisemobile_de_preisliste_my25_ab-01.06.24_csd_web_v2.pdf) | 5, 11, 19, 26, 34, 42, 49, 57, 64, 73, 81, 88, 97, 104, 111 | `428a77d7cb50fc352afd72e25e0962349399428e238c465209226b61dcd34aa9` |
| [Hymer 2025 AT](https://www.hymer.com/hymer/drucksachen/2025/campervans/at_campervans-preisliste-my25-ab-01.06.2024_inkl.-somo_inkl.-preisblatt_neu-04.09.2024.pdf) | 6, 13, 20, 29, 36, 46 | `ce1ace89e39df027b20c46a51033a95fdf2bda6cebcd4827ac5ed8f896c36b24` |
| [Pössl 2025 EN](https://www.poessl-mobile.de/dokumente/kataloge/mj-2025/poessl/en/poessl-katalog-web-en.pdf) | 8, 18, 26, 31, 38, 52 | `97fefa757c9e27e94c28ec2a7946466f4fcb2d30d3777c34ccdbd583ad4dc6a2` |
| [Pössl 2024 DE](https://www.poessl-mobile.de/dokumente/preislisten/2024/possl_pricelist_1724409326.pdf) | 2, 8, 17, 22, 26, 32, 36, 37 | `e5005dc061880fc3749b2a58ac646afe931783796b14b60ae620d3d7edf601bb` |
| [Pössl 2025 DE](https://www.poessl-mobile.de/dokumente/preislisten/2025/possl_pricelist_de_2025.pdf) | 2, 8, 13, 18, 23, 27, 32, 37, 38, 46 | `9fde806051ad5d494cdd25b603adc55293aefc5a89edf839e6732064351060eb` |
| [Pössl 2026 DE](https://www.poessl-mobile.de/_rebrush/100_preislisten_tmp/possl_2025_09_05_de-de_print_merged.pdf) | 3, 4, 5, 12, 18, 19, 25, 26, 27 | `f2ac63e81aa102d450f36816dacd59f3abdde5d9375413f8dc7943326c6868e1` |
| [Carado 2027 DE](https://carado.com/carado/0-website-relaunch/seiten/service/downloads/preisliste/carado-preisliste-de.pdf) | 3, 8, 9, 10, 17, 22, 28, 34, 41, 48, 54, 59 | `2fe418ad26c1f4d57c3a6321ebe42271363a8152e8e9ef6e30499ba55cd8e5b8` |
| [Roadcar 2025 CH](https://www.poessl-mobile.de/dokumente/preislisten/2025/roadcar_pricelist_ch_2025.pdf) | 2 | `482556ace9434b8505eeda0e066032f65968b7fe2eee5b6ff57239a66cdd9f39` |
| [Ford 2027 DE](https://www.ford.de/content/dam/guxeu/de/documents/price-list/commercial-vehicles/nugget/PL-der_ford_nugget.pdf) | 9 | `cfe3c547b2623a3b14f9fb8ca533c866ffe6fa83947a92da38fdb791c923cc03` |

Beim Carado-Programm gilt die deutsche Ausgabe vom August 2026 für die [Modellpalette 2027](https://carado.com/de/de/carado-welt/presse). Ford ist auf V710, MY 2027.25, beschränkt. Pössl trennt deutsche Preislisten und englischen Katalog. Die deutschen Listen enthalten teilweise andere fahrbereite Massen. Die Tankangaben der englischen Ausgabe werden daher nicht automatisch auf die deutschen Varianten übertragen.

## Datenstand

[RDW Open Data, Gekentekende voertuigen](https://opendata.rdw.nl/Voertuigen/Open-Data-RDW-Gekentekende_voertuigen/m9d7-ebf2/) aus den Niederlanden, Stand 30. Dezember 2026. Die [Metadaten](https://opendata.rdw.nl/api/views/m9d7-ebf2.json) nennen Team Open Data RDW und Public Domain. Nur aggregierte Häufigkeiten wurden abgerufen. Die Auswahl ist keine europaweite Rangliste.

Die SoQL-Abfrage für [den öffentlichen Datensatz](https://opendata.rdw.nl/resource/m9d7-ebf2.json) lautet

```sql
SELECT merk, handelsbenaming, count(*) AS aantal
WHERE inrichting = 'kampeerwagen' AND handelsbenaming IS NOT NULL
GROUP BY merk, handelsbenaming
ORDER BY aantal DESC, merk, handelsbenaming
LIMIT 1500
```

Der [mitgelieferte Katalog](../CamperReady/Resources/CamperModels.json) enthält eine redaktionelle Auswahl häufiger Bezeichnungen. Schreibweisen wurden vereinheitlicht und ausgewählte Varianten für die Sortierung zusammengefasst, etwa „Twin 640SLB“ und „Twin 640 SLB“. Die Zahl unter `registrations` umfasst nur zugeordnete Bezeichnungen. Einträge ohne diese Zahl sind Ergänzungen, darunter Wohnwagen. Fahrzeugtypen und Suchaliasnamen sind redaktionell zugeordnet. Ein fehlendes `kind` bedeutet, dass die App keinen Ausbau vorschlägt.

## Datenschutz und Test

Die Suche nutzt den eingebetteten Katalog. Apples Fotoauswahl liefert das gewählte Bild. Vision liest den Text auf dem Gerät. Die App speichert weder das Bild noch den gelesenen Text und sendet nichts an einen Erkennungsdienst. Für ein Bild aus iCloud kann die systemeigene Fotoauswahl einen Download benötigen. Ein Foto ohne lesbaren Schriftzug reicht zur Bestimmung des Modells nicht aus.

Die Tests in `CamperCatalogTests` prüfen die Katalogeinträge, Mehrdeutigkeiten, den Profilentwurf und die Texterkennung eines künstlich gesetzten Modellnamens. Für einen Gerätetest zusätzlich echte Fotos bei schräger Perspektive, Reflexionen und schlechten Lichtverhältnissen verwenden. Bei unklarer Zuordnung die manuelle Suche prüfen.
