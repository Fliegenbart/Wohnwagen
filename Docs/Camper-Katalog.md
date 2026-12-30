# Camper finden

In der Garage beim Anlegen oder Bearbeiten auf **Camper finden** tippen. Suche nach Marke, Modell oder einer Kombination, etwa „VW California“, „Poessl Summit 600“ oder „Hymer ML-T 580“. Alternativ unter **Modell vom Foto erkennen** ein Bild mit lesbarem Schriftzug auswählen. Auf einen Vorschlag tippen, die Angaben prüfen und das Profil speichern. Manuelle Eingabe bleibt möglich.

## Was die App übernimmt

- Marke, Modell und, soweit zugeordnet, den Fahrzeugtyp. Der vollständige Modellname dient als Vorschlag für den Namen. Ein eigener Spitzname bleibt erhalten.
- Bei Basisfahrzeugen oder uneindeutigen Typcodes bleibt der gewählte Fahrzeugtyp stehen. Bitte den Ausbau prüfen. Beim Wechsel eines Modells in einem vorhandenen Profil bleiben alle bisherigen Gewichte und Tankgrößen erhalten. Für ein anderes Fahrzeug ein neues Profil anlegen.
- Keine Gewichtsschätzungen aus dem Modellnamen. Ausbau, Modelljahr, Auflastung und Sonderausstattung können sich unterscheiden.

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
