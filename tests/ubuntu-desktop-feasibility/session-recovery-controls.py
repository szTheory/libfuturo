"""Offline fixtures for the session recovery CLI. Loaded by --self-test."""

def self_test() -> None:
    from tempfile import TemporaryDirectory

    unlock = _load_unlock_module()

    def invoke(world: FakeWorld, *, login_records: dict[str, dict[str, str]] | None = None,
               expect: str | None = None, cleanup_after: bool = True,
               clock: FakeClock | None = None,
               replace_idle_console: bool | None = None) -> tuple[dict[str, Any] | None, Path | None]:
        with TemporaryDirectory() as raw:
            directory = Path(raw)
            os.chmod(directory, 0o700)
            state_path = directory / "session.json"
            world.state_path = state_path
            fake_clock = clock or FakeClock()
            if replace_idle_console is None:
                replace_idle_console = bool(world.dcv and not world.login_records)
            try:
                result = prepare(
                    str(state_path), world, world.which, fake_clock.sleep, fake_clock.now,
                    replace_idle_console=replace_idle_console, test_owner_uid=os.getuid(),
                )
                if login_records is not None:
                    world.login_records = login_records
                if expect is not None:
                    raise AssertionError(f"expected {expect}, got prepared")
                state = _read_state(state_path, owner_uid=os.getuid())
                assert result["action"] in {"created", "reused"}
                if cleanup_after:
                    cleanup(str(state_path), world, test_owner_uid=os.getuid())
                    assert not state_path.exists()
                return result, None
            except RecoveryFailure as error:
                if expect is None:
                    raise
                assert error.blocker == expect, (error.blocker, expect)
                return None, state_path if state_path.exists() else None

    try:
        empty = FakeWorld()
        result, _ = invoke(empty)
        assert result == {"action": "created", "type": "virtual", "xdcv": "present"}
        assert empty.created == 1 and len(empty.closed) == 1
        assert empty.create_state_snapshot is not None
        assert empty.create_state_snapshot["phase"] == "create_dispatched"
        assert empty.create_state_mode == 0o600
        create_command = next(call for call in empty.calls if call[:2] == ["dcv", "create-session"])
        assert create_command[-1].startswith("lfp8-")
        assert "--max-concurrent-clients" in create_command and create_command[create_command.index("--max-concurrent-clients") + 1] == "1"
        assert empty.created == 1

        locked_created = FakeWorld(created_locked="yes")
        locked_result, _ = invoke(locked_created)
        assert locked_result is not None and locked_result["action"] == "created"
        assert any(call == ["loginctl", "lock-session", "11"] for call in locked_created.calls)
        assert locked_created.login_records == {} and len(locked_created.closed) == 1

        remote_no_virtual = FakeWorld(created_remote="no")
        result, _ = invoke(remote_no_virtual)
        assert result is not None and result["action"] == "created"
        assert remote_no_virtual.login_records == {}

        reuse = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(locked="yes")},
        )
        result, _ = invoke(reuse)
        assert result == {"action": "reused", "type": "console", "xdcv": "not_required"}
        assert reuse.created == 0 and reuse.login_records["1"]["LockedHint"] == "yes"

        reuse_unlocked = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(locked="no")},
        )
        result, _ = invoke(reuse_unlocked)
        assert result is not None and result["action"] == "reused"
        assert not any(call[:2] in (
            ["loginctl", "unlock-session"], ["loginctl", "lock-session"],
        ) for call in reuse_unlocked.calls)

        reuse_remote_no = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(remote="no")},
        )
        invoke(reuse_remote_no, expect="desktop_session_not_accepted")
        assert reuse_remote_no.created == 0 and reuse_remote_no.closed == []

        idle_console = FakeWorld(sessions=[_dcv_record()])
        result, _ = invoke(idle_console)
        assert (result is not None and idle_console.closed[0] == "console"
                and len(idle_console.closed) == 2 and idle_console.created == 1)

        readback_close = FakeWorld(sessions=[_dcv_record()], close_error=True)
        result, _ = invoke(readback_close)
        assert result is not None and readback_close.created == 1
        assert readback_close.closed[0] == "console"

        active_before_create = FakeWorld()
        active_before_create.activate_before_create = True
        invoke(active_before_create, expect="desktop_session_changed")
        assert active_before_create.created == 0 and active_before_create.closed == []

        active_after_close = FakeWorld(sessions=[_dcv_record()])
        active_after_close.activate_after_close = True
        invoke(active_after_close, expect="desktop_session_changed")
        assert active_after_close.created == 0 and active_after_close.closed == ["console"]

        no_xdcv = FakeWorld(sessions=[_dcv_record()], xdcv=False)
        invoke(no_xdcv, expect="virtual_session_support_unavailable")
        assert no_xdcv.closed == [] and no_xdcv.created == 0
        assert not any(call[:2] in (["dcv", "close-session"], ["dcv", "create-session"]) for call in no_xdcv.calls)

        xdcv_unknown = FakeWorld(sessions=[_dcv_record()], dpkg_state="error")
        invoke(xdcv_unknown, expect="virtual_session_support_unknown")
        assert xdcv_unknown.closed == [] and xdcv_unknown.created == 0

        connected = FakeWorld(sessions=[_dcv_record(connections=1)])
        invoke(connected, expect="dcv_client_connected")
        assert connected.closed == [] and connected.created == 0

        ambiguous = FakeWorld(sessions=[_dcv_record(), _dcv_record(session_id="other", display=":1")])
        invoke(ambiguous, expect="dcv_session_ambiguous")
        assert ambiguous.closed == [] and ambiguous.created == 0

        many_logind = FakeWorld(
            login_records={"1": _login_record(), "2": _login_record(display=":1")},
        )
        invoke(many_logind, expect="desktop_session_ambiguous")
        assert many_logind.created == 0 and many_logind.closed == []

        no_dcv_for_active = FakeWorld(login_records={"1": _login_record()})
        invoke(no_dcv_for_active, expect="dcv_session_ambiguous")
        assert no_dcv_for_active.created == 0 and no_dcv_for_active.closed == []

        collision = FakeWorld(sessions=[_dcv_record(session_id="lfp8-" + "0" * 32)])
        with unittest.mock.patch.object(secrets, "token_hex", return_value="0" * 32):
            invoke(collision, expect="dcv_session_not_accepted")
        assert collision.created == 0 and collision.closed == []

        wrong_owner = FakeWorld(sessions=[_dcv_record(owner="other")])
        invoke(wrong_owner, expect="dcv_session_not_accepted")
        assert wrong_owner.closed == [] and wrong_owner.created == 0

        mismatch = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(display=":1")},
        )
        invoke(mismatch, expect="dcv_session_not_accepted")

        malformed = FakeWorld(malformed_list=True)
        invoke(malformed, expect="dcv_inventory_invalid")
        assert malformed.created == 0 and malformed.closed == []

        duplicate = FakeWorld(sessions=[_dcv_record()], duplicate_list=True)
        invoke(duplicate, expect="dcv_inventory_invalid")
        assert duplicate.created == 0 and duplicate.closed == []

        malformed_describe = FakeWorld(sessions=[_dcv_record()], malformed_describe=True)
        invoke(malformed_describe, expect="dcv_inventory_invalid")
        assert malformed_describe.created == 0 and malformed_describe.closed == []

        wrong_type = FakeWorld(sessions=[_dcv_record(session_type="unexpected")])
        invoke(wrong_type, expect="dcv_inventory_invalid")
        assert wrong_type.created == 0 and wrong_type.closed == []

        create_error = FakeWorld(create_error=True)
        result, _ = invoke(create_error)
        assert result is not None and create_error.created == 1

        # A nonzero create response is usable only when exact readback finds
        # the one expected session; an absent session keeps the provenance.
        ambiguous_create = FakeWorld(create_error=True, create_visible=False)
        clock = FakeClock()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            ambiguous_create.state_path = state_path
            try:
                prepare(str(state_path), ambiguous_create, ambiguous_create.which,
                        clock.sleep, clock.now, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_create_failed"
            else:
                raise AssertionError("ambiguous create response was accepted without a session")
            assert ambiguous_create.created == 1
            try:
                cleanup(str(state_path), ambiguous_create, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_create_ambiguous"
            else:
                raise AssertionError("ambiguous create provenance was discarded")
            assert state_path.exists() and ambiguous_create.closed == []

        timed_out_create = FakeWorld(create_visible=False)
        clock = FakeClock()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            timed_out_create.state_path = state_path
            try:
                prepare(str(state_path), timed_out_create, timed_out_create.which,
                        clock.sleep, clock.now, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_start_timeout"
            else:
                raise AssertionError("missing session did not time out")
            assert timed_out_create.created == 1
            try:
                cleanup(str(state_path), timed_out_create, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_create_ambiguous"
            else:
                raise AssertionError("timed-out create was not retained as ambiguous")
            assert state_path.exists() and timed_out_create.closed == []

        extra_created = FakeWorld(extra_on_create=True)
        invoke(extra_created, expect="dcv_virtual_create_ambiguous")
        assert extra_created.created == 1 and extra_created.closed == []

        unexpected_owner = FakeWorld(created_owner="other")
        invoke(unexpected_owner, expect="dcv_virtual_session_not_accepted")
        assert unexpected_owner.created == 1 and unexpected_owner.closed == []

        unexpected_type = FakeWorld(created_type="console")
        invoke(unexpected_type, expect="dcv_virtual_session_not_accepted")
        assert unexpected_type.created == 1 and unexpected_type.closed == []

        close_noop = FakeWorld(sessions=[_dcv_record()], close_noop=True)
        invoke(close_noop, expect="dcv_console_close_failed")
        assert close_noop.created == 0 and close_noop.closed == []

        cleanup_connected = FakeWorld(connect_before_cleanup=False)
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            result = prepare(
                str(state_path), cleanup_connected, cleanup_connected.which,
                lambda _seconds: None, test_owner_uid=os.getuid(),
            )
            own = cleanup_connected.dcv[0]
            own["connections"] = 1
            try:
                cleanup(str(state_path), cleanup_connected, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_client_connected"
                assert state_path.exists() and cleanup_connected.closed == []
            else:
                raise AssertionError("connected created session was closed")
            assert result["action"] == "created"

        connect_after_restore = FakeWorld(
            created_locked="yes", connect_after_lock_restore=True,
        )
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), connect_after_restore, connect_after_restore.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            assert connect_after_restore.login_records["11"]["LockedHint"] == "no"
            try:
                cleanup(str(state_path), connect_after_restore, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_client_connected"
                assert state_path.exists() and connect_after_restore.closed == []
                assert connect_after_restore.client_injected_after_lock_restore
                assert connect_after_restore.login_records["11"]["LockedHint"] == "yes"
            else:
                raise AssertionError("client arriving after lock restoration was closed")

        disappeared = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), disappeared, disappeared.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            disappeared.dcv.clear()
            try:
                cleanup(str(state_path), disappeared, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_session_missing"
            else:
                raise AssertionError("disappearing session was treated as a clean close")
            assert state_path.exists() and disappeared.closed == []

        extra_before_cleanup = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), extra_before_cleanup, extra_before_cleanup.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            extra_before_cleanup.dcv.append(_dcv_record(session_id="unexpected", display=":7"))
            try:
                cleanup(str(state_path), extra_before_cleanup, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_cleanup_identity_changed"
            else:
                raise AssertionError("unexpected session appeared before cleanup")
            assert state_path.exists() and extra_before_cleanup.closed == []

        extra_login_before_cleanup = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), extra_login_before_cleanup, extra_login_before_cleanup.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            extra_login_before_cleanup.login_records["12"] = _login_record(display=":8")
            try:
                cleanup(str(state_path), extra_login_before_cleanup, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "desktop_session_cleanup_unverified"
            else:
                raise AssertionError("unexpected active session appeared before cleanup")
            assert state_path.exists() and extra_login_before_cleanup.closed == []

        cleanup_close_failure = FakeWorld(close_noop=True)
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), cleanup_close_failure, cleanup_close_failure.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            try:
                cleanup(str(state_path), cleanup_close_failure, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_close_failed"
            else:
                raise AssertionError("failed close reported clean cleanup")
            assert state_path.exists() and cleanup_close_failure.closed == []

        interrupted_before_logind_record = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), interrupted_before_logind_record,
                    interrupted_before_logind_record.which, lambda _seconds: None,
                    test_owner_uid=os.getuid())
            state = _read_state(state_path, owner_uid=os.getuid())
            state.update({"logind_session_id": "", "uid": "", "remote": ""})
            _write_state(state_path, state, owner_uid=os.getuid())
            cleanup(str(state_path), interrupted_before_logind_record,
                    test_owner_uid=os.getuid())
            assert not state_path.exists() and interrupted_before_logind_record.closed == [state["session_id"]]

        replaced_login = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), replaced_login, replaced_login.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            replaced_login.login_records["11"]["Display"] = ":9"
            try:
                cleanup(str(state_path), replaced_login, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "desktop_session_cleanup_unverified"
            else:
                raise AssertionError("replaced logind session was accepted")
            assert state_path.exists() and replaced_login.closed == []

        expired_calls: list[list[str]] = []
        try:
            _dcv_list(lambda argv, _timeout: (expired_calls.append(argv) or (0, "")),
                      time.monotonic() - 1)
        except RecoveryFailure as error:
            assert error.blocker == "dcv_inventory_timeout"
        else:
            raise AssertionError("expired inventory deadline was accepted")
        assert expired_calls == []

        class SignalExit(Exception):
            pass

        try:
            with unittest.mock.patch.object(os, "write", lambda *_args: 1), \
                    unittest.mock.patch.object(os, "_exit", lambda status: (_ for _ in ()).throw(SignalExit(status))):
                handle_signal(signal.SIGTERM, None)
        except SignalExit as error:
            assert error.args == (22,)
        else:
            raise AssertionError("signal handler did not exit with the bounded failure code")
    finally:
        pass
    print("session recovery controls: pass (all DCV/logind operations injected)")


