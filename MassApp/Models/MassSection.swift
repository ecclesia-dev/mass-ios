import Foundation

// MARK: - Mass Section Type

enum MassSectionType: String, CaseIterable, Identifiable {
    // Prayers at the Foot of the Altar
    case prayersAtFoot = "Prayers at the Foot of the Altar"

    // Proper - Introit
    case introit = "Introit"

    // Ordinary - Kyrie
    case kyrie = "Kyrie"

    // Ordinary - Gloria (if said)
    case gloria = "Gloria"

    // Proper - Collect
    case collect = "Collect"

    // Proper - Epistle
    case epistle = "Epistle"

    // Proper - Gradual/Tract/Alleluia
    case gradual = "Gradual"

    // Proper - Gospel
    case gospel = "Gospel"

    // Ordinary - Credo (if said)
    case credo = "Credo"

    // Proper - Offertory Verse
    case offertory = "Offertory"

    // Proper - Secret
    case secret = "Secret"

    // Ordinary - Preface
    case preface = "Preface"

    // Ordinary - Canon
    case canon = "Canon"

    // Ordinary - Pater Noster
    case paterNoster = "Pater Noster"

    // Ordinary - Agnus Dei
    case agnusDei = "Agnus Dei"

    // Proper - Communion Verse
    case communion = "Communion"

    // Proper - Postcommunion
    case postcommunion = "Postcommunion"

    // Last Gospel
    case lastGospel = "Last Gospel"

    var id: String { rawValue }

    var isOrdinary: Bool {
        switch self {
        case .prayersAtFoot, .kyrie, .gloria, .credo, .preface, .canon,
             .paterNoster, .agnusDei, .lastGospel:
            return true
        default:
            return false
        }
    }

    var isProper: Bool { !isOrdinary }

    var dataFileKey: String? {
        switch self {
        case .introit: return "Introitus"
        case .collect: return "Oratio"
        case .epistle: return "Lectio"
        case .gradual: return "Graduale"
        case .gospel: return "Evangelium"
        case .offertory: return "Offertorium"
        case .secret: return "Secreta"
        case .communion: return "Communio"
        case .postcommunion: return "Postcommunio"
        default: return nil
        }
    }

    var sectionLabel: String {
        isOrdinary ? "ORDINARY" : "PROPER"
    }
}

// MARK: - Mass Section Content

struct MassSectionContent: Identifiable {
    let id = UUID()
    let type: MassSectionType
    let english: String
    let latin: String?
    let rubric: String?       // Rubrical instruction
    let citation: String?     // Scripture reference
}

// MARK: - Complete Mass

struct CompleteMass {
    let day: LiturgicalDay
    let rule: MassRule
    let sections: [MassSectionContent]

    var properSections: [MassSectionContent] {
        sections.filter { $0.type.isProper }
    }

    var ordinarySections: [MassSectionContent] {
        sections.filter { $0.type.isOrdinary }
    }
}
