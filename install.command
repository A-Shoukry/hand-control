#!/bin/bash
# Double-click installer: runs install.sh from this folder.
cd "$(dirname "$0")" && bash ./install.sh
echo; read -n 1 -s -r -p "Press any key to close this window..."
