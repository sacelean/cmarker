# CharPosition changelog

### 1.8.1 · Visible range outlines

- Draw the outline in solid color using the marker silhouette as a mask. The icon's dark shadow no longer tints each outline layer.
- Keep the existing marker fill, double marker colors and 1–5 px width. The preview and live marker use the same rendering code.
- Show when the live alert is paused outside combat. Preview buttons remain available.

### 1.8.0 · Range alerts and live marker preview

- Configure the marker and range alerts in Settings → AddOns → CharPosition. Spanish and English panels include a separate preview and live status.
- Choose an outline (1–5 px) or full arrow tint. The outline turns WoW gold without a reference. Unavailable checks, friendly units and dead targets keep normal colors.
- Track the current target, focus, an individual boss or any boss. Automatic melee uses a known melee spell when available. Otherwise it estimates proximity using a nominal five-yard item check.
- Choose approximate thresholds of 5, 8, 10, 15, 20, 25, 30 or 40 yards. Combat reach and target size can change the result. The preview slider simulates distance.
- Range alerts start disabled on fresh installations. Each specialization inherits the original 1.7 character settings. General marker settings remain account-wide.
- The Caster / Healer and Melee buttons apply presets immediately, including alert colors. The range panel replaces the 1.7 melee chat commands. Existing general commands remain available.

### 1.7.0 · Optional melee range colors

- Enable melee range per character in CharPosition settings or with `/cmarker melee on`. Disabled by default. Use `/cmarker melee off` to restore normal colors.
- Choose separate colors for targets in range (green) and out of range (red). An independently colored second arrow keeps its own color.
- Uses the range of a known melee ability, not an exact distance. Check the ability with `/cmarker melee status`. Friendly, dead or missing targets and unavailable checks keep the normal marker color.
- Range tracking uses Blizzard events only while the option is enabled and the marker is shown.

### 1.6.5 · WoW 12.1.7 compatibility

- Updated the interface version to 120107 for World of Warcraft 12.1.7.
- Standardized local installation, packaging and CurseForge publishing scripts.

### 1.6.4 · August 17, 2026

- Released on CurseForge for WoW Retail 12.1.0.

### 1.6.3 · August 16, 2026

- Released on CurseForge for WoW Retail 12.0.5.
