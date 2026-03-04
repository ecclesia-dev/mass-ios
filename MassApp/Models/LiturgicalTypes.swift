import Foundation

// MARK: - Liturgical Season

enum LiturgicalSeason: String, Codable, CaseIterable {
    case advent
    case christmas
    case afterEpiphany
    case septuagesima
    case lent
    case passiontide
    case holyWeek
    case easter
    case ascensiontide
    case afterPentecost

    var displayName: String {
        switch self {
        case .advent: return "Advent"
        case .christmas: return "Christmas"
        case .afterEpiphany: return "After Epiphany"
        case .septuagesima: return "Septuagesima"
        case .lent: return "Lent"
        case .passiontide: return "Passiontide"
        case .holyWeek: return "Holy Week"
        case .easter: return "Easter"
        case .ascensiontide: return "Ascensiontide"
        case .afterPentecost: return "After Pentecost"
        }
    }
}

// MARK: - Celebration Rank (1962 Rubrics)

enum CelebrationRank: Int, Codable, Comparable {
    case classI = 1
    case classII = 2
    case classIII = 3
    case classIV = 4
    case feriaPrivileged = 5
    case feria = 6

    static func < (lhs: CelebrationRank, rhs: CelebrationRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .classI: return "I Class"
        case .classII: return "II Class"
        case .classIII: return "III Class"
        case .classIV: return "IV Class"
        case .feriaPrivileged: return "Privileged Feria"
        case .feria: return "Feria"
        }
    }
}

// MARK: - Liturgical Color

enum LiturgicalColor: String, Codable {
    case white
    case red
    case green
    case violet
    case rose
    case black
    case gold

    var displayName: String { rawValue.capitalized }

    var hexColor: String {
        switch self {
        case .white: return "#F5F5F0"
        case .red: return "#C41E3A"
        case .green: return "#2E8B57"
        case .violet: return "#6A0DAD"
        case .rose: return "#E8998D"
        case .black: return "#1C1C1E"
        case .gold: return "#D4AF37"
        }
    }
}

// MARK: - Celebration

struct Celebration: Identifiable {
    let id: String
    let title: String
    let rank: CelebrationRank
    let color: LiturgicalColor
    let precedence: Int // 1-11, lower wins

    var temporaKey: String? // e.g. "Quad1-0" for Tempora file lookup
    var sanctiKey: String?  // e.g. "01-28" for Sancti file lookup
}

// MARK: - Liturgical Day

struct LiturgicalDay: Identifiable {
    var id: String { dateString }
    let date: Date
    let season: LiturgicalSeason
    let week: Int
    let dayOfWeek: Int // 0=Sunday, 6=Saturday
    let celebration: Celebration
    let commemorations: [Celebration]

    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
}

// MARK: - Mass Rule

struct MassRule {
    var hasGloria: Bool = false
    var hasCredo: Bool = false
    var prefaceType: String = "Communis"
    var isRequiem: Bool = false
}
