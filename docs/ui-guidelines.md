# UI guidelines (design system + feel rules)

Every screen and every PR under `src/game/` and `scenes/` follows these. Goal: Marvel-Snap-level polish with an original Persian look, for young players on cheap Android phones.

## Look (one design system)
- Ground: night lapis (`#070a26` edge → `#1d2f86` centre) with the faint gold 8-point star pattern (`battle_background.gdshader`, `menu_background.gdshader`).
- Colours: gold `#f5d27a` = reward, title, farr; turquoise `#17a99a` = player, cost; vermilion `#d9432b` = opponent, danger. No other accent colours.
- Rarity is fixed everywhere (card frame, chest, reward glow): common = clay, rare = copper, epic = gold + foil, legendary = lapis + gold edge + blue glow. Source: `CardLook.RARITY_METAL`.
- Card: mihrab-arch art window, cost = turquoise 8-point star (top right), power = gold shield (bottom left). Art from `assets/art/cards/<id>.png`.
- Fonts: Lalezar for titles, numbers and buttons; Vazirmatn for body text. Persian digits in UI (`Fa.digits`). Only OFL/MIT/CC0 assets, listed in `docs/THIRD_PARTY.md`.
- Buttons: 3D style from `board_theme.tres` (gold = main action, red `RajazButton` = risky, `GhostButton` = back/retreat). Min touch height 56 px at 720×1280; main actions in the bottom third.

## Feel (every touch answers)
- Every button: `UiMotion.add_press_bounce` (scale, click sound, 8 ms haptic).
- Number changes: `Juice.float_number` + pulse; big hits: `Juice.shake` + haptic.
- Climax moments (card reveal, location reveal, victory, chest open) get a short pause, light (`Juice.flash_ring`, shader flash) and a sound.
- Nudge the next action: `UiMotion.nudge` (end turn pulses when farr is spent).

## Performance and options
- 60 fps on a mid-range phone, Compatibility renderer; shaders only, no large textures for frames.
- Settings has "جلوه‌های سبک" (`SettingsStore.light_effects`): no foil, glow, embers or screen shake. New effects must respect it.
- Settings has a vibration toggle; always go through `Haptics.buzz`.

## RTL and accessibility
- Root Controls `LAYOUT_DIRECTION_RTL`; mirror arrows and slide directions.
- Never colour alone: the leading side's power gem is also larger; costs/powers always show the number.
- All text via `tr()` keys in `assets/i18n/strings.csv`.
- Text colours stay opaque (alpha 1): a translucent colour blends twice where joined Persian letters overlap and leaves light seams. Pre-blend against the background instead.

## Tutorial and sound (next)
- Tutorial shows, not tells: a hand pointer drags the first card; at most 10 words per hint.
- Sound: tanbak/daf for reveal, karna for victory, one sound per rarity on chest open.
