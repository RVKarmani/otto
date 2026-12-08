#!/bin/sh
# Run at login by the LaunchAgent com.otto.restore: start the Rex server and bring back the orchestrator
# and every effort's tabs, each agent resuming its conversation. `otto restore` leaves open tabs alone.
REX_DIR="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
export PATH="$REX_DIR:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
echo "--- $(date)"
rex server start >/dev/null 2>&1 || true
exec "$HOME/.agents/skills/otto/bin/otto" restore --wait 180
