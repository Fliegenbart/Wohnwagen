# Camper finden

In der Garage beim Anlegen oder Bearbeiten auf **Camper finden** tippen. Suche nach Marke, Modell oder einer Kombination, etwa „VW California“, „Poessl Summit 600“ oder „Hymer ML-T 580“. Alternativ unter **Modell vom Foto erkennen** ein Bild mit lesbarem Schriftzug auswählen. Auf einen Vorschlag tippen, die Angaben prüfen und das Profil speichern. Manuelle Eingabe bleibt möglich.

## Was die App übernimmt

- Marke, Modell und, soweit zugeordnet, den Fahrzeugtyp. Der vollständige Modellname dient als Vorschlag für den Namen. Ein eigener Spitzname bleibt erhalten.
- Bei Basisfahrzeugen oder uneindeutigen Typcodes bleibt der gewählte Fahrzeugtyp stehen. Bitte den Ausbau prüfen. Beim Wechsel des Modells werden unveränderte Herstellerwerte aus dem alten Profil entfernt. Eigene Messwerte und manuell eingetragene Tankgrößen bleiben erhalten. Für ein anderes Fahrzeug ein neues Profil anlegen.
- Keine Gewichtsschätzungen aus dem Modellnamen. Ausbau, Modelljahr, Auflastung und Sonderausstattung können sich unterscheiden.

## Baujahr und Variante

Nach der Auswahl eines unterstützten Modells öffnet sich die Vorschau. Später erreichst du sie unter **Basisdaten bearbeiten → Baujahr & Variante**. Das Baujahr ist optional. Wähle das Modelljahr aus deinen Unterlagen, auch wenn es vom Baujahr abweicht. Ist es nicht in der Liste, lass das Modelljahr offen. Die App verwendet keine Werte aus einem benachbarten Jahr.

1. Wähle die genaue Variante, einschließlich Fahrgestell und Motorisierung, soweit angegeben. DE, AT, CH, FR, NL, UK und NZ bezeichnen Länderausgaben. EN und INT stehen für englischsprachige bzw. internationale Kataloge. Beachte die jeweilige Ausgabe, auch bei Importen.
2. Vergleiche die Vorschläge mit der Zulassung und dem Datenblatt deines Fahrzeugs. Insbesondere bei Auflastung, Ablastung und Sonderausstattung können die Werte abweichen. Die Quellenangabe öffnet das Herstellerdokument online. Die Vorschläge selbst funktionieren offline.
3. Wähle die passenden Werte. Eigene Angaben sind beim ersten Import abgewählt und müssen zum Überschreiben ausdrücklich aktiviert werden. **Auswahl übernehmen** aktualisiert den Entwurf. Erst **Anlegen** oder **Fertig** speichert das Profil.

Die Masse in fahrbereitem Zustand ist ein Hersteller-Richtwert, der unter anderem den Fahrer und bestimmte Betriebsstoffe enthalten kann. Die App speichert ihn separat. Beim Berechnen der Zuladung würde eine unbereinigte Übernahme als Leergewicht einzelne Beiträge doppelt zählen. Die Tankwerte sind Nennkapazitäten. Der aktuelle Füllstand einer Reise bleibt unberührt.

## Technische Daten

Der [lokale Datensatz](../CamperReady/Resources/VehicleSpecs.json) enthält 438 Kombinationen aus Katalogeintrag, Quelle und Variante. Für 201 von 329 Bezeichnungen liegen Vorschläge vor. 153 davon haben mindestens eine Variante mit allen vier Werten. Die [Abdeckung je Modell](Datenabdeckung.md) zählt beide Gewichte und beide Tanks jeweils innerhalb einer Variante. Die Liste enthält auch Teilangaben und Lücken. Stand 30. Dezember 2026.

- Bei 51 Katalogeinträgen fehlt eine eindeutige Fahrzeugart. Ein Basisfahrzeug oder ein Zulassungscode allein bestimmt weder die Tanks noch den Ausbau. Keine Vererbung von Daten auf ähnliche Namen, andere Jahrgänge oder eine Konzernmarke.
- Bei Sammelbezeichnungen wie California muss die konkrete Ausführung ausgewählt werden. Derselbe Grundriss kann unter einem allgemeinen und einem spezifischen Katalogeintrag auftauchen. Die Zahl der Bezeichnungen ist keine Zahl verschiedener Fahrzeugkonstruktionen.
- VW California 6.1 DE 2020 nennt auf PDF-Seite 8 die Tanks von Coast und Ocean, auf Seite 32 die Gewichte und auf Seite 34 die Definition des Mindestleergewichts. Die App zeigt dieses Gewicht nur zur Orientierung. Beim Grand California beziehen sich die Daten auf die ausdrücklich markierte neuseeländische 4MOTION-Ausführung. Die dortige Tare-Angabe bleibt außen vor.
- Eine Mengenangabe einschließlich Boiler steht separat im Hinweis. Sie wird ebenso wenig als Tankkapazität gesetzt wie ein optionaler oder rollbarer Abwasserbehälter. Die maximale Nennkapazität ist keine Empfehlung für die Fahrbefüllung.
- Die PDF-Links führen zu Herstellerunterlagen, teils in Händler- oder Katalogarchiven. Bei mehrseitigen Tabellen umfasst der Bereich Überschriften, Werte und gegebenenfalls Fußnoten. Einige Tabellen sind über zwei PDF-Seiten verteilt. Die PDF-Dateien selbst liegen nicht in der App.
- Nach Änderungen an den JSON-Dateien mit `python3 Scripts/check_vehicle_specs.py --write` die Übersicht neu erzeugen. CI prüft die Zuordnung, Einheitenfelder, IDs und Zählung offline. Die fachliche Prüfung der jeweiligen Ausgabe und Spalte bleibt erforderlich.

Die Seitenzahlen beziehen sich auf die PDF-Seiten. Einige Hersteller ersetzen Dokumente unter derselben Adresse. Vor einer Aktualisierung Modelljahr, Ausgabe und Fußnoten erneut prüfen. Die Prüfsummen beziehen sich auf die zum Erfassungszeitpunkt abgerufenen Dateien.

| Herstellerblatt | PDF-Seiten | SHA-256 |
| --- | --- | --- |
| [Hymer 2025 DE](https://www.hymer.com/hymer/drucksachen/2025/motorhomes/hymer-reisemobile_de_preisliste_my25_ab-01.06.24_csd_web_v2.pdf) | 5, 11, 19, 26, 34, 42, 49, 57, 64, 73, 81, 88, 97, 104, 111 | `428a77d7cb50fc352afd72e25e0962349399428e238c465209226b61dcd34aa9` |
| [Hymer 2025 AT](https://www.hymer.com/hymer/drucksachen/2025/campervans/at_campervans-preisliste-my25-ab-01.06.2024_inkl.-somo_inkl.-preisblatt_neu-04.09.2024.pdf) | 6, 13, 20, 29, 36–37, 46 | `ce1ace89e39df027b20c46a51033a95fdf2bda6cebcd4827ac5ed8f896c36b24` |
| [Pössl 2025 EN](https://www.poessl-mobile.de/dokumente/kataloge/mj-2025/poessl/en/poessl-katalog-web-en.pdf) | 8, 18, 26, 31, 38, 52 | `97fefa757c9e27e94c28ec2a7946466f4fcb2d30d3777c34ccdbd583ad4dc6a2` |
| [Pössl 2024 DE](https://www.poessl-mobile.de/dokumente/preislisten/2024/possl_pricelist_1724409326.pdf) | 2, 8, 17, 22, 26, 32, 36, 37 | `e5005dc061880fc3749b2a58ac646afe931783796b14b60ae620d3d7edf601bb` |
| [Pössl 2025 DE](https://www.poessl-mobile.de/dokumente/preislisten/2025/possl_pricelist_de_2025.pdf) | 2, 8, 13, 18, 23, 27, 32, 37, 38, 46 | `9fde806051ad5d494cdd25b603adc55293aefc5a89edf839e6732064351060eb` |
| [Pössl 2026 DE](https://www.poessl-mobile.de/_rebrush/100_preislisten_tmp/possl_2025_09_05_de-de_print_merged.pdf) | 3, 4, 5, 12, 18, 19, 25, 26, 27 | `f2ac63e81aa102d450f36816dacd59f3abdde5d9375413f8dc7943326c6868e1` |
| [Carado 2027 DE](https://carado.com/carado/0-website-relaunch/seiten/service/downloads/preisliste/carado-preisliste-de.pdf) | 3, 8, 9, 10, 17, 22, 28, 34, 41, 48, 54, 59 | `2fe418ad26c1f4d57c3a6321ebe42271363a8152e8e9ef6e30499ba55cd8e5b8` |
| [Roadcar 2025 CH](https://www.poessl-mobile.de/dokumente/preislisten/2025/roadcar_pricelist_ch_2025.pdf) | 2 | `482556ace9434b8505eeda0e066032f65968b7fe2eee5b6ff57239a66cdd9f39` |
| [Ford 2027 DE](https://www.ford.de/content/dam/guxeu/de/documents/price-list/commercial-vehicles/nugget/PL-der_ford_nugget.pdf) | 9 | `cfe3c547b2623a3b14f9fb8ca533c866ffe6fa83947a92da38fdb791c923cc03` |

Beim Carado-Programm gilt die deutsche Ausgabe vom August 2026 für die [Modellpalette 2027](https://carado.com/de/de/carado-welt/presse). Ford ist auf V710, MY 2027.25, beschränkt. Pössl trennt deutsche Preislisten und englischen Katalog. Die deutschen Listen enthalten teilweise andere fahrbereite Massen. Die Tankangaben der englischen Ausgabe werden daher nicht automatisch auf die deutschen Varianten übertragen.
| [Adria 2015 DE · ad15](https://www.sales-verlag.de/wp-content/uploads/2015/07/Technische-Daten-Preise-Adria-Reisemobile-2015.pdf) | 3, 4, 5, 7, 8 | `17a6f63ac61a6a0b53cae93bf5a055be8b9017a4b7a57fb06e1ce429bce550d9` |
| [Adria 2016 DE · at60](https://www.reimo.com/bilder/campingbusse/adria-2016/Adria_Twin-600_Technische-Daten_2016.pdf) | 2–6 | `e3794538b515c00218e0ef43f4a64142352cfbeeabd88ea42321d82978340ce7` |
| [Adria 2016 DE · at64](https://www.reimo.com/bilder/campingbusse/adria-2016/Adria_Twin-640_Technische-Daten_2016.pdf) | 2–6 | `984f233afdac867e45891d2fc2e52ca9805566507808d51bd20d207b4f30d2a0` |
| [Adria 2025 CH · am25](https://www.wohnmobile-kunz.ch/media/2025-Kataloge-Preise/01-Adria-Wohnmobile-DE/Wohnmobile%20Daten%202025.pdf) | 4–5, 10–11, 12–13, 20–21 | `0775495195d9d9ec57ef6fd76f9b2bfb57f6c512186b8bd5041fa9c8081d81ad` |
| [Adria 2025 CH · at25](https://www.wohnmobile-kunz.ch/media/2025-Kataloge-Preise/01-Adria-Campervan-DE/Campervans%20Daten%202025.pdf) | 4, 6 | `18f1bc3de02e5b90d213bbdad290bb7486e0d760e80f1c8a8be913ddffe3e6d3` |
| [Auto-Trail 2023 UK · au23](https://www.auto-trail.co.uk/wp-content/uploads/2023-Auto-Trail-Brochure.pdf) | 7–8 | `5d18ced239348bad6efa0b06e77899574ae8ca0be2a69913b8afe6a3f80a1881` |
| [Bailey 2023 UK · by23](https://www.baileyofbristol.co.uk/wp-content/uploads/2023/02/motorhome-brochure-2023.pdf) | 14 | `124ed469147d6bde803d5b1e199125dc2434a6744ba77da0812a1cef8591613e` |
| [Benimar 2026 DE · be26](https://www.benimar.es/wp-content/uploads/Cat-DE-Benimar2026_WEB.pdf) | 53 | `f2ef6f12ec5c32309a68d84738f8777d6c35ceaa0b7d47b003b1b063a050e73f` |
| [Bürstner 2025 CH · bc25](https://www.buerstner.com/buerstner/downloads/technische-daten/2025/ch-de/ch_de_buerstner_technische-daten_wohnvans_september-2024.pdf) | 6, 44–45 | `68f669f6ce5cc701423a08fcb3e87baf51c0c85cdb08f7c1fedc58794c5fe7a8` |
| [Bürstner 2025 DE · bt25](https://blog.dethleffs.de/buerstner/downloads/technische-daten/2025/de/de_buerstner_technischedaten_wohnmmobile_januar_2025.pdf) | 58–59 | `bd7c3828011546dd2c44f61361c6762275f6ea7d559429e1a82b98fabcfbee7b` |
| [Carado 2020 DE · ca20](https://docs.campingcar-infos.com/docs/Carado/Carado%202020%20InformationsTechniquesPrix%20ALL.pdf) | 15 | `7074f3f6e7d9ca8c6d526a1afc1b264657edfdbba130b7738565c0dd294dbd13` |
| [Carthago 2018 DE · cc18](https://www.camperonline.it/magazine/cataloghi/2018-Carthago-MH-DT.pdf) | 26 | `9cc6d1fdd9a1b4a8af5f0b636bb1f3d77f90fe75f56109f90316152d1e02d4b4` |
| [Challenger 2025 FR · cl25](https://docs.campingcar-infos.com/docs/Challenger/Challenger%202025%20CatalogueTechnique.pdf) | 10 | `1b4934987073ebd7a13eece867143e7a92f38f0f5e936e8f33009345d8c210ea` |
| [Chausson 2019 FR · cf19](https://docs.campingcar-infos.com/docs/Chausson/Chausson%202019%20CaracteristiquesTechniques.pdf) | 6 | `329c21a10ef447499d855c86414fbcc51779134cac7193188b51910ef9c61bc5` |
| [Chausson 2025 DE · ch25](https://gdlcamper.ch/wp-content/uploads/2024/10/Chausson_Technische-Daten-2025.pdf) | 8, 10, 10–11 | `be2a9bcf538e7449cc5e8dabd766f4807cfce21775cf698ee796cda053c0cc18` |
| [Dethleffs 2019 NL · dn19](https://www.noorderzon-campers.nl/wp-content/uploads/2021/01/Dethleffs-Prijslijst-en-technische-gegevens-Kampeerautos-modeljaar-2019.pdf) | 18 | `b8dcf7ed724659dc13d1890dc8441f58eda4981ff349ff74fe5056654899645c` |
| [Dethleffs 2020 NL · dn20](https://www.noorderzon-campers.nl/wp-content/uploads/2021/01/Dethleffs-Prijslijst-en-technische-gegevens-Trend-Edition-modeljaar-2020.pdf) | 3 | `c2658411da3eabe7bf5a04f2b0ac8811b9a84eb3378148b692920344be1efbc7` |
| [Dethleffs 2024 DE · dt24](https://www.dethleffs.at/dethleffs/01_DE/02_pdfs/02_wohnmobile/preisliste-motorcaravans-03-2024_de_deutsch.pdf) | 33, 34, 46, 55 | `2fd00bd6b17fd085611a2a5aef07798db5ef7e25a47571bd09edd3a0f7f584db` |
| [Eriba 2025 DE · er25](https://www.eriba.com/eriba/drucksachen/2025/preislisten/caravans/eriba-caravans-2025-de_ab-01_11_2024.pdf) | 7 | `087a9833616ad4161daee9f13dedbc3faba61992f18b90774e4ee512830684e1` |
| [Fendt 2025 DE · fe25](https://www.fendt-caravan.com/fileadmin/downloads/2025/Fendt-Caravan_Preisliste_2025.pdf) | 6–7 | `9716e3b207326c955442c1ec08311adf5ee863d26c8f62f53185e0ce2d1aa4d1` |
| [Hobby 2026 DE · ho26](https://www.hobby-caravan.de/fileadmin/user_upload/Service/Kataloge/2026/Hobby_Preisliste_WW_2026_DE.pdf) | 4–8 | `50281e358d1cfad6c3950d199bc7a7fb133d7ee371ddc20a05617213cad9a7f2` |
| [Hymer 2012 DE · h12](https://prospektbestellung.toubiz.de/media/prospekt/file/Preisliste_HYMER_Reisemobil_D_2._Auflage_2012_264.pdf) | 7, 22, 30, 31 | `6a176f8f2c5b8fe8fe008e194eaff2985ec521233a29a91bf302279ff0a54a4b` |
| [Hymer 2014 DE · h14](https://prospektbestellung.toubiz.de/media/prospekt/file/12822881_HYMER_RM_Preisliste_D_1_Auflage_2014_264.pdf) | 5, 10, 23, 24 | `970bbfac2c982e55f170a455289120539e0499824daf3cc73dc162d38fffb2c3` |
| [Karmann Mobil 2026 DE · km26](https://www.karmann-mobil.de/wp-content/uploads/2025/09/KA_PL_2025-08_V04_D-internat.pdf) | 10, 11 | `ae0449674a08dde8f42f0e3cb9c0fc34dcc67259d1bd23b968aaacb972979c17` |
| [Knaus 2017 DE · k17](https://docs.campingcar-infos.com/docs/Knaus/Knaus%202017%20DonneesTechniques%20ALL.pdf) | 3–4, 8–9 | `59dab737253ba6adb14db4259526be054b7adcfec0cb00071c35ad0caa40c99b` |
| [Knaus 2021 INT · kw21](https://antoncamp.dk/media/1105/td-knaus-autocamper-tekniske-data-ac.pdf) | 42–43 | `fd32344d09ca7f15c484e9491a660793e8de904d7b10785b982c6b7edf227fd6` |
| [Knaus 2026 DE · kb26](https://caravan-krokor.de/wp-content/uploads/2025/12/knaus-2025-2026_Technische-Daten_preisliste_camper_van_Kastenwagen-1.pdf) | 7–8 | `2ed48fa23eadcda74ec7206e13635094e9ff3bb7a676b9c1dc3fdc2fc9f1b42c` |
| [LMC 2025 AT · lm25](https://www.lmc-caravan.com/lmc/kataloge/mj25/mj25-at/lmc_preisliste_rm_at_mj2025.pdf) | 13–14 | `692a1db13279306d55f1477f783e0449af27742f5474497792d9afa3c712f219` |
| [Malibu 2019 AT · mv19](https://camping-world.at/pdf/AT_PL_Malibu_VAN_2019_2.pdf) | 3 | `8ad23227422e5046e6e2461b6aef5d3c10c11eaf049f52e1576404ec9a7d3c7d` |
| [Pössl 2024 DE · p24de](https://www.duemo-duelmen.de/wp-content/uploads/2025/02/2024_poessl-katalog-web-de.pdf) | 8, 18, 26, 31, 38, 50 | `117941e984faf23cc99571edf78eddc8c735ac634af4c129e4b05d8089cc0715` |
| [Pössl 2025 DE · pp25](https://www.glueck-freizeitmarkt.de/katalogePDFs/p%C3%B6ssl/katalog-poessl-plus-2025.pdf) | 12, 22 | `a30c46fdb6260e1b97e5f54a1d510138a3ab8ec9c1619d4feba50c48f6b480a2` |
| [Roadcar 2021 DE · rc21](https://www.roadcar.de/wp-content/uploads/2021/01/Roadcar_2021_DE_19.pdf) | 3 | `0dfc210dbf2570884464cbdb6731ef1b982aa99e004c53a1863b72ea019abf00` |
| [Roadcar 2025 DE · rp25](https://www.glueck-freizeitmarkt.de/katalogePDFs/p%C3%B6ssl/katalog-poessl-plus-2025.pdf) | 13 | `a30c46fdb6260e1b97e5f54a1d510138a3ab8ec9c1619d4feba50c48f6b480a2` |
| [Roadcar 2025 EN · re25](https://www.poessl-group.de/dokumente/kataloge/mj-2025/roadcar/en/roadcar-katalog-web-en.pdf) | 2–3 | `881b7ec2bc54d05ae2644cfe59f622c7ec0ca387d5708df419a371f29c53fd02` |
| [Sunlight 2016 DE · su16](https://cdn.womoo.de/media/wk/ta/qy/sunlight-teilintegriert-preisliste-2016.pdf) | 2, 3 | `2eaaa8ea08960c0550a92d84e568a7fa5b61a7c129f48a730f05c2d11eec7065` |
| [Sunlight 2024 DE · sun24](https://windisch-wohnmobile.de/wp-content/uploads/2024/03/Sunlight-Kat-RM-2024-DE.pdf) | 11 | `4f07edcb66ce8ebf958b2325cf68b0dd1318ed5359d8e8b7b38468da18a48519` |
| [Sunlight 2025 DE · sun25](https://seltenhofer.de/katalogePDFs/kastenwagen/sunlight/preisliste-sunlight-camper-vans-2025.pdf) | 4–5 | `e9021f6ba88ef5ed8ba0939cf8adceb2bdc136bf1199bc6f270ef75b23dda96e` |
| [Swift 2023 UK · sp23](https://www.swiftgroup.co.uk/media/3zndhhrs/sprite-alpine-2-swift-nec-oct-2022.pdf) | 2 | `afe9c8c3403dfb3f6ae82ef94633e0d2ead5404d91d57977897ec024fd6f8cd8` |
| [Swift 2024 UK · sw24](https://www.swiftgroup.co.uk/media/qc0nr2sy/swift-motorhomes-2024.pdf) | 29–30 | `ec15d08a57c4c02aa9dd8381a851e20ee45056141db47e51dee3b3b87f4a8e1a` |
| [Volkswagen 2020 DE · vw20](https://blog.le-parnass.com/catalogue_pdf/vw_california6.1_spec_2019_g.pdf) | 8–34, 32–34 | `19dfe5fe785192ba87cba205099ed23c506702f5b0459b781fc7f30c0303aa21` |
| [Volkswagen 2024 NZ · vw24](https://www.continentalcars.co.nz/assets/uploads/2020/05/Grand-California-MY24-Spec-Sheet-March-1.pdf) | 2 | `e20104247d70e598ebe224167cbd019129267477dc5a0fa01d8791c2fe158eb5` |
| [Weinsberg 2023 DE · wc23](https://travel-cars.ru/wp-content/uploads/2022/12/Prajs-list-CamperVan-weinsberg-2022-2023-de.pdf) | 6–7, 19–20 | `3f6aa681487a485deacbdfe9c0331a7216d3a5d37860ebb8e328911d3ef29fc6` |
| [Weinsberg 2025 DE · wo25](https://weinsberg.com/fileadmin/media/mj2024-2025/global/service/kataloge-preislisten/preislisten/kta-weinsberg-2024-2025-preisliste-ww-de-de.pdf) | 9–10 | `9d8136b2cef62caf7508982c2c4809669d9ac2850e256ffa8500054ff55cbd82` |
| [Weinsberg 2026 DE · wm26](https://caravan-krokor.de/wp-content/uploads/2025/12/weinsberg-2025-2026_Technische_Daten-_Preisepreisliste-Wohnmobile-1.pdf) | 7 | `80b443e5804a86063834568ee8e664099e00f989001554307cf10d8b39a85e51` |
| [Westfalia 2017 DE · wc17](https://www.westfalia-fan.de/images/Westfalia_Campingbus_Mobile/Columbus/Katalog_Columbus_D_2017_FIN.pdf) | 30 | `cb4ac2c5c8b3e2c1607b1f911c03e6b711259d0c3717a65dae524c3dbbad2d93` |
| [Westfalia 2020 DE · wa20](https://womo-eder.de/wp-content/uploads/2020/02/Katalog_Westfalia_Amundsen2020.pdf) | 26 | `1698f9e7967dd402a392a6530d23e14b4d1141d0ee46942ff8edecdc302b65cb` |
| [Westfalia 2020 DE · wc20](https://www.autolarocca.ch/wp-content/uploads/2019/10/Broschuere-Westfalia-Columbus-DE.pdf) | 32 | `87e9b1a8b8727678445f266eba68da114df3684a1c141521d3e7225b2ce9b3b1` |
| [Westfalia 2026 DE · wc26](https://womo-eder.de/wp-content/uploads/2025/09/Westfalia_Preisliste_COLUMBUS_2026.pdf) | 2–4 | `cbc55654317148e44e0bc3685599c9c6c11bc53473f44a6c307b0f89a6f8bc65` |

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
