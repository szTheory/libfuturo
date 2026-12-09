"""Check native result encoding without a display or remote VM."""

import json
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import time


def check_picker_scope():
    controller = runpy.run_path(str(Path(__file__).with_name("portal-control.py")))
    find = controller["_matching_dialogs"]
    title = "LF-PHASE8-aaaaaaaaaaaaaaaa-cancel"

    class Accessible:
        def __init__(self, name, role, children=()):
            self.name = name
            self.role = role
            self.children = children
            self.childCount = len(children)

        def getChildAtIndex(self, index):
            return self.children[index]

        def getRoleName(self):
            return self.role

    unrelated = Accessible(title + "-unrelated", "frame", [
        Accessible(title, "dialog") for _ in range(2100)
    ])
    chooser = Accessible(title, "frame")
    application = Accessible("portal", "application", [unrelated, chooser])
    desktop = Accessible("desktop", "desktop", [application])
    assert find(desktop, title) == [(chooser, application, 1)]
    row = Accessible("", "table row", [Accessible("fixture.bin", "label"),
                                       Accessible("fixture.bin", "label")])
    file_list = Accessible("", "list", [row])
    chooser = Accessible(title, "dialog", [file_list])
    fixture_row = controller["_fixture_row"]
    assert fixture_row(chooser, time.monotonic() + 1) == (row, file_list, 0)
    other_row = Accessible("fixture.bin", "table row")
    ambiguous = Accessible(title, "dialog", [Accessible("", "list", [row, other_row])])
    try:
        fixture_row(ambiguous, time.monotonic() + 1)
    except controller["ControlBlocked"] as error:
        assert str(error) == "fixture_not_unique"
    else:
        raise AssertionError("Ambiguous fixture rows must be rejected")


def check_audio_fixture_scope(source, directory):
    restore = source.split("audio_default_restored() {", 1)[1].split("\ncleanup() {", 1)[0]
    fixture = source.split("audio_fixture_prepare() {", 1)[1].split("\npython3 ./portal-control.py", 1)[0]
    stub = r'''
timeout() {
  while [[ "$1" != pactl ]]; do shift; done
  "$@"
}
pactl() {
  case "$*" in
    get-default-sink)
      if [[ -f "$MOCK_MODULE" ]]; then printf '%s\n' "$audio_sink_name"
      else printf '%s\n' "$default_sink_before"; fi ;;
    'list short sinks')
      if [[ -f "$MOCK_MODULE" ]]; then printf '1 %s\n' "$audio_sink_name"
      else printf '0 %s\n' "$default_sink_before"; fi ;;
    'list short sink-inputs')
      if [[ "$MOCK_ACTIVE_STREAM" == yes ]]; then printf '1 stream\n'; fi ;;
    load-module\ *) : > "$MOCK_MODULE"; printf '44\n' ;;
    'unload-module 44') rm -- "$MOCK_MODULE" ;;
    *) return 1 ;;
  esac
}
audio_sink_name=lfp8_test
audio_sink_description=LFPhase8-test
'''
    checks = r'''
default_sink_before=auto_null
MOCK_ACTIVE_STREAM=yes
if audio_fixture_prepare; then exit 1; fi
[[ ! -e "$MOCK_MODULE" ]]
MOCK_ACTIVE_STREAM=no
audio_fixture_prepare
[[ -f "$MOCK_MODULE" ]]
audio_fixture_remove
[[ ! -e "$MOCK_MODULE" ]]
default_sink_before=external_output
if audio_fixture_prepare; then exit 1; fi
# A forbidden default switch is never accepted, and the owned module remains
# identified for cleanup.
[[ "$audio_module_id" == 44 ]]
audio_fixture_remove
[[ ! -e "$MOCK_MODULE" ]]
'''
    shell = stub + "\naudio_default_restored() {" + restore
    shell += "\naudio_fixture_prepare() {" + fixture + checks
    subprocess.run(["bash", "-euo", "pipefail", "-c", shell], check=True, timeout=5,
                   env={**os.environ, "MOCK_MODULE": str(directory / "owned-module")})


def main():
    check_picker_scope()
    source = Path(__file__).with_name("run-guest.sh").read_text()
    assert 'readonly RESULT_DIR="$LF_PHASE8_TMP"' in source
    assert 'cp -- "$probe_output" "$RESULT_DIR/final-probe.json"' in source
    assert '90 "$binary" --native >"$probe_output"' in source
    parser = source.rsplit("<<'PY'\n", 1)[1].split("\nPY\n", 1)[0]
    with tempfile.TemporaryDirectory() as raw:
        check_audio_fixture_scope(source, Path(raw))
        destination = Path(raw) / "final-probe.json"

        def encode(probe_exit):
            return subprocess.run(
                [sys.executable, "-B", "-c", parser, str(destination), str(probe_exit),
                 "archive", "binary", "Ubuntu 24.04", "x11", "pass", "not_run", "0",
                 "not_observed", "[]"],
                capture_output=True, text=True, timeout=5,
                env={**os.environ, "LF_PHASE8_SESSION_ACTION": "reused",
                     "LF_PHASE8_DCV_TYPE": "console", "LF_PHASE8_XDCV": "not_required"},
            )

        for probe_exit, blocker in ((124, "native_probe_timed_out"), (139, "native_probe_terminated")):
            completed = encode(probe_exit)
            record = json.loads(completed.stdout)
            assert completed.returncode == record["process_exit"] == 22
            assert record["blocker"] == blocker

        profiles = {
            profile: {
                "requested_format": "s16", "requested_rate_hz": 48000, "requested_channels": channels,
                "requested_interleaved": True, "queried_format": "s16", "queried_rate_hz": 48000,
                "queried_channels": channels, "queried_interleaved": True, "query_succeeded": True,
                "initially_paused": True, "progress_drained": True,
            }
            for profile, channels in (("a78", 1), ("dmg", 2))
        }
        scenarios = (
            "window_shown", "window_resize", "fullscreen_enter", "fullscreen_exit", "portal_cancel",
            "portal_accept", "portal_quit", "callback_copy", "event_loop_progress", "a78_audio",
            "dmg_audio", "device_loss", "device_unavailable",
        )
        destination.write_text(json.dumps({
            "schema": 1, "stage": "native", "process_exit": 0, "failure_stage": "none",
            "frames": 10, "sdl_version": "3.4.20", "video_driver": "x11", "audio_driver": "pulseaudio",
            "audio_profiles": profiles, "scenarios": dict.fromkeys(scenarios, "pass"), "cleanup": "pass",
        }))
        completed = encode(0)
        record = json.loads(completed.stdout)
        assert completed.returncode == record["process_exit"] == 0
        assert record["stage"] == "native" and record["probe"]["scenarios"]["portal_accept"] == "pass"
        assert record["session_recovery"]["action"] == "reused"
        mismatched = json.loads(destination.read_text())
        mismatched["process_exit"] = 21
        mismatched["failure_stage"] = "audio_a78"
        mismatched["audio_profiles"]["a78"]["queried_format"] = "other"
        mismatched["scenarios"]["a78_audio"] = "fail"
        destination.write_text(json.dumps(mismatched))
        failed = encode(21)
        assert failed.returncode == 21 and json.loads(failed.stdout)["probe"]["failure_stage"] == "audio_a78"
        mismatched["failure_stage"] = "portal_cancel"
        mismatched["scenarios"]["portal_cancel"] = "fail"
        destination.write_text(json.dumps(mismatched))
        controller_reason = destination.with_name("controller-first-error")
        controller_reason.write_text("cancel_action_unavailable\n")
        failed = encode(21)
        assert failed.returncode == 21
        assert json.loads(failed.stdout)["blocker"] == "portal_controller_cancel_action_unavailable"
        controller_reason.write_text("/unrecognized/private/title\n")
        failed = encode(21)
        assert failed.returncode == 21 and json.loads(failed.stdout)["blocker"] is None
        destination.write_text("invalid payload")
        rejected = encode(0)
        assert rejected.returncode == 22 and json.loads(rejected.stdout)["blocker"] == "native_probe_json_invalid"
    print("Native result encoding preserves success and canonical failures.")


if __name__ == "__main__":
    main()
