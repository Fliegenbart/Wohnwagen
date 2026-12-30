# Mietvertrag und Camperhilfe

## Einstieg

**Ich miete einen Camper** legt ein separates Profil an. Im Cockpit führt **Mietvertrag scannen** zur Erkennung. Über **Maße & Mietvertrag → Vertragsangaben** lassen sich alle neun Werte auch von Hand erfassen, korrigieren oder wieder löschen. Allgemeine Mietnotizen bleiben beim Import unverändert. **Camperhilfe** ist auch im Cockpit eigener Fahrzeuge verfügbar.

## Scanner

Für den vollständigen Probelauf das [fiktive Vertragsbild](Scanbeispiel.png) sichern und über **Vertragsfoto wählen** importieren. Es enthält acht Angaben, keine Pannennummer. Nur Fahrzeughöhe und Rückgabe auswählen. Nach der Bestätigung sollten 3,04 m und 12.08.2027 10:00 erscheinen. Es sind Testdaten.

- Die [Dokumentenkamera](https://developer.apple.com/documentation/visionkit/vndocumentcameraviewcontroller) erfasst auf unterstützten iPhones mehrere Seiten. Alternativ ein Bild in der Fotoauswahl oder ein PDF bzw. Bild in der Dateiauswahl auswählen. Bis 60 PDF-Seiten und 25 MB je Datei. Höchstens 12 Kameraseiten bzw. PDF-Seiten ohne Text. Leerseiten zählen mit. Verschlüsselte PDFs vorab entsperren.
- PDFKit liest eine vorhandene Textebene. Bei Fotos, PDF-Seiten ohne Text und je nach verfügbarem Seitenbudget auch bei kurzen Texten ohne Treffer liest [Apple Vision](https://developer.apple.com/documentation/vision/recognizing-text-in-images) die Wörter auf dem Gerät. Die App ordnet Textblöcke nach ihrer Position zu Zeilen. Bei dichter Textebene können Angaben in eingebetteten Bildern fehlen. Bei zwei Lesungen kann derselbe Fehler auftreten.
- Die Zuordnung arbeitet mit Beschriftungen und Wertmustern auf Deutsch, Englisch, Französisch und Niederländisch. Sie sucht Höhe, Breite, Länge, Rückgabetermin, Rückgabeort, Kaution, Freikilometer, Tankregelung und Pannennummer. Kurze Klauseln zu Kaution, Freikilometern, Rückgabezeiten und Tankregelung werden auch im Fließtext erkannt. Handschrift, ungewöhnliche Tabellen, längere Bedingungen oder mehrere Felder in einer Zeile können zu Lücken und Lesefehlern führen. Allgemeine Bedingungen und Vertragsmuster können von der konkreten Buchung abweichen. Bei englischem „deposit“ ohne weiteren Kontext wird kein Kautionsbetrag vorgeschlagen.
- Seite und Textauszug mit dem Original vergleichen. Jeder Vorschlag ist zunächst abgewählt. Bei widersprüchlichen Treffern ist nur ein Wert je Feld wählbar. Durch **Auswahl übernehmen** werden die ausgewählten Felder ersetzt. Vorhandene freie Notizen, Fahrzeuggewichte, Tankgrößen, Fahrten und Checklisten bleiben erhalten. Maße mit dem Vermieter prüfen, insbesondere Dachaufbauten und Spiegel.
- Das Beispiel verwendet fiktive Zeilen und erlaubt kein Speichern. Es zeigt die Feldzuordnung ohne Kamera und ohne Fotozugriff.
- Die App verarbeitet Verträge lokal auf dem Gerät. Der Scanner schreibt weder Kopien der Dateien noch die vollständige Texterkennung in die Fahrzeugdatenbank. Originale bleiben beim jeweiligen Dateianbieter bzw. in Fotos. iCloud kann Dateien laden. Separat im Logbuch abgelegte Unterlagen bleiben dort gespeichert. Die Mietnotizen und Reisehilfe sind nicht Teil des Fahrzeug-JSON-Exports.

Bei erkennbaren Formularen ordnet der Scanner PDF-Wörter zusätzlich anhand ihrer Position zu Zeilen. Steht ein konkreter Rückgabetermin in der Tabelle, hat er auf dieser Seite Vorrang vor einer allgemeinen Rückgabefrist. Bei passenden Tabellen kann der Scanner außerdem Kilometer für die gesamte Buchung, mehrere Maße in einer Zeile und eine getrennte Rückgabeadresse erkennen. Der [Test mit fiktiven Buchungen](Buchungstest.md) zeigt die abgedeckten Fälle.

Der [Vergleich mit öffentlichen Vermieterunterlagen](Vertragstest.md) dokumentiert Muster, Ergebnisse und Grenzen.

## Lokale Zuordnung und Prüfung

Importierte Fotos werden auf einen schräg aufgenommenen Dokumentrand geprüft und bei ausreichend deutlicher Erkennung perspektivisch korrigiert. Die Dokumentenkamera liefert bereits korrigierte Seiten. Die Zeilenerkennung berücksichtigt zusätzlich die Neigung der Schrift. Fotos von Formularen möglichst frontal, scharf und ohne Schatten aufnehmen. Für Kaution und Rückgabetermin müssen sich bei Fotos zwei Lesungen in unterschiedlichen Auflösungen decken. Wiederholte systematische Lesefehler sind weiterhin möglich.

Für fehlende Felder ordnet ein kleiner lokaler Klassifikator Beschriftungen über ähnliche Zeichenfolgen aus vier Sprachen zu. Er unterscheidet beispielsweise Abholung, Rückgabe und Kaution. Er verwendet feste Trainingsbeispiele und lernt keine privaten Mietverträge. Ein Vorschlag muss zusätzlich die Formatprüfung bestehen. Einzelheiten und der [reproduzierbare Vergleich](../Scripts/ScannerBenchmark/README.md) stehen bei den Testskripten.

Der Bildausschnitt lässt sich über **Original vergrößern** prüfen. Wenn die Fundstelle nicht zuverlässig lokalisiert werden kann, erscheint gegebenenfalls die ganze Seite. Fotos, vom Modell zugeordnete Felder und widersprüchliche Angaben erhalten einen Prüfhinweis. Nach jeder Änderung muss der Wert erneut ausgewählt werden. Über **Angabe von Hand ergänzen** lassen sich offene Felder auch ohne Treffer eintragen. Vorschaubilder und Lesetexte bleiben nur für die Prüfung im Arbeitsspeicher.

Der [Vergleich mit weiteren Vermietern](Scannervergleich.md) trennt den ersten Test mit unbekannten Vorlagen vom Nachtest und einer weiteren unabhängigen Prüfung.

## Camperhilfe

Die Zeichnungen dienen der Orientierung. Einweisung und Handbuch des konkreten Fahrzeugs sind entscheidend. Bei Gefahr keine Fehlersuche am Fahrzeug durchführen. Die Pannenhilfe bietet einfache Beobachtungen und verweist bei bleibenden Störungen auf den Vermieter. Sie diagnostiziert keine Defekte.

- Die Packliste nutzt beim ersten Öffnen die erfassten Personen und die Dauer der aktiven Reise inklusive Start- und Endtag. Ohne passende Angaben dienen zwei Personen und drei Tage als änderbarer Startwert. Nach sieben Tagen sieht die Liste einen Waschtag vor. Die Packliste ist unabhängig von der Beladungsrechnung.
- Die Reichweite ergibt sich aus dem aktuellen Vorrat geteilt durch den Tagesverbrauch. Für Wasser wird der Verbrauch pro Person mit der Personenzahl multipliziert. Bei Batterie und Gas gilt der Gesamtverbrauch. Batteriewerte sind nutzbare Wattstunden, Gaswerte Kilogramm ohne Flaschengewicht. Bei unbekanntem Verbrauch vergleicht **Verbrauch unbekannt?** den aktuellen Vorrat mit dem Stand vor 24 Stunden und kann die Differenz als Tagesverbrauch übernehmen. Das setzt einen Tag ohne Nachfüllen oder Laden voraus. Ohne Verbrauch gibt es keine Schätzung. Wetter, Ladeverluste, Solarertrag und Nachfüllen werden nicht automatisch berücksichtigt.
- Die Planung gehört der aktiven Reise, ohne aktive Reise dem Fahrzeug. Die Auswahl des Reiselandes ändert die Fahrzeugzulassung nicht. Die zehn Länderhinweise sind offline verfügbar. Aktuelle Details auf den verlinkten externen Seiten erfordern Internet. Gebühren und lokale Beschränkungen vor jeder Fahrt neu prüfen.

## Quellen der Orientierungshilfen

- [LMC Bedienungsanleitung](https://www.hymer.com/lmc/service/bedienungsanleitungen/mj-24/wm/tourer%20%20lift-ford/3532085_lmc_rm_tourer_ford_gb.pdf) und [Camping and Caravanning Club zu Stromanschlüssen](https://www.campingandcaravanningclub.co.uk/advice/equipment/electricity-campers-caravanners/)
- [Thetford Kassettentoilette](https://www.thetford.com/app/uploads/2024/09/UM_Cassettes_C2-C3-C4.pdf) und [Truma Fehlercodes](https://www.truma.com/us/tech-tip-truma-combi-error-codes/)
- [Verhalten bei Gasgeruch](https://propane.com/safety/safety-articles/what-to-do-if-you-smell-gas/) und [EU-Notruf 112](https://digital-strategy.ec.europa.eu/en/policies/112)
- [Maut nach Ländern](https://www.adac.de/reise-freizeit/maut-vignette/), [Zufahrtsregeln](https://www.urbanaccessregulations.eu/), [Stellplatz und Campingplatz](https://www.pincamp.de/magazin/ratgeber/fuer-einsteiger/campingplatz-stellplatz-vergleich). Weitere länderspezifische Links stehen direkt in der Länderauswahl.

## Vor der Freigabe am Gerät

1. Auf einem iPhone je ein Testdokument mehrseitig aufnehmen, die Kameraerlaubnis ablehnen und den alternativen Import prüfen.
2. Echtes anonymisiertes Vertragslayout in jeder Sprache gegen die Vorschläge prüfen. Nicht ausgewählte Felder dürfen sich nach erneutem Start nicht ändern.
3. Ein bestehendes Profil mit Mietnotizen auf den neuen Build aktualisieren, Reise wechseln und die Trennung von Mietnotizen, Planung und Beladung prüfen.
4. Eine Person ohne Campingerfahrung ohne Einweisung die Rückgabe finden und die Bedienhilfe für die Toilette aufrufen lassen.
