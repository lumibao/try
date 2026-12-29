# AUDIO_MANIFEST.md — OPEN LATE: AFTER HOURS

## Status summary

- **No audio assets are available** in this environment.
- Audio is **implemented as a logical layer**: `Config.AUDIO` defines the
  sound keys, volume controls, and a `sounds` map. The audio system is
  wired to play sounds by key from `ServerStorage/Audio` (or
  `ReplicatedStorage`).
- **Assets are pending external creation.** Until Sound objects are placed
  at the documented paths, the audio layer is structurally complete but
  silent. No fake audio IDs are claimed.

## Volume model

| Setting | Default | Persisted |
|---|---|---|
| Master | 0.8 | Yes (profile.settings.masterVolume) |
| SFX | 0.9 | Yes (profile.settings.sfxVolume) |
| Music | 0.5 | Yes (profile.settings.musicVolume) |

Adjustable in `SettingsGui.lua`; changes are sent to the server and saved
in the player profile.

## Required sound effects

| Key | Context | Asset path (ServerStorage/Audio) |
|---|---|---|
| `scan` | Scanning a product | `scan.wav` |
| `beep` | Register beep | `beep.wav` |
| `register` | Cash register | `register.wav` |
| `door` | Automatic/fridge doors | `door.wav` |
| `fridge` | Refrigerator hum/open | `fridge.wav` |
| `footstep` | Walking | `footstep.wav` |
| `cook` | Cooking / coffee | `cook.wav` |
| `notification` | UI/achievement | `notification.wav` |
| `mystery` | Mystery sting | `mystery.wav` |
| `rain` | Exterior rain ambience | `rain.wav` |
| `ambience` | Store interior ambience | `ambience.wav` |

## Synchronization

- Object sounds sync to animation markers (see `ANIMATION_MANIFEST.md`):
  e.g. the register `beep` plays at the scan animation's end marker.
- Event sounds (blackout, CCTV anomaly) are triggered by the
  `TriggerEvent` remote from `EventService`.

## Required action

1. Create/source the sound effects above.
2. Place them in `ServerStorage/Audio/` with the documented filenames.
3. The audio layer references them by key via `Config.AUDIO.sounds`; no
   code changes are needed beyond ensuring the Sound objects exist.
4. Until assets exist, the game runs silently with all other systems
   functional.
