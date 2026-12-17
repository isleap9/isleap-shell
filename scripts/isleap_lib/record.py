"""Screen recording with gpu-screen-recorder, following Caelestia's flow."""

from __future__ import annotations

import re
import shutil
import subprocess
import time
from datetime import datetime
from pathlib import Path

from . import core

RECORDER = "gpu-screen-recorder"
RECORDING_PATH = core.STATE_DIR / "recordings" / "recording.mp4"
RECORDING_NOTIF_PATH = core.STATE_DIR / "recordings" / "notification.id"
RECORDINGS_DIR = core.HOME / "Videos/Recordings"

_STOPPED_NOTIF_HANDLER = r"""
path=$1
uri=$2
directory=$3
action=$(notify-send -a isleap \
    --action=watch=Watch \
    --action=open=Open \
    --action=delete=Delete \
    "Recording stopped" \
    "Recording saved in $path") || exit 0
case "$action" in
    watch) exec xdg-open "$path" ;;
    open)
        if ! dbus-send --session --dest=org.freedesktop.FileManager1 \
            --type=method_call /org/freedesktop/FileManager1 \
            org.freedesktop.FileManager1.ShowItems "array:string:$uri" "string:"; then
            exec xdg-open "$directory"
        fi
        ;;
    delete) rm -f -- "$path" ;;
esac
"""


def proc_running() -> bool:
    proc = subprocess.run(["pidof", RECORDER], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return proc.returncode == 0


def _notify_id(title: str, body: str) -> str:
    if not core.have("notify-send"):
        core.notify(title, body)
        return ""
    proc = core.run_quiet(["notify-send", "-p", "-a", "isleap", title, body])
    return (proc.stdout or "").strip()


def _close_notification() -> None:
    try:
        notif_id = RECORDING_NOTIF_PATH.read_text().strip()
    except OSError:
        return
    if notif_id and core.have("gdbus"):
        subprocess.run(
            [
                "gdbus",
                "call",
                "--session",
                "--dest=org.freedesktop.Notifications",
                "--object-path=/org/freedesktop/Notifications",
                "--method=org.freedesktop.Notifications.CloseNotification",
                notif_id,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def _monitors() -> list:
    data = core.hypr_json("monitors")
    return data if isinstance(data, list) else []


def _intersects(a, b) -> bool:
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1]


def start(args) -> None:
    core.require_command(RECORDER, "gpu-screen-recorder")
    recorder_args = ["-w"]
    monitors = _monitors()
    if args.region is not None:
        if args.region == "slurp":
            core.require_command("slurp", "slurp")
            proc = core.run_quiet(["slurp", "-f", "%wx%h+%x+%y"])
            region = (proc.stdout or "").strip()
            if proc.returncode != 0 or not region:
                return
        else:
            region = args.region.strip()
        recorder_args += ["region", "-region", region]
        match = re.match(r"(\d+)x(\d+)\+(-?\d+)\+(-?\d+)", region)
        if not match:
            core.die(f"Invalid region: {region}")
        w, h, x, y = map(int, match.groups())
        rect = (x, y, w, h)
        max_rr = 0
        for monitor in monitors:
            try:
                mon_rect = (monitor["x"], monitor["y"], monitor["width"], monitor["height"])
                if _intersects(mon_rect, rect):
                    max_rr = max(max_rr, round(monitor.get("refreshRate", 60)))
            except (KeyError, TypeError):
                continue
        recorder_args += ["-f", str(max_rr or 60)]
    else:
        focused = next((m for m in monitors if m.get("focused")), None)
        if focused:
            recorder_args += [focused.get("name", "screen"), "-f", str(round(focused.get("refreshRate", 60)))]
    if args.sound:
        recorder_args += ["-a", "default_output"]
    extra = core.read_cli_config().get("record", {}).get("extraArgs", [])
    if extra:
        if not isinstance(extra, list):
            core.die("Config option 'record.extraArgs' should be an array")
        recorder_args += [str(item) for item in extra]
    RECORDING_PATH.parent.mkdir(parents=True, exist_ok=True)
    proc = subprocess.Popen(
        [RECORDER, *recorder_args, "-o", str(RECORDING_PATH)],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    notif = _notify_id("Recording started", "Recording...")
    RECORDING_NOTIF_PATH.write_text(notif)
    try:
        code = proc.wait(timeout=1)
        if code != 0:
            core.notify(
                "Recording failed",
                f"An error occurred attempting to start recorder. Command `{' '.join(proc.args)}` failed with exit code {code}",
            )
            raise SystemExit(1)
    except subprocess.TimeoutExpired:
        pass


def stop(args) -> None:
    subprocess.run(["pkill", "-f", RECORDER], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    deadline = time.monotonic() + 15
    while proc_running() and time.monotonic() < deadline:
        time.sleep(0.1)
    if not RECORDING_PATH.exists():
        core.die("no recording file found")
    RECORDINGS_DIR.mkdir(parents=True, exist_ok=True)
    new_path = RECORDINGS_DIR / f"recording_{datetime.now().strftime('%Y%m%d_%H-%M-%S')}.mp4"
    shutil.move(str(RECORDING_PATH), str(new_path))
    if args.clipboard:
        core.require_command("wl-copy", "wl-clipboard")
        file_uri = new_path.resolve().as_uri() + "\n"
        subprocess.run(["wl-copy", "--type", "text/uri-list"], input=file_uri.encode())
    _close_notification()
    recording = new_path.resolve()
    subprocess.Popen(
        [
            "sh",
            "-c",
            _STOPPED_NOTIF_HANDLER,
            "sh",
            str(recording),
            recording.as_uri(),
            str(recording.parent),
        ],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
        cwd="/",
    )


def cmd_record(args) -> None:
    if args.pause:
        subprocess.run(["pkill", "-USR2", "-f", RECORDER], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return
    if proc_running():
        stop(args)
    else:
        start(args)
