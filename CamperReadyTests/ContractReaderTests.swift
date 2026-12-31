import XCTest
import UIKit
@testable import CamperReady

final class ContractReaderTests: XCTestCase {
    func testFourLanguagesAndReview() throws {
        let lines = ["Kaution: 1.500,00 €\nFahrzeughöhe 3,04 m\nRückgabe 24.05.2027 10:00",
                     "Return location: West Depot\nFuel policy: Full to full\nSecurity deposit £900",
                     "Kilométrage inclus : 200 km par jour\nLargeur 2,35 m",
                     "Pechhulp +31 12345678\nLengte 6,20 m"]
        let items = ContractParser.parse(lines)
        XCTAssertEqual(Set(items.map(\.field)), Set(ContractField.allCases))
        let deposit = try XCTUnwrap(items.first { $0.field == .deposit })
        let other = try XCTUnwrap(items.last { $0.field == .deposit })
        XCTAssertNotEqual(deposit.id, other.id)
        XCTAssertEqual(other.page, 2)
        var guide = RentalGuide()
        guide.dimensions = "manual"
        guide.setDetail("old", for: .deposit)
        var review = ContractReview(options: items)
        XCTAssertFalse(review.canSave)
        XCTAssertEqual(review.applying(to: guide), guide)
        review.choose(deposit, enabled: true)
        review.choose(other, enabled: true)
        XCTAssertEqual(review.selected.count, 1)
        XCTAssertEqual(review.applying(to: guide).detail(.deposit), "£900")
        XCTAssertEqual(review.applying(to: guide).dimensions, "manual")
        XCTAssertEqual(review.applying(to: guide).detail(.height), "")
    }

    func testReviewCountsDistinctFieldsAndRequiresConfirmationAfterEdits() {
        let options = ContractParser.parse(["Kaution 500 €", "Kaution 700 €", "Fahrzeughöhe 3,04 m"])
        var review = ContractReview(options: options)
        XCTAssertEqual(review.fieldCount, 2)
        XCTAssertEqual(review.missing.count, 7)
        XCTAssertTrue(review.missing.contains(.returnTime))
        guard let first = options.first else { return XCTFail("Missing candidates") }
        review.choose(first, enabled: true)
        XCTAssertTrue(review.canSave)
        review.options[0].value = "900 €"
        XCTAssertFalse(review.canSave)
        XCTAssertEqual(review.applying(to: RentalGuide()), RentalGuide())
        review.choose(review.options[0], enabled: true)
        XCTAssertEqual(review.applying(to: RentalGuide()).detail(first.field), "900 €")
    }

    func testDiscardedScannerRowsCannotReadOrChangeANewDocument() {
        let item = ContractSuggestion(field: .height, page: 0, evidence: "", value: "3.04 m")
        var review = ContractReview(options: [item])
        let first = review.sessionID
        review.choose(item, enabled: true)
        XCTAssertTrue(review.edit(item.id, in: first, value: "3.15 m"))
        XCTAssertFalse(review.canSave)
        XCTAssertEqual(review.current(item.id, in: first)?.value, "3.15 m")
        review = ContractReview()
        XCTAssertNil(review.current(item.id, in: first))
        XCTAssertFalse(review.edit(item.id, in: first, value: "delayed input"))
        review = ContractReview(options: [item])
        review.choose(item, enabled: true)
        XCTAssertNil(review.current(item.id, in: first))
        XCTAssertFalse(review.edit(item.id, in: first, value: "delayed input"))
        XCTAssertEqual(review.selected.first?.value, "3.04 m")
    }

    func testManualEntryCannotReplaceStoredValueWithWhitespace() {
        var guide = RentalGuide()
        guide.setDetail("West", for: .returnPlace)
        let option = ContractSuggestion(field: .returnPlace, page: 0, evidence: "", value: "  ")
        var review = ContractReview(options: [option])
        review.choose(option, enabled: true)
        XCTAssertFalse(review.canSave)
        XCTAssertEqual(review.applying(to: guide), guide)
    }

    func testRejectsUnrelatedAndAmbiguousValues() {
        let input = "Deposit: £200\nBreite 2.5\nKaution: 300 EUR Rückgabe: 12:00\nLength: 3 days\nName: Test\nFreikilometer: extra"
        XCTAssertTrue(ContractParser.parse([input]).isEmpty)
        let amount = ContractParser.parse(["Höhe der Kaution 500 €"])
        XCTAssertEqual(amount.map(\.field), [.deposit])
        XCTAssertEqual(amount.first?.value, "500 €")
        XCTAssertTrue(ContractParser.parse(["Kaution:", "500 EUR"]).isEmpty)
        XCTAssertEqual(ContractParser.parse(["Rückgabezeit:\n12:30"]).first?.value, "12:30")
    }

    func testLegacyRental() throws {
        var guide = RentalGuide()
        guide.returnInfo = "Keep this"
        let bytes = try JSONEncoder().encode(guide)
        XCTAssertNil(try JSONDecoder().decode(RentalGuide.self, from: bytes).contract)
        guide.setDetail("200 km / Tag", for: .mileage)
        let stored = try JSONDecoder().decode(RentalGuide.self, from: JSONEncoder().encode(guide))
        XCTAssertEqual(stored.detail(.mileage), "200 km / Tag")
        XCTAssertEqual(stored.returnInfo, "Keep this")
    }

    @MainActor
    func testImageAndMixedPDF() async throws {
        let rect = CGRect(x: 0, y: 0, width: 820, height: 190)
        let draw = {
            ("Vehicle height: 3.04 m" as NSString).draw(at: CGPoint(x: 30, y: 40),
                withAttributes: [.font: UIFont.systemFont(ofSize: 56), .foregroundColor: UIColor.black])
        }
        let image = UIGraphicsImageRenderer(bounds: rect).image { renderer in
            UIColor.white.setFill()
            renderer.fill(rect)
            draw()
        }
        let pages = try await ContractReader.photo(XCTUnwrap(image.pngData()))
        XCTAssertEqual(ContractParser.parse(pages).first?.field, .height, pages.description)
        let pdf = UIGraphicsPDFRenderer(bounds: rect).pdfData { context in
            context.beginPage()
            ("Kaution: 800 EUR" as NSString).draw(at: .zero, withAttributes: [.font: UIFont.systemFont(ofSize: 28)])
            context.beginPage()
            image.draw(in: rect)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        try pdf.write(to: url)
        let texts = try await ContractReader.file(url)
        let proposals = ContractParser.parse(texts)
        XCTAssertEqual(proposals.map(\.field), [.deposit, .height], texts.description)
        XCTAssertEqual(proposals.map(\.page), [1, 2])
        let long = UIGraphicsPDFRenderer(bounds: rect).pdfData { context in
            for _ in 0...ContractReader.maxPages { context.beginPage() }
        }
        XCTAssertThrowsError(try ContractReader.pdf(long))
    }

    func testDepositsInsideClauses() {
        let pages = ["3.2 Eine Kaution in Höhe von £ 1.350 ist zu hinterlegen.",
                     "Die Sicherheit (Kaution) in Höhe von 900,00 Euro ist fällig.",
                     "We require a security deposit of\n£850.00 to cover damage.",
                     "La caution de Frs. 2’400.- doit être versée.",
                     "Voor de camper geldt een waarborgsom van € 1.200,00.\n• Waarborgsom: € 1.200,--"]
        let items = ContractParser.parse(pages)
        XCTAssertEqual(items.map(\.value), ["£ 1.350", "900,00 Euro", "£850.00", "Frs. 2’400.-", "€ 1.200,00"])
        XCTAssertEqual(items.map(\.page), [1, 2, 3, 4, 5])
        XCTAssertTrue(items[2].evidence.contains("\n"))
    }

    func testIgnoresAmbiguousPricesAndUnrelatedCharges() {
        let examples = ["Kaution: 1.250 Euro (bzw. reduziert auf 350 €)", "Kaution: 600 € oder 800 €",
                        "Security deposit of £500 to £900", "Kaution: ____ EUR\nSelbstbeteiligung 999 €",
                        "Kaution wird nach 10 Tagen erstattet. Bearbeitungsgebühr 20 €",
                        "Ohne Kaution von 900 Euro", "A booking deposit of £100", "No security deposit of £500",
                        "Selbstbeteiligung in Höhe von 750 Euro", "Kaution je Tag: 250 €", "Kaution: € XXX",
                        "Die Reinigung kostet 75 €, falls nicht vollgetankt zurückgegeben wird.",
                        "Zusätzlich 300 km für 60 €", "Kilometer inklusive\nServicekosten 125 €"]
        for example in examples {
            XCTAssertTrue(ContractParser.parse([example]).isEmpty, example)
        }
    }

    func testKeepsMileageLimitsAndUnits() {
        let items = ContractParser.parse(["Tagespreis inklusive 180 km/Tag",
            "Inbegrepen 1500 km per week, 250 km per dag.",
            "Bij onze campers zijn 1400 kilometer per week vrij, daarna € 0,40 per kilometer.",
            "Our prices include:\n• 180 miles in the UK per hired day (example: 360 miles)",
            "Mileage limited to 600 miles for up to 5 nights, 1300 for stays longer than 5 nights.",
            "200 km/Tag frei (oder nach Vereinbarung)"])
        XCTAssertEqual(items.map(\.value), ["180 km/Tag", "1500 km per week, 250 km per dag",
            "1400 kilometer per week vrij", "180 miles in the UK per hired day",
            "600 miles for up to 5 nights, 1300 for stays longer than 5 nights", "200 km/Tag frei (oder nach Vereinbarung)"])
    }

    func testFuelReturnsAndSplitColumns() {
        let items = ContractParser.parse(["Der Wagen muss vollgetankt zu-\n4. Andere Spalte\nrückgebracht werden.",
            "Der Kunde bringt es vollgetankt\nmit AdBlue und Diesel zurück.",
            "The van must be returned with the same level of fuel.",
            "Il doit être rendu avec le plein de carburant.",
            "De bus moet met een volle brandstoftank worden ingeleverd."])
        XCTAssertEqual(items.map(\.field), Array(repeating: .fuel, count: 5))
        XCTAssertEqual(items.first?.value, "muss vollgetankt zurückgebracht werden")
        XCTAssertTrue(items[1].value.contains("AdBlue"))
        XCTAssertTrue(ContractParser.parse(["Der Wagen muss vollgetankt zu-", "rückgebracht werden."]).isEmpty)
    }

    func testReturnWindowsKeepBoundaries() {
        let items = ContractParser.parse(["Abholung um 16.00 Uhr. Rückgabe am letzten Tag bis spätestens 09.30 Uhr.",
            "At our depot. Return time is between 9:00 am and 10:30 am.",
            "Merci de ramener le véhicule le : avant 09h30"])
        XCTAssertEqual(items.map(\.value), ["am letzten Tag bis spätestens 09.30 Uhr",
                                            "between 9:00 am and 10:30 am", "avant 09h30"])
    }

    func testPrintedDefaultsAcrossRows() {
        let forms = ["Kautionshöhe:\nfolgenden Betrags zu leisten ist.\n€ 1.800,\n-",
                     "Huurperiode eindigt op ……\n-\n……\n- 202…\n- om 09:00*\nuur\n*tenzij anders overeengekomen"]
        let items = ContractParser.parse(forms)
        XCTAssertEqual(items.map(\.value), ["€ 1.800,-", "09:00* uur"])
        XCTAssertTrue(items.last?.evidence.contains("tenzij") == true)
    }

    @MainActor
    func testLongTextPDFAndHardLimit() throws {
        func document(_ count: Int) -> Data {
            UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 400, height: 100)).pdfData { context in
                for index in 1...count {
                    context.beginPage()
                    ("Kaution: \(index + 200) EUR" as NSString).draw(at: .zero, withAttributes: [.font: UIFont.systemFont(ofSize: 20)])
                }
            }
        }
        let pages = try ContractReader.pdf(document(ContractReader.maxPDFPages))
        XCTAssertEqual(pages.count, 60)
        XCTAssertEqual(ContractParser.parse(pages).last?.page, 60)
        XCTAssertThrowsError(try ContractReader.pdf(document(61)))
    }

    func testIsolatedCurrencySymbolIsUnsafeOnlyForOCR() {
        let text = "A security deposit of\n€825.00."
        let isolated = ContractPage(text, verifiedDeposits: ["€825"])
        XCTAssertTrue(ContractParser.parse([isolated]).isEmpty)
        XCTAssertEqual(ContractParser.parse([text]).first?.value, "€825.00")
        let spelled = ContractPage("A security deposit of\nGBP 825", verifiedDeposits: ["gbp825"])
        XCTAssertEqual(ContractParser.parse([spelled]).first?.value, "GBP 825")
    }

    func testOCRRequiresAgreementOnAmountAndCurrency() {
        let text = "Security deposit of £950\nHeight 3.14 m"
        for other in ["€950", "$950", "£960"] {
            let page = ContractPage(text, verifiedDeposits: [ContractParser.depositKey(other)])
            XCTAssertEqual(ContractParser.parse([page]).map(\.field), [.height])
        }
        let page = ContractPage(text, verifiedDeposits: [ContractParser.depositKey("£ 950.00")])
        XCTAssertEqual(ContractParser.parse([page]).map(\.field), [.deposit, .height])
    }
}

#if targetEnvironment(simulator) && PUBLIC_CONTRACT_TESTS
import PDFKit

// Optional offline pass. The public files are never bundled or fetched by the test target.
extension ContractReaderTests {
    func testPublicPDFs() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let manifest = try String(contentsOf: root.appendingPathComponent("Docs/Vertragstest.tsv"), encoding: .utf8)
        let rows = manifest.split(whereSeparator: \.isNewline)
        XCTAssertEqual(rows.count, 14)
        let photos = ["paul": 2, "mcrent": 1, "camper": 2, "meca": 3, "campercar": 1, "york": 1,
                      "coast": 1, "roadsurfer": 11, "nova": 1, "pervenio": 2, "dream": 1]
        for row in rows {
            let columns = row.components(separatedBy: "\t")
            guard columns.count == 5 else { return XCTFail("Invalid contract manifest") }
            let name = columns[0]
            let url = root.appendingPathComponent(".build/contracts/\(name).pdf")
            let pages = try await ContractReader.file(url)
            let items = await ContractReader.suggestions(in: pages)
            XCTAssertEqual(String(pages.count), columns[3], name)
            XCTAssertEqual(items.map { "\($0.page):\($0.field.rawValue)" }.joined(separator: ","), columns[4], name)
            guard let pageNumber = photos[name] else { continue }
            let document = try XCTUnwrap(PDFDocument(url: url))
            let page = try XCTUnwrap(document.page(at: pageNumber - 1))
            let rect = page.bounds(for: .cropBox)
            let size = CGSize(width: rect.width * 2500 / rect.height, height: 2500)
            let image = withExtendedLifetime(document) { page.thumbnail(of: size, for: .cropBox) }
            let scan = try await ContractReader.photo(XCTUnwrap(image.jpegData(compressionQuality: 0.94)))
            let readings = ContractParser.parse(scan)
            print("PHOTO", name, pageNumber, readings.map { "\($0.field.rawValue)=\($0.value)" })
            for reading in readings where reading.field == .deposit {
                let key = ContractParser.depositKey(reading.value)
                XCTAssertTrue(items.contains {
                    $0.field == .deposit && $0.page == pageNumber && ContractParser.depositKey($0.value) == key
                }, name)
            }
        }
    }
}
#endif

extension ContractReaderTests {
    @MainActor
    func testPrintedFormWithSeparateAnswerLayer() throws {
        let pdf = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 640, height: 360)).pdfData { context in
            context.beginPage()
            let printCell: (String, CGFloat, CGFloat) -> Void = { text, x, y in
                (text as NSString).draw(at: CGPoint(x: x, y: y),
                                        withAttributes: [.font: UIFont.systemFont(ofSize: 16)])
            }
            printCell("Abholung", 10, 40)
            printCell("Fahrzeugrückgabe4", 10, 75)
            printCell("Kaution", 10, 110)
            printCell("540 EUR", 220, 110)
            printCell("14:40", 360, 40)
            printCell("09:25", 360, 75)
            printCell("26.09.2028", 220, 75)
            printCell("19.09.2028", 220, 40)
        }
        let pages = try ContractReader.pdf(pdf)
        let returns = ContractParser.parse(pages).filter { $0.field == .returnTime }
        XCTAssertEqual(returns.map(\.value), ["26.09.2028 09:25"])
    }

    func testTableReturnsOverridePrintedWindows() {
        let page = ContractPage("Rückgabe am letzten Tag bis spätestens 10.30 Uhr.",
            visualRows: ["1. Tag 04.03.2028 16:00", "Letzter Tag 12.03.2028 08:15"])
        let items = ContractParser.parse([page])
        XCTAssertEqual(items.map(\.value), ["12.03.2028 08:15"])
        XCTAssertTrue(items.first?.evidence.contains("Letzter Tag") == true)
        XCTAssertEqual(ContractParser.parse(["Termine Fahr zeug rück gabe 3 19.03.2028 11:15"]).first?.value,
                       "19.03.2028 11:15")
    }

    func testFullReturnWindowsProduceOneSuggestion() {
        for (row, value) in [
            ("Rückgabe 05.05.2027 12:00 Uhr", "05.05.2027 12:00 Uhr"),
            ("Rückgabe 10.01.2027 09:00 bis 11:00", "10.01.2027 09:00 bis 11:00"),
            ("Letzter Tag 01.08.2027 11:00 – 14:00", "01.08.2027 11:00 – 14:00"),
            ("Return 12/06/2027 10:15 AM", "12/06/2027 10:15 AM")
        ] {
            XCTAssertEqual(ContractParser.parse([row]).map(\.value), [value], row)
        }
    }

    func testDimensionsInOneRowKeepTheirUnits() {
        let results = ContractParser.parse(["Height: 294 cm •Width: 2.15 m Length: 6200 mm"])
        XCTAssertEqual(results.map(\.field), [.height, .width, .length])
        XCTAssertEqual(results.map(\.value), ["294 cm", "2.15 m", "6200 mm"])
        XCTAssertTrue(ContractParser.parse(["Höhe: 2,35 m Höhe: 2,45 m"]).isEmpty)
    }

    func testIgnoresUnrelatedRows() {
        let pages = ["Fahrzeugübernahme³ 06.03.2028 13:15\nFahrzeugrückgabe4\nSelbstbeteiligung 1200 €",
                     "Km départ / arrivée / total : 31800\nDestination prévue : Lyon",
                     "Huurperiode gaat in 08-06-2028 om 15:00 uur\nAfhaaladres: Den Haag",
                     "Mieter 0000 12345\nVoraussichtliche Fahrleistung (in km): 2200",
                     "La prise en charge du camping-car se fait exclusivement à l'adresse suivante :\n12 rue Départ, Paris",
                     "Chiffres) :\n… euros ( 650 €\nFrais de location"]
        for page in pages { XCTAssertTrue(ContractParser.parse([page]).isEmpty, page) }
    }

    func testBookingLimitsAndPickupAreDistinct() {
        let rows = ["De overeengekomen huurperiode is van zaterdag 01-07 t/m vrijdag 07-07 2028",
                    "Aantal vrije km voor de gehele boeking is : 1300 km",
                    "Termijn aanbetaling: € 350"]
        let items = ContractParser.parse([rows.joined(separator: "\n")])
        XCTAssertEqual(items.map(\.value), ["07-07 2028", "1300 km voor de gehele boeking"])
        XCTAssertEqual(ContractParser.parse(["Nombre de km défini par le contrat : 2420"]).first?.value, "2420 km")
    }

    func testDailyAllowanceAndTotalStayTogether() {
        let terms = "( 350 km) par jour,\nPour un total\n( 2450 km) pendant toute la location"
        XCTAssertEqual(ContractParser.parse([terms]).map(\.value), ["350 km par jour, 2450 km au total"])
        XCTAssertTrue(ContractParser.parse(terms.components(separatedBy: "\n")).isEmpty)
    }
}

#if targetEnvironment(simulator) && FILLED_CONTRACT_TESTS
import PDFKit
extension ContractReaderTests {
    func testFilledContracts() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folder = root.appendingPathComponent(".build/contracts/filled")
        let manifest = try String(contentsOf: root.appendingPathComponent("Docs/Buchungstest.tsv"), encoding: .utf8)
        let rows = manifest.split(whereSeparator: \.isNewline).map { $0.components(separatedBy: "\t") }
        guard rows.count == 23, rows.allSatisfy({ $0.count == 5 }) else { return XCTFail("Invalid booking manifest") }
        for (index, batch) in ["A", "B"].enumerated() {
            for name in Set(rows.map { $0[0] }).sorted() {
                let key = name + "-" + batch
                let url = folder.appendingPathComponent(key + ".pdf")
                let pages = try await ContractReader.file(url)
                let items = await ContractReader.suggestions(in: pages)
                let checks = rows.filter { $0[0] == name }
                print("FICTION",key, items.map { "\($0.page):\($0.field.rawValue)=\($0.value)" })
                func check(_ candidates: [ContractSuggestion], mode: String) {
                    for row in checks {
                        let found = candidates.filter { String($0.page) == row[1] && $0.field.rawValue == row[2] }
                        XCTAssertEqual(found.map(\.value), [row[3 + index]], "\(mode) \(key) \(row[2])")
                    }
                    if name == "nova" { XCTAssertFalse(candidates.contains { $0.field == .deposit }) }
                }
                check(items, mode: "PDF")
                guard index == 0 else { continue }
                let document = try XCTUnwrap(PDFDocument(url: url))
                var scans = Array(repeating: ContractPage(""), count: pages.count)
                for number in Set(checks.compactMap { Int($0[1]) }).sorted() {
                    let page = try XCTUnwrap(document.page(at: number - 1))
                    let rect = page.bounds(for: .cropBox)
                    let size = CGSize(width: rect.width * 2500 / rect.height, height: 2500)
                    let image = withExtendedLifetime(document) { page.thumbnail(of: size, for: .cropBox) }
                    let data = try XCTUnwrap(image.jpegData(compressionQuality: 0.94))
                    scans[number - 1] = try await ContractReader.photo(data)[0]
                }
                let readings = ContractParser.parse(scans)
                print("PICTURE",key,readings.map { "\($0.page):\($0.field.rawValue)=\($0.value)" })
                check(readings, mode: "JPEG")
            }
        }
    }
}
#endif

#if targetEnvironment(simulator) && SCANNER_EVALUATION
// Local fixtures only. Do not copy document text, crops or customer data to the repository.
extension ContractReaderTests {
    func testScannerEvaluation() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folder = root.appendingPathComponent(".build/scanner")
        let input = folder.appendingPathComponent("cases")
        let logs = folder.appendingPathComponent("logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        let files = try FileManager.default.contentsOfDirectory(atPath: input.path)
            .filter { $0.hasSuffix(".pdf") || $0.hasSuffix(".jpg") }.sorted()
        XCTAssertFalse(files.isEmpty)
        for file in files {
            let url = input.appendingPathComponent(file)
            let pages: [ContractPage]
            if file.hasSuffix(".pdf") { pages = try await ContractReader.file(url) }
            else { pages = try await ContractReader.photo(Data(contentsOf: url)) }
            let items = await ContractReader.suggestions(in: pages)
            let proposals = items.map { item -> [String:Any] in
                ["key": item.field.rawValue, "value": item.value, "page": item.page, "ml": item.inferred,
                 "review": item.needsReview, "crop": item.preview != nil]
            }
            let record: [String:Any] = ["file":file, "items": proposals, "text": pages.map(\.text)]
            try JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted,.sortedKeys])
                .write(to: logs.appendingPathComponent(file+".json"),options:.atomic)
            print("SCANNED", file, items.count)
            XCTAssertTrue(items.allSatisfy { $0.preview != nil })
        }
    }
}
#endif

extension ContractReaderTests {
    func testLocalModelSeparatesPickupAndReturn() {
        XCTAssertEqual(ContractIntelligence.predict("Datum der Fahrzeugrückgabe"), .end)
        XCTAssertEqual(ContractIntelligence.predict("Fahrzeugübernahme"), .start)
        XCTAssertEqual(ContractIntelligence.predict("booking deposit"), .other)
        XCTAssertNil(ContractIntelligence.predict("XYZ"))
        let pages = ["Miete ab 01.04.2028 Uhrzeit 15:00\nMiete bis Datum 08.04.2028 Uhrzeit 09:45",
                     "En eindigt op 12-09-2028 om 17.00 uur",
                     "Le client s’engage à ramener le véhicule le 19.09.2028 10h15",
                     "Hire ends 04/10/2028 11:15"]
        let items = ContractParser.parse(pages)
        XCTAssertEqual(items.map(\.value), ["08.04.2028 09:45", "12-09-2028 17.00", "19.09.2028 10h15", "04/10/2028 11:15"])
        XCTAssertTrue(items.allSatisfy(\.inferred))
    }

    func testNoTransferFromWrongColumnOrInvalidDate() {
        for line in ["Miete bis 31.02.2029 08:15", "Hire ends 22/06/2029 08:00 or 10:00",
                     "Rückzahlung der Kaution 75 CHF", "Mietbeginn 08.03.2028 14:30",
                     "Kaution pro Tag 18 €", "Booking deposit £175", "Extras CHF 75",
                     "Ohne Mietkaution 490 EUR", "Rückgabe der Kaution 15.04.2028"] {
            XCTAssertTrue(ContractParser.parse([line]).isEmpty, line)
        }
        let page = ContractPage("Fahrzeugübernahme 10.02.2028\nFahrzeugrückgabe 14:00\n15.02.2028\n09:45", verifiedDeposits: [])
        XCTAssertTrue(ContractParser.parse([page]).isEmpty)
    }

    func testRecognizedDatesRequireSecondPhotoReading() {
        var page = ContractPage("Rückgabe 24.05.2027 10:00", verifiedDeposits: [])
        page.verifiedReturns = ["24.05.2027 16:00"]
        XCTAssertTrue(ContractParser.parse([page]).isEmpty)
        page.verifiedReturns = ["24.05.2027 10:00"]
        XCTAssertEqual(ContractParser.parse([page]).first?.value, "24.05.2027 10:00")
    }

    @MainActor
    func testReviewIncludesCroppedOriginalAndFlagsConflicts() async throws {
        let pdf = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 420, height: 640)).pdfData { context in
            for value in ["850", "950"] {
                context.beginPage()
                ("Kaution: \(value) EUR" as NSString).draw(at: CGPoint(x: 12, y: 140),
                                                            withAttributes: [.font: UIFont.systemFont(ofSize: 16)])
            }
        }
        let pages = try ContractReader.pdf(pdf)
        let items = await ContractReader.suggestions(in: pages)
        XCTAssertEqual(items.count, 2)
        XCTAssertTrue(items.allSatisfy(\.needsReview))
        for item in items {
            let image = try XCTUnwrap(UIImage(data: XCTUnwrap(item.preview)))
            XCTAssertLessThan(image.size.height, image.size.width)
        }
        XCTAssertFalse(ContractReview(options: items).canSave)
    }
}

extension ContractReaderTests {
    func testDeadlinesAndIncompleteLabels() {
        let cases = ["Termin für die Fahrzeugrückgabe 05.04.2030 bis 11:15 Uhr",
                     "Hire ends 04/11/2031 by 09:00"]
        XCTAssertEqual(ContractParser.parse(cases).map(\.value), ["05.04.2030 bis 11:15", "04/11/2031 by 09:00"])
        XCTAssertTrue(ContractParser.parse(["Lieu de retour convenu :\n(voir le contrat)"]).isEmpty)
        let pair = "Heure de retour convenue : 09h30 Lieu de retour convenu : 22 rue Exemple, Nice"
        let found = ContractParser.parse([pair])
        XCTAssertEqual(found.map(\.value), ["09h30", "22 rue Exemple, Nice"])
        XCTAssertTrue(ContractParser.parse(["Montant : 75 EUR"]).isEmpty)
        let deposit = "Un dépôt de garantie a été remis au propriétaire (espèces) Montant : 1200 EUR"
        XCTAssertEqual(ContractParser.parse([deposit]).map(\.value), ["1200 EUR"])
    }

    func testTwoPeriodsDoNotCollapseToOneRate() {
        let terms = "In de huurprijs inbegrepen 1800 kilometer per weekverhuur, 850km voor weekend of\nmidweek. Extra kosten."
        XCTAssertEqual(ContractParser.parse([terms]).map(\.value), ["1800 kilometer per weekverhuur, 850km voor weekend of midweek"])
        XCTAssertEqual(ContractParser.parse(["Duur van de huur\nVanaf 06/06/2030 tot 13/06/2030."]).map(\.value), ["13/06/2030"])
    }
}

extension ContractReaderTests {
    func testSplitDateAndClockStopAtOtherColumns() {
        let form = "Rückgabedatum: 22.09.2031 Total Anzahl Personen: 5\nRückgabezeit: 11:15 Namen Zusatzfahrer:"
        XCTAssertEqual(ContractParser.parse([form]).map(\.value), ["22.09.2031 11:15"])
        XCTAssertTrue(ContractParser.parse(["Rückgabezeit: 11:15 Namen Zusatzfahrer: Test"]).isEmpty)
        let hire = "DATE OF HIRE: FROM: 01/06/2031 TO: 08/06/2031\nCOLLECT/RETURN: TIME: 15:10 TIME: 09:00"
        XCTAssertEqual(ContractParser.parse([hire]).map(\.value), ["08/06/2031 09:00"])
        let period = "Période de location : 03.08.2031 14h30 - 17.08.2031 11h30"
        XCTAssertEqual(ContractParser.parse([period]).map(\.value), ["17.08.2031 11h30"])
    }

    func testDeclaredUnitsAndDimensionOrder() {
        let layout = "Masse (L x B x 6,32 m x 2,19 m x 2,91 m\nH):"
        let found = ContractParser.parse([layout])
        XCTAssertEqual(found.map(\.field), [.length, .width, .height])
        XCTAssertEqual(found.map(\.value), ["6,32 m", "2,19 m", "2,91 m"])
        XCTAssertTrue(ContractParser.parse(["6,32 m x 2,19 m x 2,91 m"]).isEmpty)
        XCTAssertEqual(ContractParser.parse(["Kaution (in CHF): 1450"]).map(\.value), ["CHF 1450"])
        XCTAssertTrue(ContractParser.parse(["Kaution (in CHF): 1450 oder 550"]).isEmpty)
        XCTAssertEqual(ContractParser.parse(["Kilométrage /semaine : 1400 km"]).first?.value, "1400 km/semaine")
    }
}
