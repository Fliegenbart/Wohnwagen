# CamperReady for iPhone

**[Auf dem MacBook starten und weiterentwickeln](Docs/MacBook.md)** · [Store-Material](App-Store) · [Release-Stand](Docs/CamperReady-Release-Status.md)

CamperReady helps people prepare a campervan, motorhome or caravan for a trip. It runs on iOS 17 and later. The interface follows the iOS app language in English, German, French or Dutch. Units are metric and expenses use euros.

## Run

Open the checked-in `CamperReady.xcodeproj`, select the CamperReady scheme and an iPhone simulator, then run. This project has no remote package dependencies. Do not regenerate the project for a normal build. The optional Ruby generator recreates the project directory and requires the xcodeproj gem.

A normal installation starts empty. For a seeded in-memory simulator session add `-previewTrips` under Run → Arguments in a Debug scheme. An optional second argument selects `home`, `weight`, `checklists`, `logbook` or `costs`. For an empty in-memory store use `-previewEmpty`. Remove these flags to return to the persistent store. Release builds ignore the preview arguments.

## Workflows

- Open **Scan rental agreement** in the rental dashboard to review individual values from a camera scan, photo or PDF. The **Camper guide** also works with owned vehicles. It has illustrated instructions, troubleshooting, a packing list, supply estimates and country links. See [scanner and guide notes](Docs/Mietvertrag-und-Camperhilfe.md).
- Choose **I’m renting a camper** at first launch or in the garage. Each rental creates a separate local profile. Keep dimensions, contact and return notes together. Pick-up and return checks persist. Driving and campsite checks restart when you change sections or background the app. **Photos & rental documents** opens the logbook to attach files. Turn on the trip overview for the regular dashboard. Rental notes stay on the device and are excluded from the vehicle JSON export.
- Open the vehicle menu for the garage. A name is enough to start. Use **Find a camper** to search the [offline model catalogue](Docs/Camper-Katalog.md) or read a model badge from a photo on the device. For supported models, select the model year and variant, review the manufacturer values and apply individual fields. Running mass is for reference only. Enter measured empty weight separately.
- Create or edit a trip on Home. Use the calendar to reopen a previous trip. Only one trip per vehicle is active at a time.
- Weight combines entered loads, fresh and grey water, gas contents, gear and travellers. For caravans, people in the tow vehicle are excluded. The water slider only previews changes.
- Lists cover departure, arrival, stops, storage, winter and spring. The departure assessment uses the current trip’s departure list. The header menu starts lists and resets progress.
- Record service, documents and places in Logbook. Add expenses and fixed costs in Costs. Use the gear icon to manage local notifications.
- Export PDF, CSV or JSON from the bottom of Home. JSON contains records, excludes attachment files and is not a restorable backup.

## Scope

SwiftUI and SwiftData, local files and local notifications. No app account, tracking SDK, hosted database or built-in cloud sync. MapKit loads Apple map data. Previously saved text, including copied checklist templates, stays in the language in which it was saved. The app uses a light palette. Estimates do not establish legal compliance, roadworthiness, axle limits or towing suitability.

## Verification

Run the test scheme in Xcode, `python3 Scripts/check_localizations.py` and `python3 Scripts/check_vehicle_specs.py`. The [coverage report](Docs/Datenabdeckung.md) lists the available model years for each entry. The string catalog uses German lookup keys and an English development region. App-level strings are looked up with L before combining them with user input. When changing a status label, keep the metadata routing tests in sync.

For the current release read [Release status](Docs/CamperReady-Release-Status.md) and [Store listing drafts](Docs/App-Store-Metadata.md). Older design documents and screenshots describe earlier iterations.
