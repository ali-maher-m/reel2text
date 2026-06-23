#!/usr/bin/env bash
#
# install.sh — set up the `reel2text` command on macOS.
#   • copies reel2text to ~/.local/bin (on your PATH)
#   • installs the yt-dlp standalone binary if missing (others are checked, not reinstalled)
#   • prints the one-time Safari / Full Disk Access setup steps
#
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[32m  ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[33m  !\033[0m %s\n' "$*" >&2; }

say "Installing reel2text to $BIN"
mkdir -p "$BIN"
cp "$HERE/reel2text" "$BIN/reel2text"
chmod +x "$BIN/reel2text"
ok "Installed $BIN/reel2text"

case ":$PATH:" in
  *":$BIN:"*) ok "$BIN is on your PATH" ;;
  *) warn "$BIN is not on your PATH. Add this to ~/.zshrc:"
     printf '       export PATH="$HOME/.local/bin:$PATH"\n' ;;
esac

say "Checking dependencies"
if command -v ffmpeg >/dev/null 2>&1; then ok "ffmpeg  $(ffmpeg -version 2>/dev/null | head -1 | awk '{print $3}')"
else warn "ffmpeg missing — install with: brew install ffmpeg"; fi

if command -v whisperkit-cli >/dev/null 2>&1; then ok "whisperkit-cli (primary transcriber) present"
else warn "whisperkit-cli missing — install with: brew install whisperkit-cli   (or rely on the whisper.cpp fallback)"; fi

if command -v yt-dlp >/dev/null 2>&1 || [ -x "$BIN/yt-dlp" ]; then
  ok "yt-dlp present"
else
  say "Installing yt-dlp standalone binary (supports self-update for Instagram fixes)…"
  if curl -fL --progress-bar -o "$BIN/yt-dlp" \
       "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_macos"; then
    chmod +x "$BIN/yt-dlp"; ok "Installed yt-dlp $("$BIN/yt-dlp" --version 2>/dev/null)"
  else
    warn "Could not download yt-dlp. Install manually: brew install yt-dlp"
  fi
fi

cat <<'EOF'

Next steps (one time):
  1. Log into Instagram in Safari.
  2. Grant Full Disk Access to your terminal app so yt-dlp can read Safari cookies:
       System Settings -> Privacy & Security -> Full Disk Access -> add your terminal,
       then quit and reopen the terminal.

Verify the pipeline without Instagram:
  reel2text --selftest

Then use it:
  reel2text "https://www.instagram.com/reel/XXXXXXfXXXX/"

(The first real run downloads a WhisperKit model once, ~0.6-1.5 GB.)
EOF
