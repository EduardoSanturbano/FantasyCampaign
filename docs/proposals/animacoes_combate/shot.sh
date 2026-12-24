#!/bin/bash
# shot.sh <out.png> <query> <w> <h>: a picture of the page (a sheet of frames), to check the motions
"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --user-data-dir="$(cygpath -w "$(dirname "$1")/edge_$(basename "$1" .png)")" --use-angle=swiftshader --enable-unsafe-swiftshader --hide-scrollbars --screenshot="$(cygpath -w "$1")" --window-size=$3,$4 "file:///$(cygpath -m "$PWD")/animacoes.html?$2$5" >/dev/null 2>&1
