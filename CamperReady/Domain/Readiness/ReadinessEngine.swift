import Foundation

struct ReadinessDimensionResult: Identifiable {
    let id = UUID()
    let title: String
    let status: ReadinessStatus
    let summary: String
    let reasons: [String]
    let nextAction: String?
}

struct DashboardSnapshot {
    let vehicleName: String
    let nextTripTitle: String
    let overallStatus: ReadinessStatus
    let overallHeadline: String
    let openItemsCount: Int
    let dimensions: [ReadinessDimensionResult]
    let blockingItems: [String]
}

enum ReadinessStatus: Int, Comparable, Codable {
    case green = 0
    case yellow = 1
    case red = 2

    static func < (lhs: ReadinessStatus, rhs: ReadinessStatus) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .green: L("Bereit")
        case .yellow: L("Achtung")
        case .red: L("Nicht bereit")
        }
    }

    var compactTitle: String {
        switch self {
        case .green: L("Bereit")
        case .yellow: L("Prüfen")
        case .red: L("Blockiert")
        }
    }
}

struct WeightContributor: Identifiable {
    let id = UUID()
    let label: String
    let weightKg: Double
}

struct WeightAssessmentInput {
    let vehicleName: String
    let gvwrKg: Double?
    let baseWeightKg: Double?
    let freshWaterCapacityL: Double?
    let gasBottleCount: Int
    let gasBottleSizeKg: Double?
    let gasBottleFillPercent: Double
    let packingItems: [WeightContributor]
    let passengers: [WeightContributor]
    let freshWaterLiters: Double
    let rearCarrierLoadKg: Double
    let roofLoadKg: Double
    let extraLoadKg: Double
    let bikesOnRearCarrier: Bool
    let hasMeasuredAxleValues: Bool
    let frontAxleMeasuredKg: Double?
    let rearAxleMeasuredKg: Double?
    var greyWaterLiters: Double = 0
    var hasLoadRecord = true
}

struct WeightAssessmentOutput {
    let status: ReadinessStatus
    let estimatedGrossWeightKg: Double?
    let remainingMarginKg: Double?
    let summary: String
    let warnings: [String]
    let nextAction: String?
    let contributors: [WeightContributor]
    let axleRisk: LoadRiskLevel
    let waterComparisonDeltaKg: Double
}

enum ReadinessEngine {
    static func buildDashboard(
        vehicle: VehicleProfile?,
        nextTrip: Trip?,
        weight: WeightAssessmentOutput,
        documents: [DocumentRecord],
        maintenance: [MaintenanceEntry],
        checklists: [ChecklistRun],
        checklistItems: [ChecklistItemRecord],
        costs: [CostEntry],
        now: Date = .now,
        currentOdometerKm: Double? = nil
    ) -> DashboardSnapshot {
        let legal = evaluateLegal(documents: documents, now: now)
        let maintenanceDimension = evaluateMaintenance(entries: maintenance, now: now, currentOdometerKm: currentOdometerKm)
        let waterWinter = evaluateWaterWinter(checklists: checklists.filter { $0.tripID == nextTrip?.id && $0.mode == .departure }, items: checklistItems, now: now)
        let costsDimension = evaluateCosts(costs: costs, tripID: nextTrip?.id)
        let weightDimension = ReadinessDimensionResult(
            title: L("Gewicht"),
            status: weight.status,
            summary: weight.summary,
            reasons: weight.warnings,
            nextAction: weight.nextAction
        )

        let dimensions = [weightDimension, legal, maintenanceDimension, waterWinter, costsDimension]
        let departureChecks = dimensions.filter { $0.metadata.action != .costs }
        let overallStatus = departureChecks.map(\.status).max() ?? .yellow
        let blockingItems = dimensions
            .filter { $0.status == .red }
            .flatMap { result in
                result.reasons.isEmpty ? [result.summary] : result.reasons
            }

        let openItemsCount = departureChecks.filter { $0.status != .green }.count
        let overallHeadline: String
        if overallStatus == .green {
            overallHeadline = L("Abfahrbereit")
        } else if overallStatus == .red {
            overallHeadline = L("Nicht bereit")
        } else {
            overallHeadline = L("%@ Punkte offen", openItemsCount)
        }

        return DashboardSnapshot(
            vehicleName: vehicle?.name ?? L("Noch kein Camper"),
            nextTripTitle: nextTrip?.title ?? L("Keine Reise geplant"),
            overallStatus: overallStatus,
            overallHeadline: overallHeadline,
            openItemsCount: openItemsCount,
            dimensions: dimensions,
            blockingItems: blockingItems
        )
    }

    static func assessWeight(_ input: WeightAssessmentInput) -> WeightAssessmentOutput {
        guard let gvwrKg = input.gvwrKg, gvwrKg > 0, let baseWeightKg = input.baseWeightKg, baseWeightKg > 0 else {
            let missing: String
            if (input.gvwrKg ?? 0) > 0 {
                missing = L("Ergänze das gemessene Leergewicht im Camper-Profil.")
            } else if (input.baseWeightKg ?? 0) > 0 {
                missing = L("Ergänze das zulässige Gesamtgewicht im Camper-Profil.")
            } else {
                missing = L("Trag bei Gelegenheit zGG und Leergewicht nach — dann rechnet die App genauer.")
            }
            return WeightAssessmentOutput(
                status: .yellow,
                estimatedGrossWeightKg: nil,
                remainingMarginKg: nil,
                summary: L("Gewicht noch nicht komplett"),
                warnings: [L("zGG oder Leergewicht fehlt. Darum ist die Einschätzung noch ungenau.")],
                nextAction: missing,
                contributors: (input.packingItems + input.passengers).sorted(by: { $0.weightKg > $1.weightKg }),
                axleRisk: .elevated,
                waterComparisonDeltaKg: max((input.freshWaterCapacityL ?? 0) - input.freshWaterLiters, 0)
            )
        }

        let gasKg = Double(input.gasBottleCount) * (input.gasBottleSizeKg ?? 0) * (input.gasBottleFillPercent / 100)
        let contributorPool = input.packingItems + input.passengers + [
            WeightContributor(label: L("Frischwasser"), weightKg: input.freshWaterLiters),
            WeightContributor(label: L("Grauwasser"), weightKg: input.greyWaterLiters),
            WeightContributor(label: L("Gas"), weightKg: gasKg),
            WeightContributor(label: L("Heckträger"), weightKg: input.rearCarrierLoadKg),
            WeightContributor(label: L("Dachlast"), weightKg: input.roofLoadKg),
            WeightContributor(label: L("Zusatzlast"), weightKg: input.extraLoadKg)
        ]

        let variableLoadKg = contributorPool.map(\.weightKg).reduce(0, +)
        let estimatedGrossWeightKg = baseWeightKg + variableLoadKg
        let remainingMarginKg = gvwrKg - estimatedGrossWeightKg
        let riskPatterns = [
            input.bikesOnRearCarrier,
            input.rearCarrierLoadKg >= 40,
            input.roofLoadKg >= 30,
            input.passengers.count >= 4,
            input.freshWaterLiters >= 80
        ]
        let elevatedAxleRisk = !input.hasMeasuredAxleValues && riskPatterns.contains(true)

        let missingLoad = !input.hasLoadRecord || (input.gasBottleCount > 0 && (input.gasBottleSizeKg ?? 0) <= 0) || input.packingItems.contains { $0.weightKg <= 0 }
        let status: ReadinessStatus
        if remainingMarginKg < 0 {
            status = .red
        } else if missingLoad || remainingMarginKg <= 100 || remainingMarginKg / gvwrKg <= 0.05 || elevatedAxleRisk {
            status = .yellow
        } else {
            status = .green
        }

        let summary: String
        if remainingMarginKg < 0 {
            summary = L("Überladen um %@ kg", Int(abs(remainingMarginKg).rounded(.up)))
        } else {
            summary = L("+%@ kg Reserve", Int(remainingMarginKg.rounded(.down)))
        }

        var warnings: [String] = []
        if missingLoad { warnings.append(L("Beladung unvollständig. Prüfe Wasser, Gas und Packstücke.")) }
        if remainingMarginKg < 0 {
            warnings.append(L("Das geschätzte Gesamtgewicht liegt über der zGG."))
        } else if remainingMarginKg <= 100 || remainingMarginKg / gvwrKg <= 0.05 {
            warnings.append(L("Die Reserve ist knapp. Vor der Abfahrt besser nachwiegen."))
        }

        if elevatedAxleRisk {
            warnings.append(L("Achslast unbekannt bei riskanter Beladung. Wiegen empfohlen."))
        } else if input.hasMeasuredAxleValues {
            warnings.append(L("Achslaststatus basiert auf echten Messwerten."))
        }

        let nextAction: String?
        if remainingMarginKg < 0 {
            nextAction = L("Beladung reduzieren oder Wasserstand senken")
        } else if missingLoad {
            nextAction = L("Beladung eintragen")
        } else if elevatedAxleRisk {
            nextAction = L("Achslast an einer Waage prüfen")
        } else {
            nextAction = L("Aktuelle Beladung speichern")
        }

        return WeightAssessmentOutput(
            status: status,
            estimatedGrossWeightKg: estimatedGrossWeightKg,
            remainingMarginKg: remainingMarginKg,
            summary: summary,
            warnings: warnings,
            nextAction: nextAction,
            contributors: contributorPool.filter { $0.weightKg > 0 }.sorted(by: { $0.weightKg > $1.weightKg }),
            axleRisk: input.hasMeasuredAxleValues ? .measured : (elevatedAxleRisk ? .elevated : .low),
            waterComparisonDeltaKg: max((input.freshWaterCapacityL ?? input.freshWaterLiters) - input.freshWaterLiters, 0)
        )
    }

    static func evaluateLegal(documents: [DocumentRecord], now: Date = .now) -> ReadinessDimensionResult {
        let relevantDocs = documents.filter(\.isStatusRelevant)
        guard !relevantDocs.isEmpty else {
            return ReadinessDimensionResult(
                title: L("Dokumente & Fristen"),
                status: .yellow,
                summary: L("Noch keine Fristen angelegt"),
                reasons: [L("Du kannst Fristen und Nachweise jederzeit selbst pflegen.")],
                nextAction: L("Am besten startest du mit HU, Versicherung und Gasprüfung.")
            )
        }

        let expiredBlocking = relevantDocs.filter {
            guard let validUntil = $0.validUntil else { return false }
            return $0.isBlockingWhenExpired && Calendar.current.compare(validUntil, to: now, toGranularity: .day) == .orderedAscending
        }
        let upcoming = relevantDocs.compactMap { record -> (DocumentRecord, Int)? in
            guard let validUntil = record.validUntil else { return nil }
            let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: now), to: Calendar.current.startOfDay(for: validUntil)).day ?? .max
            return (record, days)
        }.sorted { $0.1 < $1.1 }

        if let expired = expiredBlocking.first {
            return ReadinessDimensionResult(
                title: L("Dokumente & Fristen"),
                status: .red,
                summary: L("%@ ist abgelaufen", expired.title),
                reasons: [L("%@ ist seit %@ abgelaufen.", expired.title, expired.validUntil?.shortDateString() ?? "")],
                nextAction: L("Nachweis erneuern oder Termin einplanen")
            )
        }

        if let expired = upcoming.first, expired.1 < 0 {
            return ReadinessDimensionResult(title: L("Dokumente & Fristen"), status: .yellow,
                summary: L("%@ ist abgelaufen", expired.0.title), reasons: [], nextAction: L("Dokumente prüfen"))
        }

        if let nextDue = upcoming.first, nextDue.1 <= 30 {
            return ReadinessDimensionResult(
                title: L("Dokumente & Fristen"),
                status: .yellow,
                summary: L("%@ fällig bis %@", nextDue.0.title, nextDue.0.validUntil?.monthYearString() ?? ""),
                reasons: [L("Noch %@ Tage — dann wird’s fällig.", max(nextDue.1, 0))],
                nextAction: L("Am besten jetzt kurz prüfen.")
            )
        }

        if upcoming.count == relevantDocs.count, let farthest = upcoming.first {
            return ReadinessDimensionResult(
                title: L("Dokumente & Fristen"),
                status: .green,
                summary: L("%@ gültig bis %@", farthest.0.title, farthest.0.validUntil?.monthYearString() ?? ""),
                reasons: [L("Trotzdem ab und zu selbst reinschauen — sicher ist sicher.")],
                nextAction: L("Nachweise im Blick behalten")
            )
        }

        return ReadinessDimensionResult(
            title: L("Dokumente & Fristen"),
            status: .yellow,
            summary: L("Laufzeit noch unklar"),
            reasons: [L("Mindestens ein Nachweis hat kein Gültig-bis-Datum.")],
            nextAction: L("Ablaufdaten nachtragen — dann erinnert dich die App rechtzeitig.")
        )
    }

    static func evaluateMaintenance(
        entries: [MaintenanceEntry],
        now: Date = .now,
        currentOdometerKm: Double? = nil
    ) -> ReadinessDimensionResult {
        guard !entries.isEmpty else {
            return ReadinessDimensionResult(
                title: L("Wartung"),
                status: .yellow,
                summary: L("Dein Camper hat noch keine Werkstatt-Geschichte."),
                reasons: [L("Ohne Einträge kann die App keine Fälligkeiten einschätzen.")],
                nextAction: L("Trag den letzten Service ein — dann behältst du den Überblick.")
            )
        }

        let overdue = entries.first { entry in
            if let nextDueDate = entry.nextDueDate, Calendar.current.compare(nextDueDate, to: now, toGranularity: .day) == .orderedAscending { return true }
            if let currentOdometerKm, let dueKm = entry.nextDueOdometerKm, currentOdometerKm > dueKm { return true }
            return false
        }

        if let overdue {
            return ReadinessDimensionResult(
                title: L("Wartung"),
                status: .red,
                summary: L("%@ — überfällig", overdue.title),
                reasons: [L("Der nächste Termin ist schon vorbei.")],
                nextAction: L("Am besten bald einen Termin einplanen.")
            )
        }

        let soon = entries.compactMap { entry -> (MaintenanceEntry, Int)? in
            guard let nextDueDate = entry.nextDueDate else { return nil }
            let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: now), to: Calendar.current.startOfDay(for: nextDueDate)).day ?? .max
            return (entry, days)
        }.sorted { $0.1 < $1.1 }.first

        if let soon, soon.1 <= 45 {
            return ReadinessDimensionResult(
                title: L("Wartung"),
                status: .yellow,
                summary: L("%@ steht in %@ Tagen an", soon.0.title, max(soon.1, 0)),
                reasons: [L("Rückt langsam näher.")],
                nextAction: L("Vielleicht schon mal vormerken.")
            )
        }

        let recent = entries.sorted(by: { $0.date > $1.date }).first
        return ReadinessDimensionResult(
            title: L("Wartung"),
            status: .green,
            summary: recent.map { L("Zuletzt: %@", $0.title) } ?? L("Wartung läuft nach Plan"),
            reasons: [L("Keine überfälligen Services — sehr gut.")],
            nextAction: L("Einfach weiter im Blick behalten.")
        )
    }

    static func evaluateWaterWinter(
        checklists: [ChecklistRun],
        items: [ChecklistItemRecord],
        now: Date = .now
    ) -> ReadinessDimensionResult {
        let relevantModes: Set<ChecklistMode> = [.departure, .winterize, .deWinterize]
        let relevantChecklists = checklists
            .filter { relevantModes.contains($0.mode) }
            .sorted(by: { $0.updatedAt > $1.updatedAt })

        guard let latest = relevantChecklists.first else {
            return ReadinessDimensionResult(
                title: L("Abfahrtscheck"),
                status: .yellow,
                summary: L("Abfahrtsliste noch nicht gestartet"),
                reasons: [L("Prüfe die Punkte für diese Fahrt.")],
                nextAction: L("Checkliste starten")
            )
        }

        let checklistItems = items.filter { $0.checklistID == latest.id }
        let required = checklistItems.filter { $0.isRequired || $0.contributesToReadiness }
        let openRequired = required.filter { !$0.isCompleted }
        let isColdSeason = Calendar.current.component(.month, from: now).isIn([11, 12, 1, 2, 3])

        if latest.mode == .departure && (!openRequired.isEmpty || checklistItems.isEmpty || (required.isEmpty && latest.state != .complete)) {
            return ReadinessDimensionResult(
                title: L("Abfahrtscheck"),
                status: .yellow,
                summary: L("Abfahrts-Check noch offen"),
                reasons: openRequired.prefix(2).map { L("%@ ist noch offen.", $0.title) },
                nextAction: L("Vor der Fahrt kurz checken")
            )
        }

        if latest.mode == .winterize && isColdSeason && !openRequired.isEmpty {
            return ReadinessDimensionResult(
                title: L("Abfahrtscheck"),
                status: .yellow,
                summary: L("Winterschlaf noch nicht komplett"),
                reasons: openRequired.prefix(2).map { L("%@ ist noch offen.", $0.title) },
                nextAction: L("Wasser und Gas noch absichern.")
            )
        }

        return ReadinessDimensionResult(
            title: L("Abfahrtscheck"),
            status: .green,
            summary: L("%@ — erledigt", latest.mode.title),
                reasons: [L("Alles abgehakt — gut gemacht.")],
            nextAction: L("Bei Wetterumschwung am besten nochmal prüfen.")
        )
    }

    static func evaluateCosts(costs: [CostEntry], tripID: UUID?) -> ReadinessDimensionResult {
        let tripCosts = costs.filter { $0.tripID == tripID && !$0.isRecurringFixedCost }
        let fixedCosts = costs.filter(\.isRecurringFixedCost)
        let tripTotal = tripCosts.map(\.amountEUR).reduce(0, +)
        let annualFixedTotal = fixedCosts.reduce(0) { partial, entry in
            partial + annualizedAmount(for: entry)
        }

        if tripID == nil {
            return ReadinessDimensionResult(
                title: L("Kosten"),
                status: .yellow,
                summary: L("Gerade keine Reise aktiv"),
                reasons: [L("Fixkosten: %@ pro Jahr.", annualFixedTotal.euroString)],
                nextAction: L("Leg eine Reise an, um unterwegs Kosten zuzuordnen.")
            )
        }

        if tripCosts.isEmpty {
            return ReadinessDimensionResult(
                title: L("Kosten"),
                status: .yellow,
                summary: L("Noch keine Reisekosten erfasst"),
                reasons: [L("Fixkosten: %@ pro Jahr.", annualFixedTotal.euroString)],
                nextAction: L("Tanken, Maut oder Stellplatz — einfach laufend eintragen.")
            )
        }

        return ReadinessDimensionResult(
            title: L("Kosten"),
            status: .green,
            summary: L("Diese Reise bisher: %@", tripTotal.euroString),
            reasons: [L("Fixkosten aufs Jahr gerechnet: %@.", annualFixedTotal.euroString)],
            nextAction: L("Kosten pro 100 km im Auge behalten.")
        )
    }

    static func annualizedAmount(for entry: CostEntry) -> Double {
        guard entry.isRecurringFixedCost else { return 0 }
        return switch entry.recurrence {
        case .monthly: entry.amountEUR * 12
        case .quarterly: entry.amountEUR * 4
        case .yearly: entry.amountEUR
        case nil: entry.amountEUR
        }
    }
}

private extension Int {
    func isIn(_ values: [Int]) -> Bool {
        values.contains(self)
    }
}
