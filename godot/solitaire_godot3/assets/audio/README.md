# Audio

Sound effects for the solitaire project. All effects are
pre-generated WAV files (PCM, 44.1 kHz) that the sound-player
scenes `preload` - nothing is decoded or synthesized at play
time.

## card-place-1.wav ... card-place-4.wav

Card-placement sounds played when a card lands on a pile
(Klondike).

- **Source:** Kenney - "Casino Audio"
  (<https://kenney.nl/assets/casino-audio>), files
  `Audio/card-place-1.ogg` ... `card-place-4.ogg` from
  `kenney_casino-audio.zip`.
- **Author:** Kenney (kenney.nl)
- **License:** CC0 1.0 Universal Public Domain - free for
  commercial and personal use, no attribution required.
- **Format:** originally OGG Vorbis, sub-second foley hits;
  transcoded to 16-bit PCM WAV (stereo, 44.1 kHz) and trimmed
  of leading/trailing silence via
  `ogg-to-wav --trim-silence card-place-N.ogg` (the
  `rust/script-tools` subcommand in `godot-tetris`) so drops
  sound immediately. See
  `docs/assets/used/KENNEY_CASINO_AUDIO.MD` for full provenance
  and `docs/technical/GODOT_AUDIO_OGG_VS_WAV.MD` for what the
  format choice does and does not change.
- **Retrieved:** 2025-12-19; transcoded 2026-12-24.
