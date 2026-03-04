import Foundation

/// Loads Mass propers from bundled divinum-officium data files.
/// Handles cross-references (@), Commune lookups, and section assembly.
final class PropersLoader {

    private let resourcePath: String
    private var fileCache: [String: String] = [:]

    init() {
        self.resourcePath = Bundle.main.resourcePath ?? ""
    }

    // For testing / preview with explicit path
    init(resourcePath: String) {
        self.resourcePath = resourcePath
    }

    // MARK: - Load Complete Mass

    func loadMass(for day: LiturgicalDay) -> CompleteMass {
        let propers = loadPropers(for: day)
        let rule = loadRule(for: day)

        var sections: [MassSectionContent] = []

        // 1. Prayers at the Foot of the Altar
        sections.append(MassSectionContent(
            type: .prayersAtFoot,
            english: OrdinaryTexts.prayersAtFoot,
            latin: OrdinaryTexts.prayersAtFootLatin,
            rubric: nil,
            citation: nil
        ))

        // 2. Introit (Proper)
        if let intro = propers["Introitus"] {
            sections.append(makeSectionContent(.introit, from: intro))
        }

        // 3. Kyrie
        sections.append(MassSectionContent(
            type: .kyrie,
            english: OrdinaryTexts.kyrie,
            latin: OrdinaryTexts.kyrieLatin,
            rubric: nil,
            citation: nil
        ))

        // 4. Gloria (if said)
        if rule.hasGloria {
            sections.append(MassSectionContent(
                type: .gloria,
                english: OrdinaryTexts.gloria,
                latin: OrdinaryTexts.gloriaLatin,
                rubric: nil,
                citation: nil
            ))
        }

        // 5. Collect (Proper)
        if let collect = propers["Oratio"] {
            sections.append(makeSectionContent(.collect, from: collect))
        }

        // 6. Epistle (Proper)
        if let epistle = propers["Lectio"] {
            sections.append(makeSectionContent(.epistle, from: epistle))
        }

        // 7. Gradual / Tract / Alleluia (Proper)
        if let gradual = propers["Graduale"] {
            sections.append(makeSectionContent(.gradual, from: gradual))
        }

        // 8. Gospel (Proper)
        if let gospel = propers["Evangelium"] {
            sections.append(makeSectionContent(.gospel, from: gospel))
        }

        // 9. Credo (if said)
        if rule.hasCredo {
            sections.append(MassSectionContent(
                type: .credo,
                english: OrdinaryTexts.credo,
                latin: OrdinaryTexts.credoLatin,
                rubric: nil,
                citation: nil
            ))
        }

        // 10. Offertory Verse (Proper)
        if let offertory = propers["Offertorium"] {
            sections.append(makeSectionContent(.offertory, from: offertory))
        }

        // 11. Secret (Proper)
        if let secret = propers["Secreta"] {
            sections.append(makeSectionContent(.secret, from: secret))
        }

        // 12. Preface
        let prefaceText = loadPreface(type: rule.prefaceType)
        sections.append(MassSectionContent(
            type: .preface,
            english: prefaceText,
            latin: nil,
            rubric: "The priest begins the Preface, a call to render thanks to God the Father.",
            citation: nil
        ))

        // 13. Canon
        sections.append(MassSectionContent(
            type: .canon,
            english: OrdinaryTexts.canon,
            latin: OrdinaryTexts.canonLatin,
            rubric: nil,
            citation: nil
        ))

        // 14. Pater Noster
        sections.append(MassSectionContent(
            type: .paterNoster,
            english: OrdinaryTexts.paterNoster,
            latin: OrdinaryTexts.paterNosterLatin,
            rubric: nil,
            citation: nil
        ))

        // 15. Agnus Dei
        sections.append(MassSectionContent(
            type: .agnusDei,
            english: OrdinaryTexts.agnusDei,
            latin: OrdinaryTexts.agnusDeiLatin,
            rubric: nil,
            citation: nil
        ))

        // 16. Communion Verse (Proper)
        if let communion = propers["Communio"] {
            sections.append(makeSectionContent(.communion, from: communion))
        }

        // 17. Postcommunion (Proper)
        if let postcomm = propers["Postcommunio"] {
            sections.append(makeSectionContent(.postcommunion, from: postcomm))
        }

        // 18. Last Gospel
        sections.append(MassSectionContent(
            type: .lastGospel,
            english: OrdinaryTexts.lastGospel,
            latin: OrdinaryTexts.lastGospelLatin,
            rubric: "The priest reads the beginning of the Gospel according to St. John.",
            citation: "John 1:1-14"
        ))

        return CompleteMass(day: day, rule: rule, sections: sections)
    }

    // MARK: - Load Propers

    private func loadPropers(for day: LiturgicalDay) -> [String: PropersParser.ParsedSection] {
        var allSections: [String: PropersParser.ParsedSection] = [:]

        // Try Tempora file first
        if let temporaKey = day.celebration.temporaKey {
            let sections = loadAndParse(folder: "Tempora", file: temporaKey)
            for (key, value) in sections {
                allSections[key] = value
            }
        }

        // Then Sancti file (may override)
        if let sanctiKey = day.celebration.sanctiKey {
            let sections = loadAndParse(folder: "Sancti", file: sanctiKey)
            for (key, value) in sections {
                // Sancti sections override Tempora sections
                allSections[key] = value
            }
        }

        // Resolve cross-references in each section
        var resolved: [String: PropersParser.ParsedSection] = [:]
        for (key, section) in allSections {
            resolved[key] = resolveReferences(section)
        }

        return resolved
    }

    // MARK: - Load Rule

    private func loadRule(for day: LiturgicalDay) -> MassRule {
        var rule = MassRule()

        // Load from Tempora file
        if let temporaKey = day.celebration.temporaKey {
            let sections = loadAndParse(folder: "Tempora", file: temporaKey)
            if let ruleSection = sections["Rule"] {
                parseRule(&rule, from: ruleSection)
            }
        }

        // Override from Sancti file if present
        if let sanctiKey = day.celebration.sanctiKey {
            let sections = loadAndParse(folder: "Sancti", file: sanctiKey)
            if let ruleSection = sections["Rule"] {
                parseRule(&rule, from: ruleSection)
            }
        }

        // Default rules based on day
        if day.dayOfWeek == 0 { // Sundays always have Credo
            rule.hasCredo = true
        }

        return rule
    }

    private func parseRule(_ rule: inout MassRule, from section: PropersParser.ParsedSection) {
        for line in section.lines {
            switch line {
            case .text(let t):
                let lower = t.lowercased().trimmingCharacters(in: .whitespaces)
                if lower == "gloria" { rule.hasGloria = true }
                if lower == "no gloria" { rule.hasGloria = false }
                if lower == "credo" { rule.hasCredo = true }
                if lower == "no credo" { rule.hasCredo = false }
                if lower.hasPrefix("prefatio=") || lower.hasPrefix("prefatio =") {
                    rule.prefaceType = t.components(separatedBy: "=").last?.trimmingCharacters(in: .whitespaces) ?? "Communis"
                }
            default: break
            }
        }
    }

    // MARK: - File Loading

    private func loadAndParse(folder: String, file: String) -> [String: PropersParser.ParsedSection] {
        let path = "\(resourcePath)/\(folder)/\(file).txt"
        guard let content = loadFile(at: path) else { return [:] }
        return PropersParser.parse(content)
    }

    private func loadFile(at path: String) -> String? {
        if let cached = fileCache[path] { return cached }
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return nil }
        fileCache[path] = content
        return content
    }

    // MARK: - Reference Resolution

    private func resolveReferences(_ section: PropersParser.ParsedSection) -> PropersParser.ParsedSection {
        guard let ref = PropersParser.extractReference(from: section) else {
            return section
        }

        // Parse reference: "Tempora/Nat30" or "Commune/C10b" or "Sancti/12-26:Oratio1"
        let parts = ref.components(separatedBy: ":")
        let fileParts = parts[0].components(separatedBy: "/")

        guard fileParts.count == 2 else { return section }

        let folder = fileParts[0]
        let file = fileParts[1]
        let targetSection = parts.count > 1 ? parts[1] : section.name

        let parsed = loadAndParse(folder: folder, file: file)
        if let target = parsed[targetSection] {
            return target
        }

        return section
    }

    // MARK: - Preface

    private func loadPreface(type: String) -> String {
        let path = "\(resourcePath)/Ordo/Prefationes.txt"
        guard let content = loadFile(at: path) else {
            return OrdinaryTexts.commonPreface
        }

        let sections = PropersParser.parse(content)
        if let section = sections[type] {
            return PropersParser.extractText(from: section)
        }

        // Fallback to common preface
        if let common = sections["Communis"] {
            return PropersParser.extractText(from: common)
        }

        return OrdinaryTexts.commonPreface
    }

    // MARK: - Helpers

    private func makeSectionContent(_ type: MassSectionType, from section: PropersParser.ParsedSection) -> MassSectionContent {
        let text = PropersParser.extractText(from: section)
        let citation = PropersParser.extractCitation(from: section)

        return MassSectionContent(
            type: type,
            english: text,
            latin: nil,
            rubric: nil,
            citation: citation
        )
    }
}
