#!/usr/bin/env python3
"""Merge isolated CTest results with argument-driven LaunchServices tests."""

from __future__ import annotations

import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def read_suite(path: Path) -> ET.Element:
    root = ET.parse(path).getroot()
    if root.tag == "testsuite":
        return root
    if root.tag == "testsuites":
        suites = root.findall("testsuite")
        if len(suites) == 1:
            return suites[0]
    raise ValueError(f"expected one CTest testsuite in {path.name}")


def read_process_facts(path: Path) -> dict[str, str]:
    fields: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        if key in fields:
            raise ValueError(f"duplicate process fact {key} in {path.name}")
        fields[key] = value
    if fields.get("format") != "libfuturo-host-ctest-process-v1":
        raise ValueError(f"unexpected process facts format in {path.name}")
    required = {"ctest_pid", "exit_status", "signal", "timed_out", "elapsed_seconds"}
    if not required.issubset(fields):
        raise ValueError(f"incomplete process facts in {path.name}")
    return fields


def main(argv: list[str]) -> int:
    if len(argv) not in {8, 10} or (len(argv) == 10 and argv[8] != "--only"):
        print(
            "usage: merge-macos-host-ctest.py inventory isolated-junit "
            "launchservices-junit isolated-facts launchservices-facts "
            "output-junit output-process-facts [--only comma,separated,names]",
            file=sys.stderr,
        )
        return 2

    inventory_path, isolated_junit_path, launch_junit_path = map(Path, argv[1:4])
    isolated_facts_path, launch_facts_path, output_junit_path, output_facts_path = map(
        Path, argv[4:8]
    )
    try:
        inventory = json.loads(inventory_path.read_text(encoding="utf-8"))
        expected_names = [item["name"] for item in inventory["tests"]]
        if len(argv) == 10:
            requested_names = argv[9].split(",")
            if not requested_names or any(not name for name in requested_names):
                raise ValueError("--only requires a nonempty comma-separated test list")
            if len(set(requested_names)) != len(requested_names):
                raise ValueError("--only contains duplicate test names")
            missing_names = set(requested_names) - set(expected_names)
            if missing_names:
                raise ValueError(
                    "--only tests are absent from the CTest inventory: "
                    + ", ".join(sorted(missing_names))
                )
            requested_set = set(requested_names)
            expected_names = [name for name in expected_names if name in requested_set]
            if set(expected_names) != requested_set:
                raise ValueError("--only test set does not match the CTest inventory")
        suites = [read_suite(Path(path)) for path in (isolated_junit_path, launch_junit_path)]
        launchservices_names = {
            "native_window_smoke",
            "native_open_retry",
            "native_lifecycle",
            "native_screenshot",
            "native_core_wave_admission",
        }
        isolated_names = [name for name in expected_names if name not in launchservices_names]
        launch_names = [name for name in expected_names if name in launchservices_names]
        cases: dict[str, ET.Element] = {}
        grouped_names: list[list[str]] = []
        for suite in suites:
            group_names = []
            for case in suite.findall("testcase"):
                name = case.get("name")
                if not name or name in cases:
                    raise ValueError("missing or duplicate CTest case name")
                cases[name] = case
                group_names.append(name)
            grouped_names.append(group_names)
        if set(cases) != set(expected_names):
            raise ValueError("combined JUnit test set differs from the CTest inventory")
        if set(grouped_names[0]) != set(isolated_names) or set(grouped_names[1]) != set(launch_names):
            raise ValueError("CTest suites do not match the isolated/LaunchServices split")

        merged = ET.Element("testsuite")
        for key in ("name", "hostname", "timestamp"):
            value = suites[0].get(key)
            if value is not None:
                merged.set(key, value)
        for key in ("tests", "failures", "errors", "disabled", "skipped"):
            total = sum(int(suite.get(key, "0")) for suite in suites)
            merged.set(key, str(total))
        merged.set(
            "time",
            f"{sum(float(suite.get('time', '0')) for suite in suites):.6f}",
        )
        for name in expected_names:
            merged.append(cases[name])
        ET.indent(merged, space="\t")
        ET.ElementTree(merged).write(
            output_junit_path, encoding="utf-8", xml_declaration=True
        )

        facts_groups = (
            ("isolated", read_process_facts(isolated_facts_path)),
            ("launchservices", read_process_facts(launch_facts_path)),
        )
        with output_facts_path.open("w", encoding="utf-8", newline="\n") as output:
            output.write("format=libfuturo-host-ctest-process-v2\n")
            for prefix, fields in facts_groups:
                for source_key, target_key in (
                    ("ctest_pid", "ctest_pid"),
                    ("exit_status", "exit_status"),
                    ("signal", "signal"),
                    ("timed_out", "timed_out"),
                    ("elapsed_seconds", "elapsed_seconds"),
                ):
                    output.write(f"{prefix}_{target_key}={fields[source_key]}\n")
    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as error:
        print(f"macos host CTest merge: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
