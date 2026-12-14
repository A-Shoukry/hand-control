#!/bin/bash
# Removes Hand Control on Mac/Linux (leaves Python itself installed).
pkill -f "HandControl/hand_control.py" 2>/dev/null || true
D="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
rm -rf "$HOME/HandControl" "$HOME/Desktop/Hand Control.command" "$HOME/Desktop/Stop Hand Control.command" \
  "$D/hand-control.desktop" "$D/stop-hand-control.desktop" \
  "$HOME/.local/share/applications/hand-control.desktop" "$HOME/.local/share/applications/stop-hand-control.desktop"
echo "Hand Control removed."
