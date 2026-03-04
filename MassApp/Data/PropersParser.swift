import Foundation

/// Parses divinum-officium Missa data files.
///
/// File format:
/// - `[SectionName]` — section headers
/// - `!Citation` — scripture references or rubrical notes
/// - `v. Text` — versicle text
/// - `P. Text` — priest
/// - `S. Text` — server
/// - `&Reference` — include standard text
/// - `$PrayerEnding` — standard prayer conclusion
/// - `@Folder/File` — cross-reference to another file
/// - `_` — section divider
/// - `!!SectionName` — conditional section
struct PropersParser {

    struct ParsedSection {
        let name: String
        var lines: [ParsedLine]
    }

    enum ParsedLine {
        case text(String)
        case rubric(String)        // Lines starting with !
        case citation(String)      // Lines like !Ps 90:15-16
        case reference(String)     // Lines starting with @
        case versicle(String)      // Lines starting with v.
        case priest(String)        // Lines starting with P.
        case server(String)        // Lines starting with S.
        case prayerEnding(String)  // Lines starting with $
        case include(String)       // Lines starting with &
        case divider               // _
        case empty
    }

    /// Parse a divinum-officium text file into sections.
    static func parse(_ content: String) -> [String: ParsedSection] {
        var sections: [String: ParsedSection] = [:]
        var currentSection: String? = nil

        for line in content.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Section header
            if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
                let name = String(trimmed.dropFirst().dropLast())
                currentSection = name
                if sections[name] == nil {
                    sections[name] = ParsedSection(name: name, lines: [])
                }
                continue
            }

            guard let section = currentSection else { continue }

            let parsed = parseLine(trimmed)
            sections[section]?.lines.append(parsed)
        }

        return sections
    }

    /// Extract plain English text from a section, stripping rubrics and formatting.
    static func extractText(from section: ParsedSection) -> String {
        var result: [String] = []
        var citation: String? = nil

        for line in section.lines {
            switch line {
            case .text(let t) where !t.isEmpty:
                result.append(t)
            case .versicle(let t):
                result.append(t)
            case .priest(let t):
                result.append("P. \(t)")
            case .server(let t):
                result.append("S. \(t)")
            case .citation(let c):
                citation = c
            case .rubric(let r):
                if !r.isEmpty && !r.hasPrefix("*") {
                    // Include meaningful rubrics
                    result.append("[\(r)]")
                }
            case .include(let ref):
                if ref == "Gloria" {
                    result.append("Glory be to the Father, and to the Son, and to the Holy Ghost. As it was in the beginning, is now, and ever shall be, world without end. Amen.")
                }
            case .prayerEnding(let ending):
                result.append(expandPrayerEnding(ending))
            case .divider:
                if !result.isEmpty { result.append("") }
            default:
                break
            }
        }

        // Prepend citation if we have one
        if let cite = citation, !result.isEmpty {
            return "(\(cite))\n\(result.joined(separator: "\n"))"
        }

        return result.joined(separator: "\n")
    }

    /// Extract the first scripture citation from a section.
    static func extractCitation(from section: ParsedSection) -> String? {
        for line in section.lines {
            if case .citation(let c) = line {
                return c
            }
        }
        return nil
    }

    /// Check if a section contains a cross-reference.
    static func extractReference(from section: ParsedSection) -> String? {
        for line in section.lines {
            if case .reference(let ref) = line {
                return ref
            }
        }
        return nil
    }

    // MARK: - Private

    private static func parseLine(_ line: String) -> ParsedLine {
        if line.isEmpty { return .empty }
        if line == "_" { return .divider }

        if line.hasPrefix("@") {
            return .reference(String(line.dropFirst()))
        }
        if line.hasPrefix("$") {
            return .prayerEnding(String(line.dropFirst()))
        }
        if line.hasPrefix("&") {
            return .include(String(line.dropFirst()))
        }
        if line.hasPrefix("v. ") || line.hasPrefix("v.") {
            let text = line.hasPrefix("v. ") ? String(line.dropFirst(3)) : String(line.dropFirst(2))
            return .versicle(text.trimmingCharacters(in: .whitespaces))
        }
        if line.hasPrefix("P. ") {
            return .priest(String(line.dropFirst(3)))
        }
        if line.hasPrefix("S. ") {
            return .server(String(line.dropFirst(3)))
        }
        if line.hasPrefix("!") {
            let content = String(line.dropFirst())
            // Detect scripture citations (e.g., "Ps 90:15-16", "Matt 4:1-11")
            if isCitation(content) {
                return .citation(content)
            }
            return .rubric(content)
        }
        if line.hasPrefix("#") {
            return .empty // Section title marker, ignore
        }
        if line.hasPrefix("!!") {
            return .empty // Conditional section marker
        }
        if line.hasPrefix("wait") {
            return .empty // Timing directive
        }

        return .text(line)
    }

    private static func isCitation(_ text: String) -> Bool {
        // Common scripture book patterns
        let books = ["Gen", "Ex", "Lev", "Num", "Deut", "Jos", "Judg", "Ruth",
                     "1 Sam", "2 Sam", "1 Kgs", "2 Kgs", "1 Chr", "2 Chr",
                     "Ps", "Prov", "Eccl", "Song", "Wis", "Sap", "Sir", "Ecclus",
                     "Isa", "Jer", "Lam", "Bar", "Ez", "Dan", "Hos", "Joel",
                     "Amos", "Obad", "Jon", "Mic", "Nah", "Hab", "Zeph", "Hag", "Zach", "Mal",
                     "Matt", "Mark", "Luke", "John", "Acts", "Rom",
                     "1 Cor", "2 Cor", "Gal", "Eph", "Phil", "Col",
                     "1 Thess", "2 Thess", "1 Tim", "2 Tim", "Titus", "Philem",
                     "Heb", "Jas", "1 Pet", "2 Pet", "1 John", "2 John", "3 John",
                     "Jude", "Rev", "Apoc", "Tob"]
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        for book in books {
            if trimmed.hasPrefix(book) && trimmed.contains(":") {
                return true
            }
        }
        // Also match patterns like "90:15" directly
        if trimmed.range(of: #"^\d+\s*:"#, options: .regularExpression) != nil {
            return true
        }
        return false
    }

    private static func expandPrayerEnding(_ ending: String) -> String {
        switch ending.trimmingCharacters(in: .whitespaces) {
        case "Per Dominum":
            return "Through our Lord Jesus Christ, Thy Son, who liveth and reigneth with Thee in the unity of the Holy Ghost, God, world without end. Amen."
        case "Per eumdem":
            return "Through the same Jesus Christ, Thy Son, our Lord, who liveth and reigneth with Thee in the unity of the Holy Ghost, God, world without end. Amen."
        case "Qui vivis":
            return "Who livest and reignest with God the Father in the unity of the Holy Ghost, God, world without end. Amen."
        case "Qui tecum":
            return "Who with Thee liveth and reigneth in the unity of the Holy Ghost, God, world without end. Amen."
        case "Per Dominum eiusdem":
            return "Through our Lord Jesus Christ, Thy Son, who liveth and reigneth with Thee in the unity of the same Holy Ghost, God, world without end. Amen."
        case "Deo gratias":
            return "Thanks be to God."
        default:
            return ending
        }
    }
}
