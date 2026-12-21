#!/bin/sh
set -eu
cd "$(dirname "$0")"
if ! command -v godot >/dev/null; then
    echo 'Install Godot 4.7 or newer and make godot available on PATH.' >&2
    exit 1
fi
if [ ! -e .godot/global_script_class_cache.cfg ]; then
    godot --headless --editor --import
fi
exec godot "$@"
