import Foundation

/// Main liturgical calendar engine for the 1962 rubrics.
/// Maps any date to a LiturgicalDay with the correct celebration and Tempora/Sancti file keys.
final class LiturgicalCalendar {

    private let cal = Calendar.current
    private var feasts: [Int: Computus.MoveableFeasts] = [:]

    // MARK: - Public API

    func liturgicalDay(for date: Date) -> LiturgicalDay {
        let year = cal.component(.year, from: date)
        let mf = moveableFeasts(year: year)

        let season = determineSeason(date: date, feasts: mf)
        let (week, dayOfWeek) = weekAndDay(date: date, feasts: mf, season: season)
        let temporaKey = temporaFileKey(date: date, season: season, week: week, dayOfWeek: dayOfWeek, feasts: mf)
        let sanctiKey = sanctiFileKey(date: date)

        let temporalCelebration = temporalCelebration(date: date, season: season, week: week, dayOfWeek: dayOfWeek, feasts: mf, temporaKey: temporaKey)
        let sanctoralCelebration = sanctoralCelebration(date: date, sanctiKey: sanctiKey)

        let (winner, commemorations) = resolvePrecedence(temporal: temporalCelebration, sanctoral: sanctoralCelebration)

        return LiturgicalDay(
            date: date,
            season: season,
            week: week,
            dayOfWeek: dayOfWeek,
            celebration: winner,
            commemorations: commemorations
        )
    }

    // MARK: - Moveable Feasts Cache

    private func moveableFeasts(year: Int) -> Computus.MoveableFeasts {
        if let cached = feasts[year] { return cached }
        let mf = Computus.moveableFeasts(year: year)
        feasts[year] = mf
        return mf
    }

    // MARK: - Season Determination

    private func determineSeason(date: Date, feasts mf: Computus.MoveableFeasts) -> LiturgicalSeason {
        let year = cal.component(.year, from: date)

        // Check Advent first (can span year boundary for feasts calculation)
        let prevYearMf = moveableFeasts(year: year - 1)
        if date >= mf.firstAdvent {
            return .advent
        }
        if date >= prevYearMf.firstAdvent && date < makeDate(year: year, month: 1, day: 1) {
            return .advent
        }

        // Christmas season: Dec 25 through Epiphany (Jan 6)
        let christmas = makeDate(year: year, month: 12, day: 25)
        let prevChristmas = makeDate(year: year - 1, month: 12, day: 25)
        let epiphany = makeDate(year: year, month: 1, day: 6)

        if date >= christmas && date < mf.firstAdvent {
            return .christmas
        }
        if date >= prevChristmas && date <= epiphany {
            return .christmas
        }

        // After Epiphany: Jan 7 through Septuagesima Saturday
        if date > epiphany && date < mf.septuagesima {
            return .afterEpiphany
        }

        // Septuagesima: Septuagesima Sunday through Ash Tuesday
        if date >= mf.septuagesima && date < mf.ashWednesday {
            return .septuagesima
        }

        // Lent: Ash Wednesday through Passion Saturday
        let passionSunday = cal.date(byAdding: .day, value: -14, to: mf.easter)!
        if date >= mf.ashWednesday && date < passionSunday {
            return .lent
        }

        // Passiontide: Passion Sunday through Palm Saturday
        if date >= passionSunday && date < mf.palmSunday {
            return .passiontide
        }

        // Holy Week: Palm Sunday through Holy Saturday
        if date >= mf.palmSunday && date < mf.easter {
            return .holyWeek
        }

        // Easter: Easter Sunday through Vigil of Ascension
        if date >= mf.easter && date < mf.ascension {
            return .easter
        }

        // Ascensiontide: Ascension through Pentecost Eve
        if date >= mf.ascension && date < mf.pentecost {
            return .ascensiontide
        }

        // After Pentecost: Pentecost through Saturday before Advent 1
        if date >= mf.pentecost && date < mf.firstAdvent {
            return .afterPentecost
        }

        return .afterEpiphany // fallback
    }

    // MARK: - Week and Day Calculation

    private func weekAndDay(date: Date, feasts mf: Computus.MoveableFeasts, season: LiturgicalSeason) -> (Int, Int) {
        let weekday = cal.component(.weekday, from: date)
        let dow = weekday == 1 ? 0 : weekday - 1 // 0=Sun, 1=Mon, ..., 6=Sat

        switch season {
        case .advent:
            let days = cal.dateComponents([.day], from: mf.firstAdvent, to: date).day ?? 0
            let week = (days / 7) + 1
            return (week, dow)

        case .christmas:
            return (1, dow)

        case .afterEpiphany:
            let epiphany = makeDate(year: cal.component(.year, from: date), month: 1, day: 6)
            // Find first Sunday after Epiphany
            let epiphanyWeekday = cal.component(.weekday, from: epiphany)
            let daysToSunday = epiphanyWeekday == 1 ? 7 : (8 - epiphanyWeekday)
            let firstSundayAfterEpi = cal.date(byAdding: .day, value: daysToSunday, to: epiphany)!
            if date < firstSundayAfterEpi {
                return (0, dow)
            }
            let days = cal.dateComponents([.day], from: firstSundayAfterEpi, to: date).day ?? 0
            let week = (days / 7) + 1
            return (week, dow)

        case .septuagesima:
            let days = cal.dateComponents([.day], from: mf.septuagesima, to: date).day ?? 0
            let week = (days / 7) + 1
            return (week, dow)

        case .lent:
            let days = cal.dateComponents([.day], from: mf.ashWednesday, to: date).day ?? 0
            // Ash Wed through Sat = week 0, then Quad1 starts on first Sunday
            if days < 4 { return (0, dow) } // Ash Wed(0), Thu(1), Fri(2), Sat(3) => week 0
            let firstSunday = cal.date(byAdding: .day, value: 4, to: mf.ashWednesday)! // First Sunday of Lent
            let daysFromFirstSun = cal.dateComponents([.day], from: firstSunday, to: date).day ?? 0
            let week = (daysFromFirstSun / 7) + 1
            return (week, dow)

        case .passiontide:
            let passionSunday = cal.date(byAdding: .day, value: -14, to: mf.easter)!
            let days = cal.dateComponents([.day], from: passionSunday, to: date).day ?? 0
            let week = (days / 7) + 5 // Passion week = Quad5
            return (week, dow)

        case .holyWeek:
            return (6, dow) // Holy Week = Quad6

        case .easter:
            let days = cal.dateComponents([.day], from: mf.easter, to: date).day ?? 0
            let week = days / 7 // Pasc0, Pasc1, etc.
            return (week, dow)

        case .ascensiontide:
            let days = cal.dateComponents([.day], from: mf.easter, to: date).day ?? 0
            let week = days / 7
            return (week, dow)

        case .afterPentecost:
            let days = cal.dateComponents([.day], from: mf.pentecost, to: date).day ?? 0
            // Days 1–6 are the ferias of Pentecost week (Infra Octavam Pentecostes).
            // Their files are Pasc7-X, not Pent01-X.  Return week 0 as a sentinel.
            if days < 7 { return (0, dow) }
            // Trinity Sunday is exactly 7 days after Pentecost and is Pent01-0.
            // Count weeks from Trinity Sunday so the week number matches the
            // divinum-officium Pent0N naming convention.
            let daysFromTrinity = days - 7
            let week = (daysFromTrinity / 7) + 1
            return (week, dow)
        }
    }

    // MARK: - Tempora File Key

    func temporaFileKey(date: Date, season: LiturgicalSeason, week: Int, dayOfWeek: Int, feasts mf: Computus.MoveableFeasts) -> String? {
        switch season {
        case .advent:
            return "Adv\(week)-\(dayOfWeek)"

        case .christmas:
            let month = cal.component(.month, from: date)
            let day = cal.component(.day, from: date)
            if month == 12 {
                if day == 25 { return nil } // Christmas is in Sancti
                if day >= 29 && day <= 31 { return "Nat\(day)" }
            }
            // Sundays in Christmas
            if dayOfWeek == 0 {
                if month == 12 { return "Nat1-0" }
                if month == 1 { return "Nat2-0" }
            }
            return nil

        case .afterEpiphany:
            if week == 0 { return nil }
            return "Epi\(week)-\(dayOfWeek)"

        case .septuagesima:
            return "Quadp\(week)-\(dayOfWeek)"

        case .lent:
            if week == 0 {
                // Ash Wednesday through Saturday
                return "Quadp3-\(dayOfWeek)"
            }
            return "Quad\(week)-\(dayOfWeek)"

        case .passiontide:
            return "Quad\(week)-\(dayOfWeek)"

        case .holyWeek:
            return "Quad6-\(dayOfWeek)"

        case .easter:
            return "Pasc\(week)-\(dayOfWeek)"

        case .ascensiontide:
            let days = cal.dateComponents([.day], from: mf.easter, to: date).day ?? 0
            let pascWeek = days / 7
            return "Pasc\(pascWeek)-\(dayOfWeek)"

        case .afterPentecost:
            // week == 0 means Pentecost-week feria (Mon–Sat): use Pasc7 files.
            if week == 0 { return "Pasc7-\(dayOfWeek)" }
            return String(format: "Pent%02d-\(dayOfWeek)", week)
        }
    }

    // MARK: - Sancti File Key

    func sanctiFileKey(date: Date) -> String {
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        return String(format: "%02d-%02d", month, day)
    }

    // MARK: - Temporal Celebration

    private func temporalCelebration(date: Date, season: LiturgicalSeason, week: Int, dayOfWeek: Int, feasts mf: Computus.MoveableFeasts, temporaKey: String?) -> Celebration {
        // Special days
        if sameDay(date, mf.easter) {
            return Celebration(id: "easter", title: "Easter Sunday — The Resurrection of Our Lord", rank: .classI, color: .white, precedence: 1, temporaKey: "Pasc0-0")
        }
        if sameDay(date, mf.goodFriday) {
            return Celebration(id: "good-friday", title: "Good Friday", rank: .classI, color: .black, precedence: 1, temporaKey: "Quad6-5")
        }
        if sameDay(date, mf.holySaturday) {
            return Celebration(id: "holy-saturday", title: "Holy Saturday — Easter Vigil", rank: .classI, color: .violet, precedence: 1, temporaKey: "Quad6-6")
        }
        if sameDay(date, mf.holyThursday) {
            return Celebration(id: "holy-thursday", title: "Holy Thursday", rank: .classI, color: .white, precedence: 1, temporaKey: "Quad6-4")
        }
        if sameDay(date, mf.pentecost) {
            return Celebration(id: "pentecost", title: "Pentecost Sunday", rank: .classI, color: .red, precedence: 1, temporaKey: "Pasc7-0")
        }
        if sameDay(date, mf.ascension) {
            return Celebration(id: "ascension", title: "The Ascension of Our Lord", rank: .classI, color: .white, precedence: 2, temporaKey: "Pasc5-4")
        }
        if sameDay(date, mf.palmSunday) {
            return Celebration(id: "palm-sunday", title: "Palm Sunday", rank: .classI, color: .violet, precedence: 2, temporaKey: "Quad6-0")
        }
        if sameDay(date, mf.corpusChristi) {
            return Celebration(id: "corpus-christi", title: "Corpus Christi", rank: .classI, color: .white, precedence: 4, temporaKey: "Pent01-4")
        }
        if sameDay(date, mf.sacredHeart) {
            return Celebration(id: "sacred-heart", title: "Most Sacred Heart of Jesus", rank: .classI, color: .white, precedence: 4, temporaKey: "Pent02-5")
        }
        if sameDay(date, mf.trinitySunday) {
            return Celebration(id: "trinity-sunday", title: "Trinity Sunday", rank: .classI, color: .white, precedence: 4, temporaKey: "Pent01-0")
        }
        if sameDay(date, mf.christTheKing) {
            return Celebration(id: "christ-the-king", title: "Christ the King", rank: .classI, color: .white, precedence: 4, temporaKey: temporaKey, sanctiKey: "10-DU")
        }
        if sameDay(date, mf.ashWednesday) {
            return Celebration(id: "ash-wednesday", title: "Ash Wednesday", rank: .classI, color: .violet, precedence: 3, temporaKey: "Quadp3-3")
        }

        // Sundays
        if dayOfWeek == 0 {
            let rank: CelebrationRank
            let precedence: Int
            let color: LiturgicalColor

            switch season {
            case .advent:
                rank = week == 1 || week == 3 ? .classI : .classI // All Advent Sundays are Class I
                precedence = 2
                color = week == 3 ? .rose : .violet
            case .lent, .passiontide:
                rank = .classI
                precedence = 2
                color = season == .lent && week == 4 ? .rose : .violet
            case .easter, .ascensiontide:
                rank = .classI
                precedence = 2
                color = .white
            case .septuagesima:
                rank = .classII
                precedence = 6
                color = .violet
            case .afterEpiphany:
                rank = .classII
                precedence = 6
                color = .green
            case .afterPentecost:
                rank = .classII
                precedence = 6
                color = .green
            default:
                rank = .classII
                precedence = 6
                color = .green
            }

            let title = sundayTitle(season: season, week: week)
            return Celebration(id: "sunday-\(season.rawValue)-\(week)", title: title, rank: rank, color: color, precedence: precedence, temporaKey: temporaKey)
        }

        // Weekday ferias
        let color: LiturgicalColor
        let rank: CelebrationRank
        let precedence: Int

        switch season {
        case .advent:
            let month = cal.component(.month, from: date)
            let day = cal.component(.day, from: date)
            if month == 12 && day >= 17 {
                color = .violet; rank = .feriaPrivileged; precedence = 10
            } else {
                color = .violet; rank = .feriaPrivileged; precedence = 8
            }
        case .lent, .passiontide:
            color = .violet; rank = .feriaPrivileged; precedence = 8
        case .holyWeek:
            color = .violet; rank = .classI; precedence = 3
        case .easter:
            if week == 0 { // Easter Octave
                color = .white; rank = .classI; precedence = 3
            } else {
                color = .white; rank = .feria; precedence = 11
            }
        case .septuagesima:
            color = .violet; rank = .feria; precedence = 11
        default:
            color = .green; rank = .feria; precedence = 11
        }

        let feriaTitle = feriaTitle(season: season, week: week, dayOfWeek: dayOfWeek)
        return Celebration(id: "feria-\(season.rawValue)-\(week)-\(dayOfWeek)", title: feriaTitle, rank: rank, color: color, precedence: precedence, temporaKey: temporaKey)
    }

    // MARK: - Sanctoral Celebration

    private func sanctoralCelebration(date: Date, sanctiKey: String) -> Celebration? {
        // Major fixed feasts of the 1962 calendar
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)

        // Check known major feasts — these are the ones where the sanctoral celebration
        // might override the temporal. For Class III/IV saints, we still load from the
        // Sancti data files; we just need to know the rank for precedence.
        if let known = knownSanctoralFeast(month: month, day: day) {
            return known
        }

        // For other days, check if a Sancti file exists
        // We return a default Class III celebration — the actual data will be loaded
        // from the Sancti/MM-DD.txt file if it exists
        return nil
    }

    private func knownSanctoralFeast(month: Int, day: Int) -> Celebration? {
        let key = String(format: "%02d-%02d", month, day)

        // Class I feasts
        switch (month, day) {
        case (12, 25): return Celebration(id: "christmas", title: "The Nativity of Our Lord Jesus Christ", rank: .classI, color: .white, precedence: 1, sanctiKey: key)
        case (1, 1): return Celebration(id: "circumcision", title: "The Circumcision of Our Lord", rank: .classII, color: .white, precedence: 5, sanctiKey: key)
        case (1, 6): return Celebration(id: "epiphany", title: "The Epiphany of Our Lord", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (3, 19): return Celebration(id: "st-joseph", title: "St. Joseph, Spouse of the Blessed Virgin Mary", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (3, 25): return Celebration(id: "annunciation", title: "The Annunciation of the Blessed Virgin Mary", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (6, 24): return Celebration(id: "john-baptist", title: "The Nativity of St. John the Baptist", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (6, 29): return Celebration(id: "peter-paul", title: "Ss. Peter and Paul, Apostles", rank: .classI, color: .red, precedence: 4, sanctiKey: key)
        case (8, 15): return Celebration(id: "assumption", title: "The Assumption of the Blessed Virgin Mary", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (11, 1): return Celebration(id: "all-saints", title: "All Saints", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (11, 2): return Celebration(id: "all-souls", title: "All Souls' Day", rank: .classI, color: .black, precedence: 4, sanctiKey: key)
        case (12, 8): return Celebration(id: "immaculate-conception", title: "The Immaculate Conception", rank: .classI, color: .white, precedence: 4, sanctiKey: key)

        // Class II feasts
        case (1, 25): return Celebration(id: "conversion-paul", title: "Conversion of St. Paul", rank: .classIII, color: .white, precedence: 9, sanctiKey: key)
        case (2, 2): return Celebration(id: "purification", title: "The Purification of the B.V.M.", rank: .classII, color: .white, precedence: 7, sanctiKey: key)
        case (5, 1): return Celebration(id: "joseph-worker", title: "St. Joseph the Worker", rank: .classI, color: .white, precedence: 4, sanctiKey: "05-01r")
        case (8, 6): return Celebration(id: "transfiguration", title: "The Transfiguration of Our Lord", rank: .classII, color: .white, precedence: 5, sanctiKey: key)
        case (9, 8): return Celebration(id: "nativity-bvm", title: "The Nativity of the B.V.M.", rank: .classII, color: .white, precedence: 7, sanctiKey: key)
        case (9, 14): return Celebration(id: "holy-cross", title: "The Exaltation of the Holy Cross", rank: .classII, color: .red, precedence: 5, sanctiKey: key)
        case (9, 29): return Celebration(id: "michael", title: "Dedication of St. Michael the Archangel", rank: .classI, color: .white, precedence: 4, sanctiKey: key)
        case (10, 7): return Celebration(id: "holy-rosary", title: "The Most Holy Rosary of the B.V.M.", rank: .classII, color: .white, precedence: 7, sanctiKey: key)
        case (12, 26): return Celebration(id: "stephen", title: "St. Stephen, Protomartyr", rank: .classII, color: .red, precedence: 7, sanctiKey: key)
        case (12, 27): return Celebration(id: "john-apostle", title: "St. John, Apostle and Evangelist", rank: .classII, color: .white, precedence: 7, sanctiKey: key)
        case (12, 28): return Celebration(id: "holy-innocents", title: "The Holy Innocents", rank: .classII, color: .violet, precedence: 7, sanctiKey: key)

        default: return nil
        }
    }

    // MARK: - Precedence Resolution

    private func resolvePrecedence(temporal: Celebration, sanctoral: Celebration?) -> (Celebration, [Celebration]) {
        guard let sanctoral = sanctoral else {
            return (temporal, [])
        }

        if sanctoral.precedence <= temporal.precedence {
            // Sanctoral wins
            if temporal.rank <= .classIV {
                return (sanctoral, [temporal])
            }
            return (sanctoral, [])
        } else {
            // Temporal wins
            if sanctoral.rank <= .classIV {
                return (temporal, [sanctoral])
            }
            return (temporal, [])
        }
    }

    // MARK: - Helpers

    private func sameDay(_ a: Date, _ b: Date) -> Bool {
        cal.isDate(a, inSameDayAs: b)
    }

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        var c = DateComponents()
        c.year = year
        c.month = month
        c.day = day
        return cal.date(from: c)!
    }

    private func sundayTitle(season: LiturgicalSeason, week: Int) -> String {
        switch season {
        case .advent: return "Sunday \(romanNumeral(week)) of Advent"
        case .afterEpiphany: return "Sunday \(romanNumeral(week)) after Epiphany"
        case .septuagesima:
            switch week {
            case 1: return "Septuagesima Sunday"
            case 2: return "Sexagesima Sunday"
            case 3: return "Quinquagesima Sunday"
            default: return "Pre-Lenten Sunday"
            }
        case .lent: return "Sunday \(romanNumeral(week)) of Lent"
        case .passiontide: return week == 5 ? "Passion Sunday" : "Sunday in Passiontide"
        case .holyWeek: return "Palm Sunday"
        case .easter:
            if week == 0 { return "Easter Sunday" }
            return "Sunday \(romanNumeral(week)) after Easter"
        case .ascensiontide: return "Sunday after Ascension"
        case .afterPentecost:
            if week == 1 { return "Trinity Sunday" }
            return "Sunday \(romanNumeral(week)) after Pentecost"
        case .christmas: return "Sunday within the Octave of Christmas"
        }
    }

    private func feriaTitle(season: LiturgicalSeason, week: Int, dayOfWeek: Int) -> String {
        let dayName = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][dayOfWeek]
        switch season {
        case .advent: return "\(dayName) of Advent Week \(week)"
        case .lent: return "\(dayName) of Lent Week \(week)"
        case .passiontide: return "\(dayName) of Passion Week"
        case .holyWeek: return "Holy \(dayName)"
        case .easter:
            if week == 0 { return "\(dayName) in the Octave of Easter" }
            return "\(dayName) after Easter \(romanNumeral(week))"
        default: return "Feria (\(dayName))"
        }
    }

    private func romanNumeral(_ n: Int) -> String {
        let numerals = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X",
                        "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX",
                        "XXI", "XXII", "XXIII", "XXIV"]
        return n < numerals.count ? numerals[n] : "\(n)"
    }
}
