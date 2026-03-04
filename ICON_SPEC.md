# Mass iOS — App Icon Specification

**Art Director:** Giotto (Ecclesia Dev)
**Style:** Byzantine/Romanesque sacred art tradition
**Date:** 2026-03-03

---

## Concept

The Traditional Latin Mass — the Eucharistic Sacrifice. A golden chalice and consecrated host centered beneath a Gothic pointed arch, upon an altar draped in deep red. The IHS Christogram blazes on the host. The composition evokes the moment of elevation, the supreme act of worship.

## Composition

- **Background:** Deep crimson-to-black gradient (#2A0000 at edges to #5C0A0A behind the arch), suggesting the altar hangings and the solemnity of the Canon
- **Gothic Arch Frame:** A pointed Gothic arch in gold (#D4A017) with trefoil finial at the apex, framing the central scene. The arch has thin column-like supports on each side with simple Romanesque capitals
- **Altar:** A horizontal altar stone/mensa across the lower third, draped with a deep red (#8B0000) antependium (frontal cloth) with a gold cross embroidered at center
- **Chalice:** A golden (#D4A017) chalice in traditional Roman form — wide cup, ornate knop (node), hexagonal base — centered on the altar. Rendered with enough detail to read as a chalice at all sizes
- **Host:** A large white (#FFF8F0) consecrated host directly above the chalice, slightly elevated as at the moment of consecration. The IHS monogram in deep red (#8B0000) or gold at its center, with a small cross above the H
- **Radiance:** Golden rays emanating from behind the host in a sunburst pattern, suggesting the Real Presence
- **Candles:** Two slender golden candlesticks with white flames flanking the chalice on the altar (optional at small sizes)

## Color Palette

| Role | Hex | Description |
|------|-----|-------------|
| Background dark | #2A0000 | Near-black crimson |
| Background red | #5C0A0A | Deep sacrificial red |
| Altar cloth | #8B0000 | Deep red antependium |
| Gold primary | #D4A017 | Chalice, arch, details |
| Gold bright | #FFD700 | Sunburst rays |
| Host white | #FFF8F0 | Consecrated host |
| IHS text | #8B0000 | Christogram on host |
| Candle flame | #FFE4B5 | Warm white flame |
| Arch shadow | #1A0000 | Darkest shadow |

## Symbolism

- **Chalice and Host:** The Eucharistic Sacrifice — "Hoc est enim Corpus Meum"
- **IHS:** The Holy Name of Jesus (Iesus Hominum Salvator)
- **Gothic arch:** The sacred architecture that frames and elevates the liturgy
- **Deep red:** The Precious Blood, martyrdom, sacrificial love
- **Golden rays:** The Real Presence of Christ in the Blessed Sacrament
- **Altar:** "Introibo ad altare Dei" — the altar of God

## Style Notes

- **NO flat design.** The chalice should gleam, the arch should have depth, the red should be rich
- The chalice-and-host silhouette is paramount — it must be instantly recognizable from 20px to 1024px
- The Gothic arch provides the frame; don't let it overpower the central elements
- Gold should suggest real metalwork — slight gradients, highlights on the chalice cup
- The host should appear to glow — it is the source of light in the composition
- At small sizes (29-60px): simplify to arch + chalice + host silhouette on dark red
- Corner radius: standard iOS mask — design to full square

## Required Sizes (pixels, square PNG)

| Size | Usage |
|------|-------|
| 1024x1024 | App Store |
| 180x180 | iPhone @3x |
| 167x167 | iPad Pro @2x |
| 152x152 | iPad @2x |
| 120x120 | iPhone @2x |
| 76x76 | iPad @1x |
| 60x60 | Spotlight/Settings |
| 58x58 | Settings @2x |
| 40x40 | Spotlight @2x |
| 29x29 | Settings @1x |
| 20x20 | Notification @1x |

## Production Notes

- Render from SVG concept (`icon-concept.svg`)
- The chalice is the hero element — spend the most detail budget here
- Add subtle fabric texture to the altar cloth in final production
- Gold metalwork on chalice should show highlight/shadow modeling
- The IHS on the host needs to be legible at 120px; at smaller sizes, the host can be a plain white circle
- Test the arch-chalice-host silhouette at every size
