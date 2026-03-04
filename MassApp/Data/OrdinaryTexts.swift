import Foundation

/// Loads the unchanging (ordinary) parts of the Mass from bundled data files.
///
/// Source files:
///   - Resources/Ordo/Ordo.txt       — full Mass Ordinary in `# SectionName` format
///   - Resources/Ordo/Prayers.txt    — auxiliary prayers in `[SectionName]` format
///   - Resources/Ordo/Prefationes.txt — preface texts in `[SectionName]` format
///
/// All text is read at runtime from bundled resources — nothing is hardcoded here.
/// Latin properties return empty string until Latin Ordo files are added to the bundle.
struct OrdinaryTexts {

    // MARK: - Prayers at the Foot of the Altar

    /// Prayers from the Incipit through the end of the Asperges/Confiteor.
    static let prayersAtFoot: String = loadOrdoSection("Incipit")
    static let prayersAtFootLatin: String = ""

    // MARK: - Kyrie

    static let kyrie: String = loadOrdoSection("Kyrie")
    static let kyrieLatin: String = ""

    // MARK: - Gloria in Excelsis

    /// The Gloria in Excelsis Deo (said on feasts, Sundays outside penitential seasons).
    static let gloria: String = loadOrdoSection("Gloria")
    static let gloriaLatin: String = ""

    // MARK: - Credo (Nicene Creed)

    static let credo: String = loadOrdoSection("Creed")
    static let credoLatin: String = ""

    // MARK: - Canon of the Mass

    static let canon: String = loadOrdoSection("Canon")
    static let canonLatin: String = ""

    // MARK: - Pater Noster

    /// Loaded from Prayers.txt [Pater noster] for clean, standalone text.
    static let paterNoster: String = loadPrayersSection("Pater noster")
    static let paterNosterLatin: String = ""

    // MARK: - Agnus Dei

    /// Extracted from the !*nD block within the Preparation for Communion section.
    static let agnusDei: String = loadOrdoAgnusDei()
    static let agnusDeiLatin: String = ""

    // MARK: - Last Gospel (John 1:1-14)

    static let lastGospel: String = loadPrayersSection("Ultima Evangelium")
    static let lastGospelLatin: String = ""

    // MARK: - Common Preface (fallback when no proper preface found)

    static let commonPreface: String = loadPrefaceSection("Communis")

    // MARK: - Loaders

    /// Load the named section from Ordo/Ordo.txt.
    /// Handles both `# SectionName` and `!! SectionName` headers.
    private static func loadOrdoSection(_ sectionName: String) -> String {
        guard let content = loadFile(named: "Ordo/Ordo") else {
            return placeholder(for: sectionName)
        }
        let raw = rawOrdoSection(from: content, named: sectionName)
        guard !raw.isEmpty else { return placeholder(for: sectionName) }

        let cleaned = raw
            .components(separatedBy: "\n")
            .compactMap { line -> String? in
                let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !t.isEmpty else { return nil }
                // Skip rubrics, conditional markers, references, and timing directives
                // Exception: `!!!` prefix marks principal texts (Words of Consecration) — strip marker and keep
                if t.hasPrefix("!!!") { return cleanLine(t.replacingOccurrences(of: "^!!!\\s*", with: "", options: .regularExpression)) }
                if t.hasPrefix("!") || t.hasPrefix("&") || t.hasPrefix("wait") { return nil }
                return cleanLine(t)
            }
            .filter { !$0.isEmpty }

        return cleaned.isEmpty ? placeholder(for: sectionName) : cleaned.joined(separator: "\n")
    }

    /// Extract the Agnus Dei from the `!*nD` conditional block in Ordo.txt.
    /// The `!*nD` marker means "for non-Dead Masses" — the standard Agnus Dei.
    private static func loadOrdoAgnusDei() -> String {
        guard let content = loadFile(named: "Ordo/Ordo") else { return "" }

        // Narrow scope: only look within the # Preparation for Communion section
        let sectionRaw = rawOrdoSection(from: content, named: "Preparation for Communion")
        guard !sectionRaw.isEmpty else { return "" }

        let lines = sectionRaw.components(separatedBy: "\n")
        var capturing = false
        var result: [String] = []

        for line in lines {
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)

            if t == "!*nD" {
                capturing = true
                continue
            }

            guard capturing else { continue }

            // Stop at the next conditional marker or end-of-Agnus hook
            if t == "!*D" || t == "!&AgnusHook" || (t.hasPrefix("!*") && t != "!*nD") {
                break
            }

            // Skip rubric lines and reference lines
            if t.hasPrefix("!") || t.hasPrefix("&") || t.hasPrefix("wait") { continue }

            if !t.isEmpty {
                result.append(cleanLine(t))
            }
        }

        return result.filter { !$0.isEmpty }.joined(separator: "\n")
    }

    /// Load a section from Prayers.txt (uses PropersParser `[SectionName]` format).
    private static func loadPrayersSection(_ sectionName: String) -> String {
        guard let content = loadFile(named: "Ordo/Prayers") else { return "" }
        let sections = PropersParser.parse(content)
        guard let section = sections[sectionName] else { return "" }
        return PropersParser.extractText(from: section)
    }

    /// Load a preface from Prefationes.txt by section key.
    private static func loadPrefaceSection(_ key: String) -> String {
        guard let content = loadFile(named: "Ordo/Prefationes") else { return "" }
        let sections = PropersParser.parse(content)
        if let section = sections[key] {
            return PropersParser.extractText(from: section)
        }
        // Fallback: return the first available preface
        if let first = sections.first {
            return PropersParser.extractText(from: first.value)
        }
        return ""
    }

    // MARK: - Bundle File Loader

    /// Load a `.txt` resource from the app bundle.
    /// - Parameter name: Resource path relative to bundle root, without `.txt` extension.
    private static func loadFile(named name: String) -> String? {
        let resourcePath = Bundle.main.resourcePath ?? ""
        let path = "\(resourcePath)/\(name).txt"
        return try? String(contentsOfFile: path, encoding: .utf8)
    }

    // MARK: - Ordo.txt Section Parser

    /// Extract raw (uncleaned) lines for a named section from Ordo.txt content.
    ///
    /// Section boundaries are defined by lines matching:
    ///   - `# SectionName`  (top-level section)
    ///   - `!! SectionName` (conditional subsection)
    private static func rawOrdoSection(from content: String, named name: String) -> String {
        let lines = content.components(separatedBy: "\n")
        var inSection = false
        var result: [String] = []

        for line in lines {
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)

            if isHeader(t, for: name) {
                inSection = true
                continue
            }

            if inSection {
                // Stop at any top-level or conditional section header
                if isTopLevelHeader(t) { break }
                result.append(line)
            }
        }

        return result.joined(separator: "\n")
    }

    /// Returns true if `line` is a section header for `name`.
    private static func isHeader(_ line: String, for name: String) -> Bool {
        return line == "# \(name)" || line == "!! \(name)"
    }

    /// Returns true if `line` opens any top-level Ordo section (would end the current section).
    private static func isTopLevelHeader(_ line: String) -> Bool {
        return line.hasPrefix("# ") || line.hasPrefix("!! ")
    }

    // MARK: - Line Cleaner

    /// Strip dialogue role prefixes (P./S./v./V./M./A.) from a line.
    private static func cleanLine(_ line: String) -> String {
        let rolePrefixes = ["P. ", "S. ", "v. ", "V. ", "M. ", "A. ", "D. ", "O. "]
        var result = line
        for prefix in rolePrefixes {
            if result.hasPrefix(prefix) {
                result = String(result.dropFirst(prefix.count))
                break
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Return a human-readable placeholder when a section cannot be loaded.
    private static func placeholder(for section: String) -> String {
        return "[Ordinary text '\(section)' unavailable — check bundle resources]"
    }
}
