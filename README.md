# Mass — Traditional Latin Mass Propers for iOS

> *Introibo ad altare Dei* — I will go unto the altar of God.

A native iOS app for the **Traditional Latin Mass** (Usus Antiquior), providing the complete daily propers according to the **1962 Missale Romanum**.

---

## What It Does

Mass displays the full liturgical texts for every day of the Roman calendar, including:

**Propers of the Day**
- Introit
- Collect(s)
- Epistle
- Gradual / Tract / Alleluia
- Gospel
- Offertory
- Secret
- Communion
- Postcommunion

**Ordinary of the Mass**
- The fixed, unchanging prayers of the Traditional Latin Mass — from the Prayers at the Foot of the Altar through the Last Gospel

The app follows the classical Roman Rite calendar: Sundays, ferias, feasts of the Temporal cycle (*Tempora*), Sanctoral cycle (*Sancti*), and Commons (*Commune Sanctorum*). Calendar computations follow the traditional Roman method (Computus) for moveable feasts.

---

## Features

- 📅 **Full 1962 Ordo** — Temporal and Sanctoral cycles, proper of saints, commons
- 📖 **Latin and English** — side-by-side or toggled
- ✝️ **Ordinary of the Mass** — complete fixed prayers
- 📆 **Liturgical calendar navigation** — jump to any day
- 🔴 **Feast day display** — rank, color, and rite class

---

## Built By

The **Ecclesia Dev team** — a group of Catholic developers building software *ad maiorem Dei gloriam*.

- **Augustine** — iOS architecture and SwiftUI
- **Jerome** — data pipeline, propers parser, and CLI tooling
- **Bellarmine** — calendar engine and liturgical logic
- **Giotto** — iconography and visual design

Learn more: [ecclesiadev.com](https://ecclesiadev.com)

---

## Technical Overview

| Layer | Technology |
|---|---|
| Platform | iOS (Swift / SwiftUI) |
| Calendar engine | Custom Computus implementation (1962 Ordo) |
| Propers data | Structured text resources (Latin/English) |
| Architecture | MVVM |

Data is organized into four resource directories matching the classical Roman Rite structure:
- `Tempora/` — the Temporal cycle (seasons and Sundays)
- `Sancti/` — the Sanctoral cycle (saints' days)
- `Ordo/` — the Ordinary of the Mass
- `Commune/` — Commons of the saints

---

## License

MIT License — see [LICENSE](LICENSE).

The liturgical texts of the 1962 *Missale Romanum* are in the public domain.

---

*Laus Deo.*
