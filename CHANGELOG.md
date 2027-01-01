# CharPosition changelog

### 1.9.1 · Independent combat settings and slider fixes

- In Settings → AddOns → CharPosition → Marker, each switch now has its own Combat only checkbox. To keep the marker visible between fights and see range colors only in combat, check Combat only next to Enable range alert and leave it unchecked next to Enable marker.
- Marker settings apply across your account. Range alerts and their combat setting are saved per specialization. Existing settings are preserved, and the new range checkbox starts unchecked.
- Range checks pause while the marker or its range colors are hidden. You can still simulate distances in the preview outside combat.
- Fixed missing slider handles, including offsets and rotation set to zero. Border width stays visible but dimmed in Full arrow mode.

### 1.9.1-beta.3 · Visible slider handles

- Position all ten slider handles when opening the settings, including offsets and rotation that start at zero. Saved values stay unchanged.
- Keep the border width handle visible but dimmed when Full arrow is selected. Switch to Outline to edit it.

### 1.9.1-beta.2 · Combat options beside each switch

- Align both Combat only checkboxes next to the corresponding marker and range switches. Turning a switch off dims its combat option and preserves the selection.
- Explain account-wide marker settings and per-specialization range alerts below the live status. Keep the explanation visible on the Marker tab when range alerts are off.
- Separate the live reference and alert state so long spell names fit above the help text.

### 1.9.1-beta.1 · Separate combat settings for the marker and glow

- On the Marker tab, use the two Combat only checkboxes to control the marker and its range glow. Select only Glow to keep the marker visible in its normal color between fights.
- The marker setting remains account-wide. Glow is saved per specialization and starts unchecked, including on upgrade. Both outlines and full marker colors follow it.
- Range checks pause while the glow is hidden. You can still simulate distances in the preview outside combat.

### 1.9.0 · Marker gallery and range alerts

- Open Settings → AddOns → CharPosition → Icons to choose from up to 18 markers, including six new designs for your character's feet. Save favorites, adjust rotation, size and position, and try a marker on your character for 10 seconds outside combat.
- Preview your character or the icon alone. Use the distance slider to compare a colored outline with a full marker tint.
- Enable range alerts on the Marker tab. Each specialization remembers its own settings. New profiles start with alerts off and select Melee or Caster / Healer based on specialization. Proximity is available for custom distances.
- Caster / Healer uses your spellbook or a spell you choose. By default, orange means too close to an enemy, green means optimal range or an ally within healing range, and red means out of range. Automatic proximity starts around 5 yards. Distance estimates can vary with target size and spell requirements.
- Your normal marker stays visible without a glow when there is no target or range cannot be confirmed. Range checks stop while the marker is hidden.
- Show only in combat now controls the entire marker. The previous separate combat-only alert setting is ignored. The marker appears as combat starts, even during an icon trial.
- Keep existing marker settings and specialization profiles. The settings panel now follows the WoW client language across 12 locales.

### 1.9.0-beta.20 · Combat-only visibility

- Show the marker immediately on entering combat, even if the combat lockdown flag has not changed yet. Hide it on leaving combat when combat-only mode is enabled.
- Restore the live marker when combat interrupts an icon trial. Keep the range alert optional and preserve all saved settings.

### 1.9.0-beta.19 · Client languages

- Use the WoW client language for settings, range states, the 18 icon names, addon descriptions, command help and diagnostics.
- Support English, Spanish, German, French, Italian, Brazilian Portuguese, Russian, Korean, Simplified Chinese and Traditional Chinese. Share Spanish across esES/esMX and English across enUS/enGB. Fall back to English for missing strings.
- Keep command syntax, icon IDs and saved settings independent of language.

### 1.9.0-beta.18 · Range toggle on the Marker tab

- Move Enable range alert below Enable marker. Keep it independent for each specialization.
- Disable the Range tab, hide the simulator and block gallery outline tests when range alerts are off. Show the normal marker without any range tint.
- Restore the range controls and a 4 yd preview when alerts are enabled. Keep the saved colors and range settings.

### 1.9.0-beta.17 · Range defaults by specialization

- Start new and reset profiles in Caster / Healer for ranged damage and healing specializations, or Melee for tanks and melee damage. Keep saved profiles and manual choices on specialization changes.
- Default Caster / Healer to Auto (about 5 yd). Spells with a longer minimum still raise the threshold. Proximity stays at 8 yd.
- Keep the existing alert toggle behavior. To change a saved caster threshold, select Auto in the Close menu.

### 1.9.0-beta.16 · Optimal range indicator

- Keep the normal marker color without a range outline when there is no reference or the check is unavailable.
- Show green at confirmed optimal caster range and for allies within healing range. Respect outline and full-marker settings in game and in the preview.

### 1.9.0-beta.15 · Refactored marker and range modules

- Separate profile migration, range sampling, drawing and positioning. Keep the existing settings, gallery, favorites and per-icon offsets.
- Load older caster profiles using one preset field. Preserve the active colors on upgrade.
- Validate the same file list for local installation and ZIP packaging. Add independent Lua regression and performance suites.

### 1.9.0-beta.14 · Range sampling and spellbook cache

- Reuse the spellbook across tab and reference changes. Refresh on spell, form and specialization changes, deferring reads while unused.
- Share protected range checks for enemies and allies. Keep unknown boss distances ahead of unconfirmed out-of-range alerts.

### 1.9.0-beta.13 · Lighter marker and settings updates

- Separate appearance and position changes from live range checks. Skip unchanged anchors, marker dimensions and line geometry.
- Update the distance preview independently and avoid rebuilding unaffected menus and gallery tiles. Adjustments during a trial keep the original ten-second timer.

### 1.9.0-beta.12 · Range and marker fixes

- Use another learned melee attack when the watched spell stops giving a result. Restricted values remain neutral.
- Remember custom colors and normal-color choices independently for each preset and specialization.
- Track zoom and mounts throughout an icon trial, even with a hidden marker. Report the effective vertical offset in diagnostics.

### 1.9.0-beta.11 · Consistent icon placement

- Align every marker with the original arrow in the character preview. The other 17 designs were anchored 22 UI units too high.
- Fit rotated, oversized and double markers to the available space below the boots. Keep the default 47 px chevron at full scale.
- Preserve the live marker, character trial, icon-only view and saved X/Y offsets.

### 1.9.0-beta.10 · More conservative melee estimates

- Keep using learned melee abilities first. For characters without one, Automatic melee now checks a shorter range than the manual 5-yard option.
- Try a second short-range item if the first returns no result. Keep a confirmed out-of-range result and show No reference when range cannot be determined.
- Identify estimated melee in the live status. The 5-yard preview is a simulation. Manual thresholds, caster spell checks and saved colors remain unchanged.

### 1.9.0-beta.9 · Range alerts before combat

- Enabled range alerts now follow marker visibility, including before a pull. The old per-specialization combat-only alert setting is ignored.
- Use Show only in combat on the Marker tab to hide the whole marker outside combat. Range checks stop while it is hidden.
- Keep existing range presets, colors, distances and marker positions.

### 1.9.0-beta.8 · Range buttons and character preview

- Show the selected range preset with the same native button appearance as Outline and Full arrow. Remove the custom frame and check mark. Clicking the selected preset can no longer overwrite manual changes.
- Lower the original arrow by another 14 UI units in the character preview. Fit the rotated arrow to the panel so the default single arrow keeps its full size.
- Keep the live marker, ten-second trial, other icons, icon-only view and saved settings unchanged.

### 1.9.0-beta.7 · Selected range preset

- Mark the selected Caster / Healer, Proximity or Melee button with a gold outline and check mark.
- Remember the last preset per specialization, including after manual edits and UI reloads. Older profiles use caster mode or the range threshold to infer the initial selection without changing saved settings.

### 1.9.0-beta.6 · One neutral range state

- Use one “No reference” button and live status when the target is missing or its range cannot be determined.
- Both cases show the WoW gold outline in outline mode and keep the normal marker color in full-marker mode. Saved colors and range profiles stay unchanged.

### 1.9.0-beta.5 · Original arrow preview alignment

- Lower the original arrow by 8 UI units when the character model is visible in the preview.
- Keep the live position, ten-second trial, saved offsets, other markers and icon-only preview unchanged.

### 1.9.0-beta.4 · Character preview, icon offsets and caster ranges

- Show your character in the preview or switch to the icon alone. Use the ten-second trial to check placement at your actual camera zoom.
- Adjust X/Y by up to 60 px per icon. Apply saves the offsets in addition to the general marker position. Center resets just the draft offsets.
- Select Caster / Healer to warn in orange near enemies (about 8 yd by default), keep normal colors in between and warn in red outside spell range. Choose separate enemy and ally spells per specialization or use automatic selection from your active spellbook. Allies only warn out of range.
- The safety distance is an estimate. A spell minimum may raise it to the next available threshold. Unavailable checks keep normal colors. Use Proximity for the old short-range preset. Existing profiles are unchanged until a preset is selected.

### 1.9.0-beta.3 · Foot markers

- Try six custom designs in Icons. Open reticle, Side pointers, Four corners and Orbit frame the feet. Downward tip points at the anchor and Footing underlines it.
- Keep the twelve native candidates, including the default arrow. The eight raid markers have been retired. A small gold tab now indicates favorites.
- Saved raid markers revert to the original arrow with their scale and rotation intact. Only retired icons are removed from favorites. Range settings are unchanged.

### 1.9.0-beta.2 · Visible range outlines

- Draw the outline in solid color using the marker silhouette as a mask. The icon's dark shadow no longer tints each outline layer.
- Keep the existing marker fill, double marker colors and 1–5 px width. The preview and live marker use the same rendering code.
- Show when the live alert is paused outside combat. Preview buttons remain available.

### 1.9.0-beta.1 · Native marker gallery

- Open Settings → AddOns → CharPosition → Icons to browse up to 20 native markers. The original arrow remains the default. Missing atlases are skipped.
- Hover for the resource name, mark favorites, rotate, scale or compare class color, three outline colors and a second marker.
- Try the preview on your character for 10 seconds outside combat. Stop it manually or enter combat to restore the live marker.
- Apply saves the icon, rotation and scale for the account. Test colors and the double marker preview leave existing preferences alone. Select Original and Apply to return to the original arrow.
- This test build uses the same Cmarker folder as 1.8.0. Install one version at a time.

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
