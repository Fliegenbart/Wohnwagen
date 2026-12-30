# Scannerprüfung mit fiktiven Buchungen

Acht der [14 öffentlichen Unterlagen](Vertragstest.md) haben passende Formularfelder. Wir haben jede Vorlage zweimal am Rechner ausgefüllt, einmal mit Datensatz A und einmal mit Datensatz B. Die Kopien sind als fiktiv gekennzeichnet und bleiben ohne Unterschrift. Die übrigen sechs Dokumente enthalten Mietbedingungen und werden weiterhin unverändert getestet.

## Was als Treffer zählt

Die [Sollwerte](Buchungstest.tsv) wurden vor dem ersten Lauf festgelegt. Eine Angabe zählt nur bei genau einem Vorschlag für dasselbe Feld auf der erwarteten Seite mit vollständig übereinstimmendem Text. Eine Uhrzeit ohne das eingetragene Datum oder eine allgemeine Rückgabefrist statt des vereinbarten Termins zählt als Fehlschlag. Weitere allgemeine Vertragsklauseln werden separat im Vergleich mit den Originaldateien geprüft. Diese Messung erfasst weder alle möglichen Fehlalarme noch alle Felder eines Vertrags.

| Formular | Geprüfte Buchungsangaben je Variante |
| --- | --- |
| PaulCamper | Drei Maße, Rückgabetermin und -ort, Kaution, Freikilometer |
| Camper-Vermietung Römerberg | Rückgabetermin |
| Pervenio | Rückgabetermin, Pannennummer |
| novacamper | Rückgabetermin und -ort. Die mehrdeutige Kaution muss offen bleiben. |
| Campercar Verhuur | Rückgabedatum, Kilometer für die ganze Buchung |
| Camperdream | Rückgabetermin mit Sternchenverweis, Pannennummer |
| Mécasport | Rückgabetermin mit Zeitgrenze, Kilometer, Kaution in CHF |
| Passion Voiture | Rückgabetermin und -ort, Tages- und Gesamtkilometer in einem Feld, Kaution |

Die Vorlagen enthalten teils vorgedruckte Zahlen und Geschäftsbedingungen. Fiktive Angaben wurden in vorhandene Felder gesetzt. Maße, Pannenhilfe und einzelne Rückgabeorte stehen in dafür nutzbaren Freitextfeldern. Namen, Kontaktdaten der fiktiven Mieter, Abholung, Zahlungen und Kilometerstände dienen auch als Ablenkung. Die Sollwerte umfassen acht der neun Feldarten des Scanners. Die Tankregelungen sind in den Vorlagen bereits vorgegeben und im ursprünglichen Test enthalten.

## Vergleich

Beide Stände verwenden dieselben Dateien im iPhone-Simulator. Für den Fotoimport wurden die zehn relevanten Seiten der Serie A separat als JPEG gerendert, jeweils mit Zielhöhe 2.500 und Qualitätsfaktor 0,94. Die Buchungen stammen aus deutschen, niederländischen und französischen Vorlagen. Der separate Test der Originale enthält auch englische Mietbedingungen.

| Eingabe | Vorher, Stand 6a6815c | Nachher |
| --- | ---: | ---: |
| 8 PDFs, Serie A | 7 von 23 | 23 von 23 |
| 8 PDFs, Serie B | 7 von 23 | 23 von 23 |
| 10 JPEG-Seiten, Serie A | 6 von 23 | 23 von 23 |

Die Vorlagen dienten der Entwicklung. Die zweite Serie variiert die Werte im selben Layout. Die Bildprüfung deckt keine echte Kameraaufnahme mit Schatten, Unschärfe, Perspektive oder Handschrift ab. Für neue Formulare und Texterkennungsmodelle können die Ergebnisse abweichen. Vor dem Speichern muss der Mieter die Angaben weiterhin einzeln prüfen und auswählen.

## Auf einem anderen Mac wiederholen

Xcode, ein installierter iPhone-Simulator und Python 3 mit PyMuPDF werden benötigt. Die Quelle der Vorlagen ist über Prüfsummen festgelegt. Die heruntergeladenen PDFs und die fiktiven Kopien bleiben unter `.build/contracts` außerhalb des Git-Verlaufs und der App. Die App hat keine Python-Abhängigkeit.

```bash
bash Scripts/prepare_contract_samples.sh
python3 -m venv .build/contract-tools
.build/contract-tools/bin/python -m pip install PyMuPDF==1.24.14
.build/contract-tools/bin/python Scripts/fill_contract_samples.py
simulator_id=$(xcrun simctl list devices available | awk -F '[()]' '/iPhone/ {print $2; exit}')
xcodebuild -project CamperReady.xcodeproj -scheme CamperReady \
  -destination "platform=iOS Simulator,id=$simulator_id" \
  -testLanguage de -testRegion DE \
  'OTHER_SWIFT_FLAGS=$(inherited) -D PUBLIC_CONTRACT_TESTS -D FILLED_CONTRACT_TESTS' test
```

Der zweite Schalter aktiviert den Test der ausgefüllten Verträge. Die regulären Tests verwenden eigene Beispieltexte und benötigen keine fremden PDFs.
