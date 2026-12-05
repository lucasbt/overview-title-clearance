#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Generates the "before" and "after" screenshots in assets/screenshots/ from an
# isolated, headless GNOME Shell (private D-Bus and settings; nothing from your
# desktop appears). "before" has the extension disabled, "after" has it enabled.
#
# Usage: tools/screenshots.sh [outdir]
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTDIR="${1:-$ROOT/assets/screenshots}"
MODE="${_OTC_MODE:-}"

if [[ -z "$MODE" ]]; then
    for cmd in gnome-shell dbus-run-session gnome-extensions gdbus gnome-text-editor; do
        command -v "$cmd" >/dev/null || { echo "missing: $cmd" >&2; exit 2; }
    done
    mkdir -p "$OUTDIR"
    for mode in before after; do
        log="$(mktemp)"
        rc=0
        env _OTC_MODE="$mode" timeout 150 dbus-run-session -- \
            bash "${BASH_SOURCE[0]}" "$OUTDIR" >"$log" 2>&1 || rc=$?
        grep -E "^(shot|FAIL)" "$log" || true
        [[ "$rc" == 0 ]] || { echo "FAIL: $mode (exit $rc)"; tail -20 "$log"; rm -f "$log"; exit 1; }
        rm -f "$log"
    done
    exit 0
fi

UUID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["uuid"])' "$ROOT/metadata.json")"
WORK="$(mktemp -d)"
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$WORK" /tmp/overview-title-clearance' EXIT

export XDG_DATA_HOME="$WORK/data" XDG_CONFIG_HOME="$WORK/config" XDG_CACHE_HOME="$WORK/cache"
mkdir -p "$XDG_CONFIG_HOME/glib-2.0/settings"
(cd "$ROOT" && gnome-extensions pack --force --extra-source=geometry.js \
    --out-dir "$WORK" . >/dev/null)
gnome-extensions install --force "$WORK/$UUID.shell-extension.zip" >/dev/null

enabled="['$UUID']"
[[ "$MODE" == "before" ]] && enabled="[]"
export GSETTINGS_BACKEND=keyfile
cat > "$XDG_CONFIG_HOME/glib-2.0/settings/keyfile" <<KEYS
[org/gnome/shell]
enabled-extensions=$enabled
disable-user-extensions=false
welcome-dialog-last-shown-version='999'
KEYS

# A neutral document to show in the window (public text from this repository).
# A fixed, readable path, so the window title is the same on every run.
DOCDIR="/tmp/overview-title-clearance"
rm -rf "$DOCDIR" && mkdir -p "$DOCDIR"
DOC="$DOCDIR/README.md"
cp "$ROOT/README.md" "$DOC"

DISPLAY_NAME="otc-shot-$$"
gnome-shell --headless --wayland --no-x11 --unsafe-mode \
    --wayland-display="$DISPLAY_NAME" --virtual-monitor 1600x900 >"$WORK/shell.log" 2>&1 &

eval_js() {
    timeout 20 gdbus call --session --dest org.gnome.Shell --object-path /org/gnome/Shell \
        --method org.gnome.Shell.Eval "$1" 2>&1
}

for _ in $(seq 1 60); do eval_js "1" | grep -q "true" && break; sleep 1; done
eval_js "1" | grep -q "true" || { echo "FAIL: shell did not start"; exit 1; }
sleep 2

WAYLAND_DISPLAY="$DISPLAY_NAME" gnome-text-editor --new-window "$DOC" >/dev/null 2>&1 &
for _ in $(seq 1 40); do
    eval_js "global.get_window_actors().length" | grep -q "'1'" && break
    sleep 1
done
eval_js "global.get_window_actors().forEach(w => w.meta_window.maximize()); 1" >/dev/null
sleep 2

eval_js "Main.overview.show(); 1" >/dev/null
sleep 4
# Show the window caption (it is normally shown while hovering the window).
eval_js "(() => { const walk = a => {
    if (a._title && a.metaWindow && typeof a.showOverlay === 'function') a.showOverlay(false);
    a.get_children().forEach(walk); };
    walk(Main.layoutManager.overviewGroup); return 1; })()" >/dev/null
sleep 2

OUT="$OUTDIR/$MODE.png"
res="$(timeout 20 gdbus call --session --dest org.gnome.Shell.Screenshot \
    --object-path /org/gnome/Shell/Screenshot \
    --method org.gnome.Shell.Screenshot.Screenshot false false "$OUT" 2>&1)"
[[ -s "$OUT" ]] || { echo "FAIL: screenshot not written: $res"; exit 1; }
echo "shot $MODE -> $OUT"
