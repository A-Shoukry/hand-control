#!/bin/bash
# Removes Hand Control (leaves Python itself installed).
pkill -f "HandControl/hand_control.py" 2>/dev/null || true
rm -rf "$HOME/HandControl" "$HOME/Desktop/Hand Control.command" "$HOME/Desktop/Stop Hand Control.command"
echo "Hand Control removed."
