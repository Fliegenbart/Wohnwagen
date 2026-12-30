# Test mit neuen Vermietern

Der Scanner wurde mit anderen Dokumenten entwickelt. Die erste Auswertung dieser sechs Quellen ist ein Vergleich mit unbekannten Anbietern. Sobald mit den Fällen optimiert wird, zählen sie zu den Regressionstests.

## Test auf einem Mac

Benötigt werden Xcode, ein iPhone-Simulator, die macOS-Zusatzschriften Bradley Hand Bold und Brush Script sowie Python 3 mit PyMuPDF 1.24.14, NumPy 2.0.2 und OpenCV 4.13.0. Aus dem Stammverzeichnis des Projekts ausführen.

```bash
bash Scripts/ScannerBenchmark/prepare.sh
xcrun simctl list devices available
xcodebuild -project CamperReady.xcodeproj -scheme CamperReady \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17' \
  -testLanguage de -testRegion DE \
  'OTHER_SWIFT_FLAGS=$(inherited) -D SCANNER_EVALUATION' \
  -only-testing:CamperReadyTests/ContractReaderTests/testScannerEvaluation test
python3 Scripts/ScannerBenchmark/score.py --csv .build/scanner/results.csv
```

Die sechs Originale werden aus den in providers.json dokumentierten Quellen abgerufen. Bei veränderten Dateien bricht die Hashprüfung ab. Ältere Quellen können später offline sein. Originale, ausgefüllte Formulare, OCR-Texte und Bildausschnitte gehören nicht ins Repository. Der optionale Simulator-Test schreibt lokale Protokolle unter .build/scanner/logs. Nur öffentliche Vorlagen mit fiktiven Daten verwenden.

## Auswertung

* Sechs komplette PDFs und je vier Bilder von sieben Seiten. Die Schlüssel info und mobi gehören zu demselben Vertrag. Für den Vergleich zählen nur die vereinbarten Felder auf diesen Seiten.
* Pro Eingabeart 17 Sollwerte. Die Zahl der Fälle ist klein. Bilder derselben Buchung sind statistisch abhängig. Zwei Layouts ähneln früheren Verträgen stark.
* Der Test prüft die technische Verarbeitung und die Erzeugung von Vorschau-Bildern. Die Trefferquote wird separat mit score.py berechnet. Abweichungen und zusätzliche Treffer sind im Original zu prüfen. Eine wiederholte oder unvollständige Angabe zählt nicht als vollständig erkannter Wert. Ein Zeitausdruck wie „bis“ muss erhalten bleiben.
* Der 1-Nächste-Nachbar-Klassifikator vergleicht Zeichen-Dreiergruppen aus vier Sprachen. Er prüft die Ähnlichkeit zum passendsten Beispiel und den Abstand zur nächstbesten Klasse. Das sind keine kalibrierten Wahrscheinlichkeiten. Bei unklarer Zuordnung enthält er sich. Der Rückgabewert stammt aus einem geprüften Format im Dokument. Wörter, Zeichen und Maßeinheiten werden nicht frei erzeugt. Die App speichert ausschließlich bestätigte Felder.
* Die öffentlich zugänglichen Vorlagen und alle simulierten Bilder sind für diesen Lauf lokal erzeugte Prüfmittel. Ein erfolgreicher Simulatortest sagt nichts über die Bedienung einer echten iPhone-Kamera aus.

## Zusätzliche unabhängige Prüfung nach der Korrektur

Vor dem Simulatorlauf zusätzlich `bash Scripts/ScannerBenchmark/prepare.sh --additional` ausführen. Die drei weiteren Verträge umfassen 11 Sollwerte. Anschließend `python3 Scripts/ScannerBenchmark/score.py --additional --csv .build/scanner/additional.csv` aufrufen. Die Ergebnisse dieser neuen Verträge getrennt von den sechs inzwischen bekannten Vorlagen bewerten.

Beim niederländischen Vertrag von Mobiverhuur ist die Kurzform in gold.json zu beachten. Die zweite Kilometergrenze gilt für das Wochenende oder die Wochenmitte. Der Vergleich prüft beide Bedingungen. Die unveränderte Sollwertdatei bleibt über ihren Hash nachvollziehbar.
