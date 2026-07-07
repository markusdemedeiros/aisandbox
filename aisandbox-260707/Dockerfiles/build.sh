#!/bin/bash
set -e

PROFILE="${1:-personal}"
VOLUME="claude-creds-$PROFILE"
VIBE_VOLUME="vibe"

case "$PROFILE" in
  personal|work|vibe|glm) ;;
  *)
    echo "Usage: build.sh <profile>" >&2
    echo "  <profile> must be one of: personal work vibe glm" >&2
    exit 1
    ;;
esac

ask() {
  read -p "$1 [y/N] " answer
  [[ "$answer" =~ ^[Yy] ]]
}

echo "=== Profile: $PROFILE (volume: $VOLUME) ==="
echo ""

if ask "Build the aisandbox image?"; then
  echo "=== Building aisandbox image ==="
  docker build -t aisandbox .
  echo ""
fi

# ── Per-profile tool setup ──
case "$PROFILE" in
  personal|work)
    if ask "Log into Claude Code ($PROFILE)?"; then
      echo "=== Logging into Claude Code ($PROFILE) ==="
      echo "Complete the browser login when prompted, then type 'exit' to continue."
      echo ""
      docker run -it --name "claude-setup-$PROFILE" \
        -v "$VOLUME:/home/dev/.claude" \
        aisandbox claude
      docker rm "claude-setup-$PROFILE"
      echo ""
    fi

    if ask "Inject .claude.json into $VOLUME?"; then
      echo "=== Injecting .claude.json into $VOLUME ==="
      docker run --rm -v "$VOLUME:/data" alpine \
        sh -c 'echo "{\"hasCompletedOnboarding\":true,\"installMethod\":\"native\"}" > /data/.claude.json && chown 1000:1000 /data/.claude.json'
      echo ""
    fi
    ;;

  glm)
    if ask "Configure GLM (z.ai) settings in $VOLUME?"; then
      echo "=== Configuring GLM (z.ai) for Claude Code ==="
      read -rsp "Paste your z.ai API key: " ZAI_API_KEY
      echo ""
      if [[ -z "$ZAI_API_KEY" ]]; then
        echo "No API key entered; skipping GLM configuration." >&2
      else
        # Write settings.json (with the z.ai env block) into the volume,
        # owned by dev (uid 1000). Passed via env to avoid quoting issues.
        docker run --rm -e ZAI_API_KEY="$ZAI_API_KEY" -v "$VOLUME:/data" alpine \
          sh -c 'cat > /data/settings.json <<EOF
{
    "env": {
        "ANTHROPIC_AUTH_TOKEN": "$ZAI_API_KEY",
        "ANTHROPIC_BASE_URL": "https://api.z.ai/api/anthropic",
        "ANTHROPIC_DEFAULT_HAIKU_MODEL": "glm-4.7",
        "ANTHROPIC_DEFAULT_SONNET_MODEL": "glm-5.2",
        "ANTHROPIC_DEFAULT_OPUS_MODEL": "glm-5.2",
        "CLAUDE_CODE_AUTO_COMPACT_WINDOW": "1000000",
        "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": 1,
        "API_TIMEOUT_MS": "3000000"
    }
}
EOF
echo "{\"hasCompletedOnboarding\":true,\"installMethod\":\"native\"}" > /data/.claude.json
chown -R 1000:1000 /data'
        echo "GLM settings written to $VOLUME/settings.json"
      fi
      echo ""
    fi
    ;;

  vibe)
    if ask "Log into Mistral Vibe CLI?"; then
      echo "=== Logging into Mistral Vibe CLI ==="
      echo "Complete the login when prompted, then type 'exit' to continue."
      echo ""
      docker run -it --name "vibe-setup" \
        -v "$VOLUME:/home/dev/.claude" \
        -v "$VIBE_VOLUME:/home/dev/.vibe" \
        aisandbox vibe
      docker rm "vibe-setup"
      echo ""
    fi
    ;;
esac

echo "=== Done! ==="
