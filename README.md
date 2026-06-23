# reel2text

Turn an Instagram Reel into **LLM-readable text** with one command. It downloads the
reel, transcribes the audio, and samples keyframes (so a model can "see" on-screen
text and visuals), writing **one timestamped folder per reel**.

```
reel2text "https://www.instagram.com/reel/XXXXXXXXXXX/"
```

LLMs can't watch video. `reel2text` converts a reel into a transcript plus sampled
frames you can paste/attach to a model for analysis.

---

## Pipeline

| Stage | Tool | Notes |
|------|------|-------|
| Download | **yt-dlp** | standalone binary; reads **Safari** cookies for login-gated reels |
| Transcribe | **WhisperKit CLI** (`whisperkit-cli`) | headless, runs on the Apple Neural Engine — the same engine MacWhisper uses |
| Keyframes | **ffmpeg** | scene-change detection with a fixed-interval fallback |

**Why WhisperKit and not MacWhisper?** MacWhisper is GUI-first. Its `mw` CLI only shipped
in v13.20 and is merely *quasi*-headless (it drives the GUI app over a socket).
`whisperkit-cli` is the same WhisperKit engine, already installed, fully headless, and
needs no app update — so it's the default. **whisper.cpp** is the automatic fallback.

---

## Install

```bash
./install.sh
```

This copies `reel2text` to `~/.local/bin`, installs `yt-dlp` if missing, and checks
`ffmpeg` / `whisperkit-cli` (it never reinstalls something you already have).

### One-time setup
1. Log into **Instagram in Safari**.
2. Grant **Full Disk Access** to your terminal app so yt-dlp can read Safari cookies:
   *System Settings → Privacy & Security → Full Disk Access → add your terminal*, then
   quit and reopen the terminal.

> Chrome and Arc cookies **cannot** be decrypted on macOS in 2026 (App-Bound encryption),
> which is why Safari is the default. To use a different browser or an exported cookie file,
> see the environment variables below.

### Verify (no Instagram needed)
```bash
reel2text --selftest
```
Generates a short clip with speech + scene cuts and runs transcription + keyframe
extraction end-to-end.

---

## Usage

```bash
reel2text <instagram-reel-url>     # download + transcribe + keyframes
reel2text --selftest               # local pipeline check
reel2text --help
reel2text --version
```

### Output (per reel)

```
reel_20260623-141530_C8xYz12AbCd/
├── transcript.txt              spoken audio
├── transcript_timestamped.txt  same, with [mm:ss] segment times (when available)
├── frames/                     frame_01_t0.00s.jpg, frame_02_t2.10s.jpg, …
├── llm_context.md              transcript + frame index + metadata in one file
├── metadata.txt                url / uploader / caption / stats
└── video.mp4                   the downloaded reel
```

On success it prints the folder path and a ready-to-paste prompt for your LLM.
The easiest way to use the result: attach **`llm_context.md`** and the **`frames/`**
images to your model.

---

## Configuration (environment variables)

| Variable | Default | Meaning |
|---|---|---|
| `REEL2TEXT_OUT` | current dir | where the reel folder is created |
| `REEL2TEXT_MODEL` | `large-v3-v20240930_turbo` | WhisperKit model (`base` = small & fast) |
| `REEL2TEXT_LANG` | auto | force a language, e.g. `en` |
| `REEL2TEXT_MAX_FRAMES` | `25` | cap on extracted keyframes |
| `REEL2TEXT_SCENE_THRESHOLD` | `0.4` | scene sensitivity (lower = more frames) |
| `REEL2TEXT_KEEP_VIDEO` | `1` | `0` to delete `video.mp4` after processing |
| `REEL2TEXT_COOKIES_BROWSER` | `safari` | browser for `--cookies-from-browser` |
| `REEL2TEXT_COOKIES_FILE` | — | path to a Netscape `cookies.txt` (overrides browser) |

Example — smaller model, more frames, delete the video afterwards:
```bash
REEL2TEXT_MODEL=base REEL2TEXT_MAX_FRAMES=40 REEL2TEXT_KEEP_VIDEO=0 \
  reel2text "https://www.instagram.com/reel/XXXXXXXXXXX/"
```

Using an exported cookie file instead of Safari (install the **"Get cookies.txt LOCALLY"**
browser extension, export `instagram.com`):
```bash
REEL2TEXT_COOKIES_FILE=~/instagram_cookies.txt \
  reel2text "https://www.instagram.com/reel/XXXXXXXXXXX/"
```

---

## Graceful failure handling

| Situation | What reel2text does |
|---|---|
| Instagram extractor broken/stale | auto `yt-dlp --update-to nightly`, retry once |
| Login wall / rate limit | clear guidance (Safari login + Full Disk Access), exits non-zero |
| Cookies unreadable | exact Full Disk Access / cookies.txt steps |
| Reel has no audio track | notes it in `transcript.txt`, still extracts keyframes |
| WhisperKit fails | falls back to **whisper.cpp** (auto-installs + downloads a model) |
| Both transcribers fail | notes it, keeps keyframes (still useful) |
| Scene detection finds ≤1 frame | switches to fixed-interval sampling |

---

## Requirements

- macOS on Apple Silicon
- `ffmpeg` (`brew install ffmpeg`)
- `whisperkit-cli` (`brew install whisperkit-cli`) — or rely on the whisper.cpp fallback
- `yt-dlp` (installed by `install.sh`)
- `python3` (optional, for richer metadata, timestamps, and frame capping; degrades gracefully)

## Troubleshooting

- **"Could not read cookies" / "Operation not permitted"** → grant Full Disk Access to your
  terminal and restart it; confirm you're logged into Instagram in Safari.
- **"login required" / "rate-limit"** → wait a few minutes, ensure the Safari login is valid,
  or use `REEL2TEXT_COOKIES_FILE`.
- **First run is slow** → it's downloading the WhisperKit model once into `~/.cache/huggingface`.
- **Download keeps failing on one reel** → the Instagram extractor may be temporarily broken;
  run `yt-dlp --update-to nightly` (reel2text also tries this automatically).
