#!/bin/sh
# Install Otto: link this repository to ~/.agents/skills/otto, create the config file if missing, and add the
# login item that restores the orchestrator and its efforts at login.
#   ./install.sh          refuse when ~/.agents/skills/otto is something other than a link to this repository
#   ./install.sh --force  move that path aside to a timestamped backup first
set -eu

REPO=$(cd "$(dirname "$0")" && pwd -P)
SKILL="$HOME/.agents/skills/otto"
OTTO_HOME="${OTTO_HOME:-$HOME/.agents/otto}"
PLIST="$HOME/Library/LaunchAgents/com.otto.restore.plist"
FORCE=0

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

mkdir -p "$(dirname "$SKILL")"
if [ -L "$SKILL" ] && [ "$(cd "$SKILL" && pwd -P)" = "$REPO" ]; then
  echo "skill: $SKILL already links to $REPO"
else
  if [ -e "$SKILL" ] || [ -L "$SKILL" ]; then
    if [ "$FORCE" -ne 1 ]; then
      echo "$SKILL exists and is not a link to $REPO; rerun with --force to move it aside" >&2
      exit 1
    fi
    BACKUP="$SKILL.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$SKILL" "$BACKUP"
    echo "skill: moved the old $SKILL to $BACKUP"
  fi
  ln -s "$REPO" "$SKILL"
  echo "skill: linked $SKILL -> $REPO"
fi

mkdir -p "$OTTO_HOME"
if [ -e "$OTTO_HOME/config.json" ]; then
  echo "config: $OTTO_HOME/config.json exists, left as it is"
else
  cp "$REPO/config.example.json" "$OTTO_HOME/config.json"
  echo "config: wrote $OTTO_HOME/config.json from config.example.json; edit it (see README.md)"
fi

mkdir -p "$(dirname "$PLIST")"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.otto.restore</string>
  <key>ProgramArguments</key><array><string>$SKILL/launchd/restore.sh</string></array>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$OTTO_HOME/restore.log</string>
  <key>StandardErrorPath</key><string>$OTTO_HOME/restore.log</string>
</dict>
</plist>
PLIST
chmod +x "$REPO/launchd/restore.sh" "$REPO/bin/otto"
echo "login item: wrote $PLIST; it runs at the next login"
