import Foundation

enum AppReleaseConfiguration {
    static let providerName = "David Wegener Marketing Consulting GmbH"
    static let providerAddress = "Stockmeyerstraße 43, 20457 Hamburg"
    static let supportEmail = "mail@davidwegener.de"

    static func documentationURL(privacy: Bool = false, language: String = Bundle.main.preferredLocalizations.first ?? "en") -> URL {
        let locale = ["de", "fr", "nl"].contains(language) ? language : "en"
        let page = privacy ? "privacy-\(locale)" : (locale == "en" ? "index" : locale)
        return URL(string: "https://fliegenbart.github.io/Wohnwagen/\(page).html")!
    }

    static let legalDisclaimer = L("CamperReady ist eine persönliche Organisations- und Erinnerungshilfe für private Camper-Besitzer:innen. Die App ersetzt keine technische Prüfung, keine Wiegung und keine Rechtsberatung. Vorschriften, Prüffristen und regionale Anforderungen können sich ändern.")

    static let shouldSeedSampleDataOnFirstLaunch = false

    static var appVersionDescription: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String ?? "1"
        return L("Version %@ (%@)", version, build)
    }
}
