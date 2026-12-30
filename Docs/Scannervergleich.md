# Vergleich des CamperReady-Mietvertragsscanners

Stand 30.12.2026 · Xcode 26.4 · iPhone 17 Simulator mit iOS 26.4 · Region DE

Der Scanner erkennt nach den Korrekturen viele Angaben in den getesteten Formularen. Bei unbekannten Layouts bleiben oft Felder leer. Vor allem bei schlechten Fotos sollten Rückgabe, Kaution und Fahrzeugmaße am Original geprüft werden. Der Scanner ist eine Ausfüllhilfe und erfordert die Bestätigung jedes Wertes.

## Erste Messung und Nachtest

Die alte App (c74798a), die erste Version mit lokaler Klassifikation (cdf0c2d) und der nachgebesserte Stand wurden mit denselben Dateien getestet. Beim ersten Vergleich waren die sechs Verträge für die Entwicklung neu. Erst anschließend wurden unter anderem Fristen, die Zuordnung benachbarter Spalten und französische Rückgabefelder nachgebessert. Die letzte Spalte misst den Erfolg auf inzwischen bekannten Beispielen.

| Eingabe | Vorher | Erste Messung | Nachtest |
|---|---:|---:|---:|
| Digitales PDF | 10/17 | 10/17 | 16/17 |
| Druckschrift · klar | 10/17 | 10/17 | 17/17 |
| Druckschrift · schlecht | 4/17 | 5/17 | 6/17 |
| Schreibschrift · klar | 10/17 | 10/17 | 14/17 |
| Schreibschrift · schlecht | 3/17 | 3/17 | 4/17 |

Neue Quellen waren [MK-Reisemobile](https://www.mk-reisemobile.de/files/images/downloads/Mietvertrag_MK-Reisemobile.pdf), [Wohnmobilvermietung Martin](https://www.wohnmobilvermietung-oberlausitz.de/wp-content/uploads/Mietvertrag-Allgemeine-Mietbedingungen.pdf), [Yescapa-Muster bei Locacamper 94](https://locacamper-94.webselfsite.net/file/si1839641/Contrat%20de%20location%20challenger380-fi30662605.pdf), [Mobiverhuur](https://www.inforegio.be/files/companies/brochures/brochure_13961.pdf), [JH Camperverhuur](https://www.huren.nl/uploads/documents/huurcontract-kampeerauto-1-630609629040d008991251.pdf), [Fläming Camper](https://flaeming-camper.de/wp-content/uploads/2024/06/mietvertrag-cvb-2023-1-v2.pdf). Fläming Camper und JH verwenden Formulare, die früher getesteten Vorlagen stark ähneln. Für die vier übrigen Anbieter separat ergeben sich folgende Werte.

| Eingabe | Vorher | Erste Messung | Nachtest |
|---|---:|---:|---:|
| Digitales PDF | 5/12 | 5/12 | 11/12 |
| Druckschrift · klar | 5/12 | 5/12 | 12/12 |
| Druckschrift · schlecht | 4/12 | 4/12 | 5/12 |
| Schreibschrift · klar | 5/12 | 5/12 | 9/12 |
| Schreibschrift · schlecht | 3/12 | 3/12 | 4/12 |

## Neue Vorlagen nach den Korrekturen

Der zweite unabhängige Test verwendete zusätzlich [Rent My Campa](https://www.rentmycampa.co.uk/wp-content/uploads/2021/01/RentMyCampa-1.pdf), [Garage de l’Entremont](https://www.garageentremont.ch/2015/do/f/content1/Contrat-Location-Camping-car_2015-0101.pdf), [MyCamper über TCS](https://www.tcs.ch/assets/docs/tcs-camping-insider/mietvertrag-exemplar-mycamper-de.pdf). Sieben der elf Angaben stehen im MyCamper-Dokument. Die Auswahl erfolgte nach der Korrektur an der ersten Gruppe (27d6350). Das Datum und die Uhrzeit bei MyCamper vermischten sich mit der Nachbarspalte. Danach wurden getrennte Spalten, Einheiten und Zeiträume nachgebessert. Die letzte Spalte zeigt den anschließenden Nachtest. Die beiden Stichproben haben unterschiedliche Felder und Schwierigkeitsgrade.

| Eingabe | Unabhängig | Nachtest |
|---|---:|---:|
| Digitales PDF | 2/11 | 11/11 |
| Druckschrift · klar | 2/11 | 11/11 |
| Druckschrift · schlecht | 1/11 | 6/11 |
| Schreibschrift · klar | 2/11 | 10/11 |
| Schreibschrift · schlecht | 0/11 | 1/11 |

## Methode und Grenzen

Die Formulare wurden mit fiktiven Angaben befüllt. Der Dateiimport erhielt die vollständigen PDFs. Der Fotoimport erhielt die jeweils ausgewählten Seiten als JPEGs. Beide wurden vor jeder manuellen Bestätigung ausgewertet. Für jeden Sollwert auf der ausgewählten Seite musste genau ein vollständiger Vorschlag im passenden Feld vorliegen. Falsche Spalten, fehlende Zeitgrenzen und Mehrfachvorschläge zählen nicht als Treffer. Äquivalente Schreibweisen werden akzeptiert. Weitere Klauseln auf anderen Seiten wurden nicht bewertet. Technische Testerfolge messen keine Feldgenauigkeit.

Die klaren Fotos wurden mit 2.500 Pixeln Höhe erzeugt. Die schwierigen Varianten kombinieren Schräglage, Schatten, Unschärfe, Bildrauschen und JPEG-Komprimierung. Zwei Schriften mit variierten Buchstabenpositionen simulieren handschriftliche Einträge. Individuelle Handschrift, Aufnahmesituation und Dokumentenkamera auf dem iPhone sind offen. Die Formulare bilden keine repräsentative Stichprobe und die fünf Varianten einer Buchung sind voneinander abhängig.

Bei den bekannten Kontrollseiten wurden die Abholzeit 14 Uhr und die Zusatzkosten 75 CHF vorher fälschlich der Rückgabe bzw. der Kaution zugeordnet. Die korrigierte App lieferte auf den problematischen Fotos den 23.07.2028 um 09:45 und 1.500 CHF. Diese Seiten zählen zu keiner der beiden unabhängigen Gruppen.

[Anleitung, Quellen, Sollwerte und Testskripte](../Scripts/ScannerBenchmark/README.md)
