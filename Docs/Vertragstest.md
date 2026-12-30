# CamperReady im Test mit öffentlichen Mietunterlagen

Im iPhone-Simulator wurden 14 PDF-Dateien mit insgesamt 127 Seiten auf Deutsch, Englisch, Französisch und Niederländisch direkt über den Dateiimport des Scanners gelesen. Gezählt wurden die angezeigten Vorschläge vor jeglicher Bearbeitung. Die Dateien stammen aus einer gezielten Suche nach frei zugänglichen Vorlagen und Mietbedingungen. Die Auswahl enthält auch ältere Fassungen und erhebt keinen Anspruch auf Marktanteile oder aktuelle Vertragskonditionen.

| Messung | Ausgangsversion 17d03ec | Überarbeiteter Scanner |
| --- | ---: | ---: |
| Dateien innerhalb der Seitengrenze | 12 | 14 |
| Dateien mit mindestens einem Vorschlag | 3 | 14 |
| Feldvorschläge einschließlich unvollständiger Treffer | 3 | 32 |

Die Ausgangsversion erfasste bei Campercar eine Kaution. Bei novacamper und Camperdream enthielten die Werte zusätzlichen Text aus einer anderen Spalte bzw. aus dem Folgesatz. Die überarbeitete Fassung liefert 12 Tankregelungen, 10 Kautionen, 6 Kilometerregelungen und 4 Rückgabezeiten. Zur Kontrolle wurden die Angaben mit den jeweiligen Stellen in den PDF-Dateien verglichen.

Die Muster dienten der Entwicklung der Regeln. Aus den Zahlen lässt sich keine Trefferquote für unbekannte Buchungen ableiten. Es gab keine ausgefüllten Kundenverträge. Beispielsweise bleiben die leere Kaution bei PaulCamper, die alternative Kaution bei novacamper und die bedingte Kilometerregelung bei roadsurfer offen. Fahrzeugmaße, konkrete Rückgabestationen und Pannennummern sind durch diese Treffer nicht abgedeckt. Bei allgemeinen Bedingungen ist immer zu prüfen, welcher Abschnitt für die eigene Buchung gilt.

Der [Folgetest mit fiktiven Buchungen](Buchungstest.md) bewertet die eingetragenen Werte getrennt von den vorgedruckten Bedingungen.

## PDF-Dateien und Ergebnisse

| Quelle | Dokument · Sprache | Seiten | Vorschläge vorher | Vorschläge nachher |
| --- | --- | ---: | ---: | --- |
| [PaulCamper V2.18](https://assets.ctfassets.net/kjp7nfy3dqus/4VnaZtzWNaeOGQ2gSKcqAm/6498a4ee4e59cac2047ce1b051f61e1d/Mustermietvertrag_PaulCamper_V2.18_Wohnmobil.pdf) | Muster · DE | 9 | 0 | Tankregelung |
| [Camper-Vermietung Römerberg](https://camper-vermietung.info/files/mietvertrag-camper-2024-2.pdf) | Mietformular · DE | 5 | 0 | Freikilometer, Kaution, Tankregelung |
| [novacamper](https://novacamper.de/wp-content/uploads/2022/01/novacamper-Mietvertrag.pdf) | Mietformular · DE | 1 | 1 | Freikilometer, Rückgabezeit |
| [Pervenio](https://pervenio.camp/wp-content/uploads/2023/04/Mietvertrag-2023.pdf) | Mietformular · DE | 4 | 0 | Tankregelung, Kaution |
| [Campercar Verhuur](https://campercarverhuur.nl/wp-content/uploads/2026/01/Huurovereenkomst-Campercar-Verhuur-2026.pdf) | Mietformular · NL | 7 | 1 | Kaution, Freikilometer, Tankregelung |
| [Camperdream](https://www.camperdream.nl/cms/wp-content/uploads/2017/01/huurcontract-kampeerauto2018.pdf) | Mietformular · NL | 2 | 1 | Rückgabezeit, Freikilometer, Kaution |
| [Garage Mécasport](https://www.mecasport.ch/Htdocs/Files/v/5862.pdf/Location-campingcar/Contrat-de-location-camping-car-2020.pdf) | Mietformular · FR | 3 | 0 | Rückgabezeit, Kaution, Tankregelung |
| [Passion Voiture](https://passionvoiture.fr/wp-content/uploads/2022/12/exemple-de-contrats-de-location-de-camping-car-entre-particulier-a-telecharger-en-pdf.pdf) | Vorlage · FR | 10 | 0 | Tankregelung |
| [roadsurfer](https://roadsurfer.com/wp-content/uploads/roadsurfer-RENT-TermsConditions-2026-11-13-DE.pdf) | Bedingungen mehrerer Regionen · DE/EN | 55 | Größenlimit | Tankregelung |
| [McRent Österreich](https://www.mcrent.de/media/mcrent_gtc_oesterreich_de_1.pdf) | Bedingungen · DE | 3 | 0 | Tankregelung, Kaution |
| [McRent Niederlande](https://www.mcrent.de/media/mcrent_gtc_niederlande_de_1.pdf) | Bedingungen · DE | 3 | 0 | Tankregelung, Kaution |
| [rent easy UK](https://www.rent-easy.de/media/17-11-24_renteasy_agb_uk_de.pdf) | Bedingungen · DE | 2 | 0 | Kaution, Tankregelung |
| [Coast 2 Coast](https://www.coast2coastcampers.co.uk/images/pdf/Hire_Terms.pdf) | Bedingungen · EN | 9 | 0 | Kaution, Rückgabezeit, Freikilometer, Tankregelung |
| [Yorkshire Campervan Hire](https://yorkshirecampervanhire.uk/wp-content/uploads/2024/04/campervan-hire-agreement-new-1.pdf) | Mietvereinbarung mit Bedingungen · EN | 14 | Größenlimit | Kaution, Freikilometer, Tankregelung |

## Wie wir den Fotoimport prüfen

Aus elf PDFs wurde jeweils eine ausgewählte Seite in der iOS-Simulation als JPEG mit 2.500 Punkten Höhe und Qualitätsfaktor 0,94 gerendert. Die Bilder gingen durch denselben Import wie ein ausgewähltes Foto. Die Methode erfasst OCR- und Layoutfehler. Ein echtes Kamerafoto mit Schatten, Perspektive und Unschärfe kann weitere Fehler erzeugen.

Im abschließenden Lauf lieferten die elf Bilder 16 der 18 Vorschläge, die der PDF-Import auf denselben Seiten machte. Bei Pervenio fehlte auf dem Bild die Tankregelung. Bei Coast 2 Coast blieb die Kaution offen.

Bei Coast 2 Coast wurde das Pfundzeichen einer isolierten Betragszeile im Bild wiederholt als Eurozeichen gelesen. Auch eine zweite Lesung bei geringerer Auflösung erkannte es falsch. Deshalb bleiben solche Einzelzeilen mit bloßem Währungszeichen bei der Bilderkennung offen. Die digitale Textebene liefert den Betrag in Pfund. Andere fotografierte Kautionen erscheinen nur, wenn beide Lesungen in Betrag und Währung übereinstimmen. Das ist keine Garantie gegen gleichartige Lesefehler. Die Prüfung am Original bleibt erforderlich.

## Vergleich auf einem Mac wiederholen

Die [Prüfliste](Vertragstest.tsv) enthält pro Zeile Kurzname, SHA-256, URL, Seitenzahl sowie erwartete Paare aus Seite und Feld. Die Inhalte der Originaldateien werden weder mit der App ausgeliefert noch eingecheckt. Das optionale Skript lädt die PDFs in das von Git ausgeschlossene Verzeichnis `.build/contracts`. Geänderte Fassungen müssen vor der Aktualisierung der Prüfliste neu bewertet werden.

Im Projektverzeichnis mit installiertem Xcode und iPhone-Simulator ausführen.

```bash
bash Scripts/prepare_contract_samples.sh
simulator_id=$(xcrun simctl list devices available | awk -F '[()]' '/iPhone/ {print $2; exit}')
xcodebuild -project CamperReady.xcodeproj -scheme CamperReady \
  -destination "platform=iOS Simulator,id=$simulator_id" \
  'OTHER_SWIFT_FLAGS=$(inherited) -D PUBLIC_CONTRACT_TESTS' \
  -only-testing:CamperReadyTests/ContractReaderTests test
```

Der optionale Test vergleicht Seitenanzahl, Felder und Fundseiten. Er vergleicht zusätzlich die aus Fotos vorgeschlagenen Kautionen mit den PDF-Werten derselben Seite. Die übrigen Inhalte werden manuell geprüft. Die regulären Tests verwenden eigene Beispieltexte und generierte Dateien und benötigen kein Netz.
