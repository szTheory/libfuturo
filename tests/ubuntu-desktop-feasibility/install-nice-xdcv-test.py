#!/usr/bin/env python3
"""Offline regression checks for the exact Amazon DCV Xdcv package guard."""

from __future__ import annotations

import io
import hashlib
import json
import os
import runpy
import signal
import sys
import tarfile
import tempfile
import time
import unittest
from pathlib import Path
from unittest.mock import patch


install = runpy.run_path(__file__.replace("install-nice-xdcv-test.py", "install-nice-xdcv.py"))
checker = runpy.run_path(str(Path(__file__).resolve().parents[2] / "scripts/check-ubuntu-desktop-feasibility.py"))


class XdcvPackageGuardTests(unittest.TestCase):
    def test_staged_install_reuses_verified_private_archive_for_both_apt_calls(self) -> None:
        server = "2026.0.25174-1"
        version = "2026.0.715-1"
        archive_bytes = b"synthetic vendor archive"
        deb_bytes = b"synthetic verified DEB"
        archive_digest = hashlib.sha256(archive_bytes).hexdigest()
        deb_digest = hashlib.sha256(deb_bytes).hexdigest()
        calls = []
        hook_checks = []
        read_text = Path.read_text

        def guest_read_text(path, *args, **kwargs):
            if path == Path("/etc/os-release"):
                return 'ID=ubuntu\nVERSION_ID="24.04"\n'
            return read_text(path, *args, **kwargs)

        def fetch(_url, path, *, max_bytes):
            path.write_bytes((archive_digest + "\n").encode() if path.suffix == ".sha256sum" else archive_bytes)

        def extract(_archive, deb):
            deb.write_bytes(deb_bytes)
            return deb.name, deb_digest

        def apt(argv, *, timeout):
            calls.append(argv)
            self.assertEqual(hook_checks, [True])
            self.assertIn("NEEDRESTART_SUSPEND=1", argv)
            self.assertIn("--no-download", argv)
            config = Path(next(arg.split("=", 1)[1] for arg in argv if arg.startswith("APT_CONFIG=")))
            self.assertIn('Dir::Etc::Parts "/dev/null";', config.read_text())
            self.assertNotIn("NoLocking", config.read_text())
            cache = Path(next(arg.split("=", 1)[1] for arg in argv if arg.startswith("Dir::Cache::archives=")))
            self.assertEqual(cache.parent, Path(argv[-1]).parent)
            self.assertEqual((cache / f"nice-xdcv_{version}_amd64.deb").read_bytes(), deb_bytes)
            if "--simulate" in argv:
                return install["AptResult"](0, b"Inst nice-xdcv\nConf nice-xdcv\n", b"")
            self.assertIn("--yes", argv)
            return install["AptResult"](100, b"", b"Could not get lock")

        snapshot = {"packages": [], "xorg": None, "divert_sha256": None, "services": {}}
        namespace = install["install_nice_xdcv"].__globals__
        with patch.object(Path, "read_text", guest_read_text), patch.dict(namespace, {
            "_text": lambda *args, **kwargs: "amd64",
            "_server_version": lambda: server,
            "_installed_state": lambda name: ("not_installed", ""),
            "_snapshot": lambda: snapshot,
            "_fetch": fetch,
            "_extract_package": extract,
            "_package_metadata": lambda deb, server: version,
            "_require_known_package_hooks": lambda: hook_checks.append(True),
            "_apt_completed": apt,
        }):
            result = install["install_nice_xdcv"](
                expected_package=(server, version, archive_digest, deb_digest), stage_archive=True,
            )
        self.assertEqual(result["blocker"], "apt_install_failed")
        self.assertEqual(result["apt_failure_class"], "lock_busy")
        self.assertEqual(len(calls), 2)
        self.assertFalse(Path(calls[0][-1]).parent.exists())

    def test_staged_install_refuses_unknown_host_hook(self) -> None:
        check_hooks = install["_require_known_package_hooks"]
        for key in ("Binary::apt-get::DPkg::Post-Invoke", "APT::Pre-Invoke", "APT::Post-Invoke"):
            with self.subTest(key=key), patch.dict(check_hooks.__globals__, {
                "_text": lambda *args, **kwargs: f'{key}:: "unexpected fixture command";',
            }):
                with self.assertRaises(install["InstallFailure"]) as failure:
                    check_hooks()
                self.assertEqual(failure.exception.blocker, "package_hooks_unverified")

    def test_only_exact_stock_packagekit_notification_is_recognized(self) -> None:
        stock = (
            "/usr/bin/test -e /usr/share/dbus-1/system-services/org.freedesktop.PackageKit.service && "
            "/usr/bin/test -S /var/run/dbus/system_bus_socket && /usr/bin/gdbus call --system "
            "--dest org.freedesktop.PackageKit --object-path /org/freedesktop/PackageKit --timeout 4 "
            "--method org.freedesktop.PackageKit.StateHasChanged cache-update > /dev/null; /bin/echo > /dev/null"
        )
        check = install["_unknown_apt_hook_families"]
        self.assertEqual(check(f'DPkg::Post-Invoke:: "{stock}";'), set())
        self.assertEqual(check(f'DPkg::Post-Invoke:: "{stock}; unexpected fixture";'), {"dbus_signal"})
        self.assertEqual(check(f'APT::Pre-Invoke:: "{stock}";'), {"dbus_signal"})

    def test_systemd_snapshot_accepts_gdm_alias_only_with_its_success_status(self) -> None:
        state = install["_systemd_service_state"]
        self.assertEqual(state(
            install["subprocess"].CompletedProcess([], 0, stdout=b"alias\n"),
            active=False,
        ), "alias")
        self.assertEqual(state(
            install["subprocess"].CompletedProcess([], 3, stdout=b"inactive\n"),
            active=True,
        ), "inactive")
        self.assertEqual(state(
            install["subprocess"].CompletedProcess([], 1, stdout=b"disabled\n"),
            active=False,
        ), "disabled")
        for result, active in (
            (install["subprocess"].CompletedProcess([], 3, stdout=b"alias\n"), False),
            (install["subprocess"].CompletedProcess([], 0, stdout=b"static\n"), False),
            (install["subprocess"].CompletedProcess([], 1, stdout=b"active\n"), True),
            (install["subprocess"].CompletedProcess([], 0, stdout="alias\n"), False),
        ):
            with self.subTest(result=result, active=active):
                self.assertEqual(state(result, active=active), "unknown")

    def test_server_version_selects_only_its_versioned_ubuntu_archive(self) -> None:
        release = install["release_from_server_version"]("2026.0.25174-1")
        self.assertEqual(release.stream, "2026.0")
        self.assertEqual(release.build, "25174")
        self.assertEqual(
            release.archive_url,
            "https://d1uj6qtbmh3dt5.cloudfront.net/2026.0/Servers/"
            "nice-dcv-2026.0-25174-ubuntu2404-x86_64.tgz",
        )
        for invalid in ("latest", "2026.0.25174-2", "2026.0.25174-1;id", "2026.0.25174"):
            with self.subTest(version=invalid), self.assertRaises(ValueError):
                install["release_from_server_version"](invalid)

    def test_generated_archive_scan_caps_members_expansion_and_extracts_second_pass(self) -> None:
        namespace = install["_inspect_archive_package"].__globals__
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            package_name = "nice-xdcv_2026.0.715-1_amd64.ubuntu2404.deb"
            archive = root / "release.tgz"
            package_bytes = b"validated package bytes"
            with tarfile.open(archive, "w:gz") as tar:
                package = tarfile.TarInfo("release/" + package_name)
                package.size = len(package_bytes)
                tar.addfile(package, io.BytesIO(package_bytes))
                other = tarfile.TarInfo("release/readme.txt")
                other.size = 4
                tar.addfile(other, io.BytesIO(b"read"))

            name, size = namespace["_inspect_archive_package"](archive)
            self.assertEqual((name, size), (package_name, len(package_bytes)))
            output = root / "nice-xdcv.deb"
            self.assertEqual(namespace["_extract_package"](
                archive, output, name, size,
            ), (name, __import__("hashlib").sha256(package_bytes).hexdigest()))
            self.assertEqual(output.read_bytes(), package_bytes)

            count_limit = namespace["MAX_ARCHIVE_MEMBER_COUNT"]
            namespace["MAX_ARCHIVE_MEMBER_COUNT"] = 1
            try:
                with self.assertRaises(install["InstallFailure"]):
                    namespace["_inspect_archive_package"](archive)
            finally:
                namespace["MAX_ARCHIVE_MEMBER_COUNT"] = count_limit

            expanded_limit = namespace["MAX_ARCHIVE_EXPANDED_BYTES"]
            namespace["MAX_ARCHIVE_EXPANDED_BYTES"] = 16_384
            oversized_archive = root / "expanded-overflow.tgz"
            with tarfile.open(oversized_archive, "w:gz") as tar:
                huge = tarfile.TarInfo("release/" + package_name)
                huge.size = 20_000
                tar.addfile(huge, io.BytesIO(b"x" * huge.size))
            try:
                with self.assertRaises(install["InstallFailure"]):
                    namespace["_inspect_archive_package"](oversized_archive)
            finally:
                namespace["MAX_ARCHIVE_EXPANDED_BYTES"] = expanded_limit

    def test_dpkg_deb_metadata_capture_is_bounded_timeout_safe_and_cleared(self) -> None:
        namespace = install["_package_metadata"].__globals__

        def make_tar(name: str, data: bytes, mode: int = 0o644) -> bytes:
            output = io.BytesIO()
            with tarfile.open(fileobj=output, mode="w:") as tar:
                member = tarfile.TarInfo(name)
                member.mode = mode
                member.size = len(data)
                tar.addfile(member, io.BytesIO(data))
            return output.getvalue()

        control = make_tar("control", b"Package: nice-xdcv\n")
        payload = make_tar("usr/bin/Xdcv", b"binary", mode=0o755)
        saved_text, saved_capture = namespace["_text"], namespace["_bounded_capture"]
        namespace["_text"] = lambda argv: {
            "Package": "nice-xdcv", "Version": "2026.0.715-1",
            "Architecture": "amd64",
        }[argv[-1]]
        try:
            captured = []
            def successful_capture(argv, *, timeout, max_output_bytes):
                value = control if "--ctrl-tarfile" in argv else payload
                result = install["AptResult"](0, value, b"")
                captured.append((argv, timeout, max_output_bytes, result))
                return result
            namespace["_bounded_capture"] = successful_capture
            self.assertEqual(namespace["_package_metadata"](Path("fixture.deb"),
                                                              "2026.0.25174-1"),
                             "2026.0.715-1")
            self.assertEqual([row[2] for row in captured], [
                install["MAX_CONTROL_TAR_BYTES"], install["MAX_DATA_TAR_BYTES"],
            ])
            self.assertTrue(all(row[3].stdout == b"" and row[3].stderr == b""
                                for row in captured))

            overflow_rows = iter((
                install["AptResult"](-9, b"", b"", output_too_large=True),
            ))
            namespace["_bounded_capture"] = lambda *_args, **_kwargs: next(overflow_rows)
            with self.assertRaises(install["InstallFailure"]) as control_error:
                namespace["_package_metadata"](Path("fixture.deb"), "2026.0.25174-1")
            self.assertEqual(control_error.exception.blocker, "xdcv_package_control_invalid")

            overflow_rows = iter((
                install["AptResult"](0, control, b""),
                install["AptResult"](-9, b"", b"", output_too_large=True),
            ))
            namespace["_bounded_capture"] = lambda *_args, **_kwargs: next(overflow_rows)
            with self.assertRaises(install["InstallFailure"]) as payload_error:
                namespace["_package_metadata"](Path("fixture.deb"), "2026.0.25174-1")
            self.assertEqual(payload_error.exception.blocker, "xdcv_package_payload_invalid")

            def timeout_capture(*_args, **_kwargs):
                raise install["InstallFailure"]("command_timeout")
            namespace["_bounded_capture"] = timeout_capture
            with self.assertRaises(install["InstallFailure"]) as timeout_error:
                namespace["_package_metadata"](Path("fixture.deb"), "2026.0.25174-1")
            self.assertEqual(timeout_error.exception.blocker, "command_timeout")
        finally:
            namespace["_text"] = saved_text
            namespace["_bounded_capture"] = saved_capture

    def test_dpkg_deb_field_output_and_timeout_use_real_bounded_text_path(self) -> None:
        namespace = install["_package_metadata"].__globals__
        old_timeout = namespace["TEXT_COMMAND_TIMEOUT_SECONDS"]
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            executable = root / "dpkg-deb"
            executable.write_text(
                f"#!{sys.executable}\nimport sys\nsys.stdout.write('x' * 300000)\n",
                encoding="utf-8",
            )
            executable.chmod(0o700)
            try:
                with patch.dict(install["os"].environ, {"PATH": str(root)}):
                    with self.assertRaises(install["InstallFailure"]) as overflow:
                        namespace["_package_metadata"](
                            Path("fixture.deb"), "2026.0.25174-1",
                        )
                    self.assertEqual(overflow.exception.blocker, "command_output_invalid")

                    executable.write_text(
                        f"#!{sys.executable}\nimport time\ntime.sleep(5)\n",
                        encoding="utf-8",
                    )
                    executable.chmod(0o700)
                    namespace["TEXT_COMMAND_TIMEOUT_SECONDS"] = 0.05
                    with self.assertRaises(install["InstallFailure"]) as timeout:
                        namespace["_package_metadata"](
                            Path("fixture.deb"), "2026.0.25174-1",
                        )
                    self.assertEqual(timeout.exception.blocker, "command_timeout")
            finally:
                namespace["TEXT_COMMAND_TIMEOUT_SECONDS"] = old_timeout

    def test_bounded_capture_kills_overflow_and_timeout_children(self) -> None:
        capture = install["_bounded_capture"]
        overflow = capture([
            sys.executable, "-c",
            "import sys; sys.stdout.buffer.write(b'o'*4096); sys.stderr.buffer.write(b'e'*4096)",
        ], timeout=5, max_output_bytes=1024)
        self.assertTrue(overflow.output_too_large)
        self.assertEqual((overflow.stdout, overflow.stderr), (b"", b""))
        with self.assertRaises(install["InstallFailure"]) as timed_out:
            capture([sys.executable, "-c", "import time; time.sleep(10)"],
                    timeout=0.05, max_output_bytes=1024)
        self.assertEqual(timed_out.exception.blocker, "command_timeout")

    def test_vendor_checksum_must_be_sha256_and_bind_archive_name(self) -> None:
        digest = "a" * 64
        self.assertEqual(install["parse_checksum"](digest, "dcv.tgz"), digest)
        self.assertEqual(
            install["parse_checksum"](digest + "  dcv.tgz\n", "dcv.tgz"), digest,
        )
        for value in ("b" * 64 + "  other.tgz", "a" * 63, "sha256: " + digest):
            with self.subTest(sidecar=value), self.assertRaises(ValueError):
                install["parse_checksum"](value, "dcv.tgz")

    def test_xdcv_version_must_match_server_release_stream(self) -> None:
        matches = install["package_release_matches"]
        self.assertTrue(matches("2026.0.25174-1", "2026.0.715-1"))
        self.assertFalse(matches("2026.0.25174-1", "2025.1.715-1"))
        self.assertFalse(matches("2026.0.25174-1", "2026.0.latest"))

    def test_apt_plan_adds_only_amd64_nice_xdcv(self) -> None:
        parse = install["parse_apt_plan"]
        self.assertEqual(
            parse("NOTE: This is only a simulation!\nInst nice-xdcv:amd64 (2026.0.715-1)\nConf nice-xdcv:amd64 (2026.0.715-1)\n"),
            ("nice-xdcv",),
        )
        for plan in (
            "Inst nice-xdcv (2026.0.715-1)\nInst libc6 (2.39)\n",
            "Inst nice-xdcv:i386 (2026.0.715-1)\n",
            "Inst nice-xdcv (2026.0.715-1)\nRemv gdm3 (1)\n",
            "Conf nice-xdcv (2026.0.715-1)\n",
        ):
            with self.subTest(plan=plan), self.assertRaises(ValueError):
                parse(plan)

    def test_package_control_and_payload_guards_reject_scripts_and_system_paths(self) -> None:
        control_ok = install["inspect_control_members"]
        self.assertTrue(control_ok(["./control", "./md5sums"]))
        self.assertFalse(control_ok(["./control", "./postinst"]))
        self.assertFalse(control_ok(["./control", "./triggers"]))

        inspect = install["inspect_data_members"]
        executable = tarfile.TarInfo("./usr/bin/Xdcv")
        executable.type = tarfile.REGTYPE
        executable.mode = 0o755
        self.assertTrue(inspect([executable]))
        console = tarfile.TarInfo("./usr/bin/Xdcv-console")
        console.type = tarfile.REGTYPE
        console.mode = 0o755
        self.assertTrue(inspect([console]))
        for path in (
            "./usr/bin/Xorg", "./usr/bin/other", "./etc/gdm3/custom.conf",
            "./etc/systemd/system/x.service", "../usr/bin/evil",
        ):
            member = tarfile.TarInfo(path)
            member.type = tarfile.REGTYPE
            with self.subTest(path=path):
                self.assertFalse(inspect([member]))
        symlink = tarfile.TarInfo("./usr/bin/Xdcv")
        symlink.type = tarfile.SYMTYPE
        self.assertFalse(inspect([symlink]))

    def test_public_package_evidence_validator_enforces_success_invariants(self) -> None:
        record = {
            "schema": "libfuturo.phase8.xdcv-package-install.v1",
            "observed_at": "2026-12-05T12:00:00Z",
            "status": "installed", "blocker": "none", "mutation": "completed",
            "server_version": "2026.0.25174-1", "package_version": "2026.0.715-1",
            "archive_sha256": "a" * 64, "deb_sha256": "b" * 64,
            "apt_plan": "only_nice_xdcv", "xdcv_executable": "present",
            "xorg_unchanged": "yes", "divert_unchanged": "yes",
            "services_unchanged": "yes", "package_delta": "only_nice_xdcv",
        }
        validate = checker["validate_private_xdcv_install_record"]
        self.assertEqual(validate(record), record)
        record["services_unchanged"] = "no"
        with self.assertRaises(checker["ValidationError"]):
            validate(record)

    def test_apt_failure_classifier_returns_only_fixed_classes(self) -> None:
        classify = install["classify_apt_failure"]
        cases = (
            (b"", b"E: Could not get lock /var/lib/dpkg/lock-frontend", "lock_busy"),
            (b"", b"Temporary failure resolving 'archive.ubuntu.com'", "network_unavailable"),
            (b"", b"Depends: missing-package but it is not installable", "dependency_unavailable"),
            (b"", b"dpkg: error processing archive /tmp/private.deb", "dpkg_failed"),
            (b"", b"cannot access archive /tmp/private.deb", "archive_error"),
            (b"", b"opaque private failure output", "unknown"),
        )
        for stdout, stderr, expected in cases:
            with self.subTest(expected=expected):
                self.assertEqual(classify(stdout, stderr), expected)
        self.assertEqual(
            classify(b"", b"opaque", output_too_large=True), "output_too_large",
        )
        self.assertEqual(classify("not bytes", b"error"), "unknown")

    def test_apt_runner_captures_stderr_with_a_strict_total_output_bound(self) -> None:
        run_apt = install["_apt_completed"]
        small = run_apt([
            sys.executable, "-c", "import sys; sys.stderr.write('apt failure')",
        ], timeout=5)
        self.assertEqual(small.returncode, 0)
        self.assertEqual(small.stderr, b"apt failure")
        self.assertEqual(install["classify_apt_failure"](small.stdout, small.stderr), "unknown")
        small.stdout = b""
        small.stderr = b""
        self.assertEqual((small.stdout, small.stderr), (b"", b""))

        large = run_apt([
            sys.executable, "-c",
            "import sys; sys.stdout.write('o' * 170000); sys.stderr.write('e' * 170000)",
        ], timeout=5)
        self.assertTrue(large.output_too_large)
        self.assertLessEqual(
            len(large.stdout) + len(large.stderr), install["MAX_APT_OUTPUT_BYTES"],
        )
        self.assertEqual(
            install["classify_apt_failure"](
                large.stdout, large.stderr, output_too_large=large.output_too_large,
            ),
            "output_too_large",
        )

    def test_apt_timeout_kills_its_descendant_process_group(self) -> None:
        run_apt = install["_apt_completed"]
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            group_path = root / "group"
            child_path = root / "child"
            marker_path = root / "child-finished"
            parent = (
                "import pathlib,subprocess,sys,time\n"
                "pathlib.Path(sys.argv[1]).write_text(str(__import__('os').getpid()))\n"
                "child = subprocess.Popen([sys.executable, '-c', "
                "\"import pathlib,signal,sys,time; "
                "signal.signal(signal.SIGTERM, signal.SIG_IGN); "
                "time.sleep(2.0); pathlib.Path(sys.argv[1]).write_text('alive')\", "
                "sys.argv[3]])\n"
                "pathlib.Path(sys.argv[2]).write_text(str(child.pid))\n"
                "time.sleep(10)\n"
            )
            with self.assertRaises(install["InstallFailure"]) as timed_out:
                run_apt([
                    sys.executable, "-c", parent,
                    str(group_path), str(child_path), str(marker_path),
                ], timeout=1.0)
            self.assertEqual(timed_out.exception.blocker, "command_timeout")
            self.assertTrue(group_path.exists())
            self.assertTrue(child_path.exists())
            time.sleep(1.2)
            self.assertFalse(marker_path.exists(), "apt timeout left a child process running")
            try:
                os.killpg(int(group_path.read_text(encoding="ascii")), 0)
            except ProcessLookupError:
                pass
            else:
                os.killpg(int(group_path.read_text(encoding="ascii")), signal.SIGKILL)

    def test_v2_apt_class_is_serialized_without_captured_output_and_validator_keeps_v1(self) -> None:
        validate = checker["validate_private_xdcv_install_record"]
        legacy = {
            "schema": "libfuturo.phase8.xdcv-package-install.v1",
            "observed_at": "2026-12-05T12:00:00Z",
            "status": "installed", "blocker": "none", "mutation": "completed",
            "server_version": "2026.0.25174-1", "package_version": "2026.0.715-1",
            "archive_sha256": "a" * 64, "deb_sha256": "b" * 64,
            "apt_plan": "only_nice_xdcv", "xdcv_executable": "present",
            "xorg_unchanged": "yes", "divert_unchanged": "yes",
            "services_unchanged": "yes", "package_delta": "only_nice_xdcv",
        }
        self.assertEqual(validate(legacy), legacy)

        current = dict(legacy)
        current.update({
            "schema": "libfuturo.phase8.xdcv-package-install.v2",
            "apt_failure_class": "none",
        })
        self.assertEqual(validate(current), current)

        failed = install["_blocked"](
            "apt_install_failed", "unknown", apt_failure_class="lock_busy",
        )
        serialized = json.dumps(failed, sort_keys=True)
        self.assertEqual(validate(failed), failed)
        self.assertIn('"apt_failure_class": "lock_busy"', serialized)
        self.assertNotIn("/var/lib/dpkg/lock-frontend", serialized)
        self.assertNotIn("private.deb", serialized)
        for mutation in ("none", "not_started", "started", "completed"):
            invalid_mutation = dict(failed)
            invalid_mutation["mutation"] = mutation
            with self.subTest(mutation=mutation), self.assertRaises(checker["ValidationError"]):
                validate(invalid_mutation)
        simulation_failed = install["_blocked"](
            "apt_simulation_failed", "not_started", apt_failure_class="dependency_unavailable",
        )
        self.assertEqual(validate(simulation_failed), simulation_failed)
        for mutation in ("none", "started", "completed", "unknown"):
            invalid_simulation = dict(simulation_failed)
            invalid_simulation["mutation"] = mutation
            with self.subTest(simulation_mutation=mutation), self.assertRaises(checker["ValidationError"]):
                validate(invalid_simulation)
        failed["apt_failure_class"] = "arbitrary raw apt text"
        with self.assertRaises(checker["ValidationError"]):
            validate(failed)

    def test_public_readiness_validator_accepts_fresh_create_virtual_branch(self) -> None:
        record = {
            "schema": "libfuturo.phase8.private-session-readiness.v1",
            "observed_at": "2026-12-05T12:00:00Z", "status": "ready", "blocker": "none",
            "dcv_inventory": "empty", "dcv_session_count": 0, "dcv_console_count": 0,
            "dcv_virtual_count": 0, "dcv_owner_state": "none", "connected_clients": "none",
            "active_graphical_sessions": 0, "x11_session": "absent",
            "desktop_lock_state": "unknown", "display_match": "not_applicable",
            "xdcv": "present", "candidate_branch": "create_virtual",
        }
        self.assertEqual(checker["validate_private_session_readiness_record"](record), record)


if __name__ == "__main__":
    unittest.main()
