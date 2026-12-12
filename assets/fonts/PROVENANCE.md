# Font provenance

`noto_sans_tc.tres` is a Godot FontFile resource embedding a subset of
**Noto Sans TC** (Traditional Chinese), weight 400.

- Source: https://github.com/google/fonts (ofl/notosanstc), variable
  font instanced at wght=400 with fontTools, then subset to the
  characters used by the game's UI text (494 unique characters).
- Licence: SIL Open Font License 1.1 (OFL). The subset is a modified
  version; it is not sold separately and keeps the Noto name only for
  provenance, per OFL terms for modified versions distributed with
  software.
- Why embedded: the Godot web export has no system-font fallback, so
  without an embedded CJK font all Chinese UI text renders as tofu
  boxes. The .tres is a text resource (base64 PackedByteArray), so it
  can be committed through the GitHub App like other text files.
- Regenerate if new UI text adds characters: re-extract unique
  characters from scripts/ and scenes/, re-subset, re-save the .tres.
