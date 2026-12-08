#!/usr/bin/env python3
"""Exercise the test app's bounded replay-context reader without launching UI."""

from copy import deepcopy
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

sys.path.insert(0, str(Path(__file__).resolve().parent))
import replay_evidence  # noqa: E402

_OMIT = object()

def _write_context(path: Path, scenario: dict,
                   capture_directory: object = _OMIT) -> None:
    context = {
        "schema_version": 1,
        "scenario_sha256": replay_evidence.scenario_sha256(scenario),
        "run_id": "app:context-probe",
        "scenario": scenario,
    }
    if capture_directory is not _OMIT:
        context["capture_directory"] = capture_directory
    path.write_text(
        json.dumps(context, separators=(",", ":"), allow_nan=False),
        encoding="utf-8",
    )
    path.chmod(0o600)


def _probe(executable: str, path: Path, valid: bool) -> None:
    result = subprocess.run(
        [executable, "--test-validate-nes-replay-context", str(path)],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    expected_code = 0 if valid else 1
    expected_marker = (
        "nes_replay_context_probe: valid"
        if valid else "nes_replay_context_probe: refused"
    )
    output = result.stdout + result.stderr
    if result.returncode != expected_code or expected_marker not in output:
        raise AssertionError(
            f"replay context probe did not classify input: "
            f"expected={expected_marker} exit={result.returncode} output={output!r}"
        )


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: test_replay_app_context.py <test-app-executable>", file=sys.stderr)
        return 2
    executable = sys.argv[1]
    scenario = replay_evidence.default_definition()
    with TemporaryDirectory(prefix="libfuturo-replay-app-context-") as directory:
        root = Path(directory)
        path = root / "context.json"
        capture_directory = root / "capture"
        capture_directory.mkdir(mode=0o700)
        capture_directory.chmod(0o700)
        _write_context(path, deepcopy(scenario), str(capture_directory))
        _probe(executable, path, valid=True)

        malformed = []
        for label, value in (
            ("string", "0"),
            ("null", None),
            ("array", []),
            ("dictionary", {}),
            ("boolean", True),
            ("float", 0.0),
        ):
            invalid = deepcopy(scenario)
            invalid["steps"][0]["buttons"] = value
            malformed.append((label, invalid))

        invalid_version = deepcopy(scenario)
        invalid_version["schema_version"] = "1"
        malformed.append(("schema-version-string", invalid_version))

        invalid_pcm = deepcopy(scenario)
        invalid_pcm["steps"][0]["expected"]["pcm_produced"] = [798.0, 799]
        malformed.append(("pcm-count-float", invalid_pcm))

        for _, invalid in malformed:
            _write_context(path, invalid, str(capture_directory))
            _probe(executable, path, valid=False)

        unsafe_contexts = [
            ("missing", _OMIT),
            ("relative", "relative/capture"),
            ("null", None),
        ]
        capture_link = root / "capture-link"
        capture_link.symlink_to(capture_directory, target_is_directory=True)
        unsafe_contexts.append(("symlink", str(capture_link)))
        public_capture = root / "public-capture"
        public_capture.mkdir(mode=0o755)
        public_capture.chmod(0o755)
        unsafe_contexts.append(("world-readable", str(public_capture)))
        for _, value in unsafe_contexts:
            _write_context(path, deepcopy(scenario), value)
            _probe(executable, path, valid=False)

    print(
        "native_nes_replay_context: valid=private-capture malformed=8 "
        "types=string,null,array,dictionary,boolean,float unsafe-capture=5 "
        "refused=pass result=pass"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
