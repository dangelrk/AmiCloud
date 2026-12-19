#!/bin/sh
# amicloud-commander for the shell: runs the program in the bundle next to it
exec "$(dirname "$0")/AmiCloud Commander.app/Contents/MacOS/AmiCloud Commander" "$@"
