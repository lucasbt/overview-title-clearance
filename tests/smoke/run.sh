#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Smoke test. Starts an isolated, headless GNOME Shell (private D-Bus, private
# settings, own Wayland display; it does not touch the running desktop), installs
# the packed extension, opens two maximized windows on two workspaces and checks:
#   - the extension becomes ACTIVE and the Shell logs no JS errors;
#   - in the Overview, no window title is drawn over the dash, on the focused
#     workspace, after switching to the other one, and after reopening.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Run everything inside a private session bus. Output goes to a file because the
# bus leaves background services that would keep a pipe open forever.
if [[ -z "${_OTC_INNER:-}" ]]; then
    for cmd in gnome-shell dbus-run-session gnome-extensions gdbus python3 gnome-text-editor; do
        command -v "$cmd" >/dev/null || { echo "missing: $cmd" >&2; exit 2; }
    done
    OUT="$(mktemp)"
    rc=0
    env _OTC_INNER=1 timeout 180 dbus-run-session -- bash "${BASH_SOURCE[0]}" >"$OUT" 2>&1 || rc=$?
    grep -Ev '^(dbus-daemon|\(|\*\*|$)|libedbus|AT-SPI|atspi' "$OUT" || true
    rm -f "$OUT"
    exit "$rc"
fi

UUID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["uuid"])' "$ROOT/metadata.json")"
WORK="$(mktemp -d)"
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$WORK"' EXIT

export XDG_DATA_HOME="$WORK/data" XDG_CONFIG_HOME="$WORK/config" XDG_CACHE_HOME="$WORK/cache"
mkdir -p "$XDG_CONFIG_HOME/glib-2.0/settings"

# Install the packed extension, exactly what would be uploaded.
(cd "$ROOT" && gnome-extensions pack --force --extra-source=geometry.js \
    --out-dir "$WORK" . >/dev/null)
gnome-extensions install --force "$WORK/$UUID.shell-extension.zip" >/dev/null

export GSETTINGS_BACKEND=keyfile
cat > "$XDG_CONFIG_HOME/glib-2.0/settings/keyfile" <<KEYS
[org/gnome/shell]
enabled-extensions=['$UUID']
disable-user-extensions=false
welcome-dialog-last-shown-version='999'
KEYS

DISPLAY_NAME="otc-smoke-$$"
LOG="$WORK/shell.log"
gnome-shell --headless --wayland --no-x11 --unsafe-mode \
    --wayland-display="$DISPLAY_NAME" --virtual-monitor 1280x800 >"$LOG" 2>&1 &

eval_js() {
    timeout 20 gdbus call --session --dest org.gnome.Shell --object-path /org/gnome/Shell \
        --method org.gnome.Shell.Eval "$1" 2>&1
}

fail() { echo "FAIL: $*"; tail -25 "$LOG" | sed 's/^/    /'; exit 1; }

ready=0
for _ in $(seq 1 60); do
    eval_js "1" | grep -q "true" && { ready=1; break; }
    sleep 1
done
[[ "$ready" == 1 ]] || fail "shell did not start"
sleep 2

state="$(timeout 20 gnome-extensions info "$UUID" | sed -n 's/^ *State: //p')"
echo "extension state: $state"
[[ "$state" == "ACTIVE" ]] || fail "extension is not ACTIVE (state: $state)"

# Two windows, maximized, one per workspace.
for i in 1 2; do
    WAYLAND_DISPLAY="$DISPLAY_NAME" gnome-text-editor --new-window >/dev/null 2>&1 &
done
for _ in $(seq 1 40); do
    eval_js "global.get_window_actors().length" | grep -q "'2'" && break
    sleep 1
done
eval_js "global.get_window_actors().length" | grep -q "'2'" || fail "windows did not open"
eval_js "global.workspace_manager.append_new_workspace(false, global.get_current_time()); 1" >/dev/null
eval_js "(() => { const a = global.get_window_actors().map(w => w.meta_window);
    a.forEach(w => w.maximize());
    a[1].change_workspace_by_index(1, false); return 1; })()" >/dev/null
eval_js "global.workspace_manager.get_workspace_by_index(0).activate(global.get_current_time()); 1" >/dev/null
sleep 1

measure() {   # $1 = label
    local raw json
    raw="$(eval_js "$(cat "$ROOT/tests/smoke/measure.js")")"
    json="$(sed -E "s/^\(true, '(.*)'\)\$/\1/" <<<"$raw")"
    python3 - "$1" "$json" <<'PY'
import json, sys
label, raw = sys.argv[1], sys.argv[2]
try:
    # Eval returns the JSON as a string; gdbus prints it with escaped quotes.
    previews = json.loads(raw.replace("\\\\", "\\"))
    if isinstance(previews, str):
        previews = json.loads(previews)
except ValueError:
    print(f"FAIL [{label}]: could not read measurement: {raw[:900]}")
    sys.exit(1)
if len(previews) < 2:
    print(f"FAIL [{label}]: expected 2 window previews, got {len(previews)}")
    sys.exit(1)
bad = [p for p in previews if p["titleBottom"] > p["dashTop"]]
for p in sorted(previews, key=lambda p: p["ws"]):
    flag = "OVERLAPS DASH" if p in bad else "ok"
    print(f"  [{label}] ws{p['ws'] + 1}: title bottom {p['titleBottom']} / dash top {p['dashTop']}  {flag}")
sys.exit(1 if bad else 0)
PY
}

status=0
step() {   # $1 = label
    sleep 4
    measure "$1" || status=1
}

echo "overview on workspace 1"
eval_js "Main.overview.show(); 1" >/dev/null; step "open on ws1"

echo "switch to workspace 2 inside the overview"
eval_js "global.workspace_manager.get_workspace_by_index(1).activate(global.get_current_time()); 1" >/dev/null
step "switched to ws2"

echo "close and reopen on workspace 2"
eval_js "Main.overview.hide(); 1" >/dev/null; sleep 2
eval_js "Main.overview.show(); 1" >/dev/null; step "reopen on ws2"
eval_js "Main.overview.hide(); 1" >/dev/null; sleep 1

if grep -E "JS ERROR|JS WARNING.*$UUID|$UUID.*[Ee]rror" "$LOG" >"$WORK/errors.txt"; then
    echo "FAIL: errors in the shell log"
    head -10 "$WORK/errors.txt" | sed 's/^/    /'
    status=1
fi

[[ "$status" == 0 ]] && echo "OK" || echo "FAILED"
exit "$status"
