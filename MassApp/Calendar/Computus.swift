import Foundation

/// Easter computation using the Meeus/Jones/Butcher algorithm.
/// Returns the date of Easter Sunday for a given year.
enum Computus {

    static func easter(year: Int) -> Date {
        let a = year % 19
        let b = year / 100
        let c = year % 100
        let d = b / 4
        let e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4
        let k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = ((h + l - 7 * m + 114) % 31) + 1

        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar.current.date(from: components)!
    }

    // MARK: - Derived Moveable Feasts

    struct MoveableFeasts {
        let year: Int
        let easter: Date
        let septuagesima: Date       // Easter - 63
        let sexagesima: Date         // Easter - 56
        let quinquagesima: Date      // Easter - 49
        let ashWednesday: Date       // Easter - 46
        let palmSunday: Date         // Easter - 7
        let holyThursday: Date       // Easter - 3
        let goodFriday: Date         // Easter - 2
        let holySaturday: Date       // Easter - 1
        let ascension: Date          // Easter + 39
        let pentecost: Date          // Easter + 49
        let trinitySunday: Date      // Easter + 56
        let corpusChristi: Date      // Easter + 60
        let sacredHeart: Date        // Friday after Corpus Christi octave = Easter + 68
        let christTheKing: Date      // Last Sunday of October
        let firstAdvent: Date        // Sunday nearest Nov 30
    }

    static func moveableFeasts(year: Int) -> MoveableFeasts {
        let cal = Calendar.current
        let easterDate = easter(year: year)

        func offset(_ days: Int) -> Date {
            cal.date(byAdding: .day, value: days, to: easterDate)!
        }

        // Christ the King: last Sunday of October
        var ctk = DateComponents()
        ctk.year = year
        ctk.month = 10
        ctk.day = 31
        var christKing = cal.date(from: ctk)!
        let ctkWeekday = cal.component(.weekday, from: christKing) // 1=Sun
        let daysBack = (ctkWeekday == 1) ? 0 : ctkWeekday - 1
        christKing = cal.date(byAdding: .day, value: -daysBack, to: christKing)!

        // First Sunday of Advent: Sunday nearest Nov 30
        var nov30 = DateComponents()
        nov30.year = year
        nov30.month = 11
        nov30.day = 30
        let nov30Date = cal.date(from: nov30)!
        let nov30Weekday = cal.component(.weekday, from: nov30Date)
        var adventOffset: Int
        if nov30Weekday == 1 {
            adventOffset = 0
        } else if nov30Weekday <= 4 { // Mon-Wed: go back to previous Sunday
            adventOffset = -(nov30Weekday - 1)
        } else { // Thu-Sat: go forward to next Sunday
            adventOffset = 8 - nov30Weekday
        }
        let firstAdvent = cal.date(byAdding: .day, value: adventOffset, to: nov30Date)!

        return MoveableFeasts(
            year: year,
            easter: easterDate,
            septuagesima: offset(-63),
            sexagesima: offset(-56),
            quinquagesima: offset(-49),
            ashWednesday: offset(-46),
            palmSunday: offset(-7),
            holyThursday: offset(-3),
            goodFriday: offset(-2),
            holySaturday: offset(-1),
            ascension: offset(39),
            pentecost: offset(49),
            trinitySunday: offset(56),
            corpusChristi: offset(60),
            sacredHeart: offset(68),
            christTheKing: christKing,
            firstAdvent: firstAdvent
        )
    }
}
