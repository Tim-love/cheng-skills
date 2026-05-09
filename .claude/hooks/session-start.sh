#!/bin/bash
# SessionStart hook for cheng-skills.
# Installs runtime deps that the skills (english-to-video, wechat-to-lark) need.
# Runs only in remote (Claude Code on the web) sessions.
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

log() { echo "[session-start] $*"; }

# 1. ffmpeg (used by both skills for audio/video processing)
if ! command -v ffmpeg >/dev/null 2>&1; then
  log "installing ffmpeg via apt-get"
  export DEBIAN_FRONTEND=noninteractive
  # Some sandboxes have stale 3rd-party PPAs that 403 on update; ignore those —
  # ffmpeg lives in the main Ubuntu repos and apt will use the existing cache.
  apt-get update -qq -o Acquire::AllowInsecureRepositories=true 2>/dev/null || true
  apt-get install -y -qq ffmpeg
else
  log "ffmpeg already present"
fi

# 2. Python packages
#    - Pillow: subtitle rendering in english-to-video
#    - edge-tts: primary TTS in english-to-video
#    - playwright: 公众号 fetcher in wechat-to-lark
log "installing python packages (Pillow, edge-tts, playwright)"
pip3 install -q --no-input Pillow edge-tts playwright

# 3. Playwright Chromium browser (used by the wechat-to-lark 公众号 fetcher).
#    Best-effort: cdn.playwright.dev may be blocked by sandbox egress allowlists.
if [ ! -d "${HOME}/.cache/ms-playwright" ] || [ -z "$(ls -A "${HOME}/.cache/ms-playwright" 2>/dev/null)" ]; then
  log "installing playwright chromium (best-effort)"
  python3 -m playwright install chromium 2>&1 | tail -5 || \
    log "warn: chromium install failed; install manually if you need the 公众号 fetcher"
else
  log "playwright chromium already cached"
fi

# 4. lark-cli (used by wechat-to-lark to write to Feishu/Lark).
#    Best-effort: npm registry may be blocked by sandbox egress allowlists.
if ! command -v lark-cli >/dev/null 2>&1; then
  log "installing @larksuite/cli (best-effort)"
  npm install -g --silent @larksuite/cli 2>&1 | tail -5 || \
    log "warn: lark-cli install failed; install manually if you need to write to Lark"
else
  log "lark-cli already present"
fi

log "done"
