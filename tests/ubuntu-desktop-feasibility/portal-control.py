#!/usr/bin/env python3
"""Control only the three marker-owned XDG portal dialogs in the Phase 8 probe."""

from __future__ import annotations

import os
from pathlib import Path
import re
import sys
import time


MAX_NODES = 2048
MAX_DEPTH = 24
MAX_TOP_LEVEL = 128
DIALOG_TIMEOUT = 10.0
COMMANDS = {"picker-cancel", "picker-accept", "picker-quit", "picker-teardown-cancel", "picker-teardown-accept", "picker-teardown-quit"}
SCENARIOS = {
    "picker-cancel": "cancel",
    "picker-accept": "accept",
    "picker-quit": "quit",
    "picker-teardown-cancel": "cancel",
    "picker-teardown-accept": "accept",
    "picker-teardown-quit": "quit",
}


class ControlBlocked(RuntimeError):
    pass


def _safe_attr(obj, attr, default=None):
    try:
        return getattr(obj, attr)
    except Exception:
        return default


def _children(node):
    try:
        count = int(node.childCount)
    except Exception:
        return ()
    for index in range(min(count, MAX_NODES)):
        try:
            yield node.getChildAtIndex(index), index
        except Exception:
            continue


def _role(node):
    try:
        return str(node.getRoleName()).casefold()
    except Exception:
        return ""


def _name(node):
    value = _safe_attr(node, "name", "")
    return value if isinstance(value, str) else ""


def _walk(root):
    stack = [(root, 0, None, None)]
    visited = 0
    while stack:
        node, depth, parent, index = stack.pop()
        visited += 1
        if visited > MAX_NODES:
            raise ControlBlocked("tree_limit")
        yield node, parent, index
        if depth >= MAX_DEPTH:
            continue
        for child, child_index in _children(node):
            stack.append((child, depth + 1, node, child_index))


def _matching_dialogs(desktop, marker):
    matches = []
    visited = 0
    # AT-SPI exposes applications directly under the desktop, then their windows.
    # Scan those levels only. Walk widgets after identifying the run-owned window.
    for app, _ in _children(desktop):
        visited += 1
        if visited > MAX_TOP_LEVEL:
            raise ControlBlocked("tree_limit")
        for node, index in _children(app):
            visited += 1
            if visited > MAX_TOP_LEVEL:
                raise ControlBlocked("tree_limit")
            if _name(node) == marker and _role(node) in {"dialog", "file chooser", "file chooser dialog", "frame", "window"}:
                matches.append((node, app, index))
    return matches


def _wait_for_dialog(desktop, marker, *, present, deadline):
    while time.monotonic() < deadline:
        matches = _matching_dialogs(desktop, marker)
        if len(matches) > 1:
            raise ControlBlocked("ambiguous_dialog")
        if present and len(matches) == 1:
            return matches[0][0]
        if not present and len(matches) == 0:
            return None
        time.sleep(0.05)
    raise ControlBlocked("dialog_timeout")


def _actions(node):
    try:
        interface = node.queryAction()
        return interface, [str(interface.getName(index)).strip().casefold() for index in range(interface.nActions)]
    except Exception:
        return None, []


def _perform(node, aliases):
    interface, names = _actions(node)
    if interface is None:
        return False
    for index, name in enumerate(names):
        if name in aliases:
            try:
                return bool(interface.doAction(index))
            except Exception:
                return False
    return False


def _descendants(dialog):
    return [(node, parent, index) for node, parent, index in _walk(dialog)]


def _button(dialog, accepted):
    normalized = {item.casefold() for item in accepted}
    for node, _, _ in _descendants(dialog):
        if _role(node) in {"push button", "toggle button", "button"} and _name(node).strip().casefold() in normalized:
            return node
    return None


def _fixture_row(dialog, deadline):
    # GTK populates the directory asynchronously and exposes the filename as
    # a label inside the selectable file row. Several labels may name one row.
    row_roles = {"table row", "list item", "tree item"}
    while time.monotonic() < deadline:
        nodes = _descendants(dialog)
        positions = {id(node): (parent, index) for node, parent, index in nodes}
        rows = {}
        for node, _, _ in nodes:
            if _name(node) != "fixture.bin":
                continue
            candidate = node
            parent, index = positions[id(node)]
            while parent is not None and parent is not dialog:
                if _role(candidate) in row_roles:
                    break
                if _role(parent) in {"table", "tree table", "list", "list box"}:
                    break
                candidate = parent
                parent, index = positions[id(parent)]
            if parent is not None and parent is not dialog:
                rows[id(candidate)] = (candidate, parent, index)
        if len(rows) > 1:
            raise ControlBlocked("fixture_not_unique")
        if rows:
            return next(iter(rows.values()))
        time.sleep(0.1)
    raise ControlBlocked("fixture_missing")


def _activate_fixture(dialog, deadline):
    row, parent, index = _fixture_row(dialog, deadline)
    try:
        selection = parent.querySelection()
        if not selection.isChildSelected(index):
            selection.selectChild(index)
        selected = selection.isChildSelected(index)
    except Exception:
        selected = False
    if not selected:
        selected = _perform(row, {"select"})
    if not selected:
        raise ControlBlocked("fixture_not_selectable")

    open_button = _button(dialog, {"open", "select", "choose"})
    if open_button is None or not _perform(open_button, {"click", "press", "activate"}):
        raise ControlBlocked("accept_action_unavailable")


def _process(command: str, desktop, marker: str):
    deadline = time.monotonic() + DIALOG_TIMEOUT
    scenario = SCENARIOS[command]
    title = f"LF-PHASE8-{marker}-{scenario}"
    dialog = _wait_for_dialog(desktop, title, present=True, deadline=deadline)
    if command == "picker-quit":
        # The probe sends SDL_EVENT_QUIT only after this acknowledgement. Leave
        # its specifically titled portal open for the bounded drain test.
        return "picker-quit:pass", False
    if command == "picker-accept":
        _activate_fixture(dialog, deadline)
    else:
        cancel = _button(dialog, {"cancel"})
        if cancel is None or not _perform(cancel, {"click", "press", "activate"}):
            raise ControlBlocked("cancel_action_unavailable")
    _wait_for_dialog(desktop, title, present=False, deadline=deadline)
    return f"{command}:pass", command.startswith("picker-teardown-")


def _write_result(path: Path, result: str):
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(result + "\n", encoding="ascii")
    os.chmod(temporary, 0o600)
    os.replace(temporary, path)


def main() -> int:
    if len(sys.argv) != 1:
        return 2
    root_text = os.environ.get("LF_PHASE8_TMP", "")
    marker = os.environ.get("LF_PHASE8_RUN_MARKER", "")
    if not root_text or not re.fullmatch(r"[a-f0-9]{16,32}", marker):
        return 2
    root = Path(root_text)
    if not root.is_absolute() or root.is_symlink() or not root.is_dir():
        return 2
    command_path = root / "controller-command"
    result_path = root / "controller-result"
    first_error_path = root / "controller-first-error"
    if command_path.is_symlink() or result_path.is_symlink():
        return 2
    try:
        import pyatspi  # type: ignore[import-not-found]
    except Exception:
        _write_result(result_path, "blocker:atspi_unavailable")
        return 20
    try:
        desktop = pyatspi.Registry.getDesktop(0)
    except Exception:
        _write_result(result_path, "blocker:atspi_bus_unavailable")
        return 20

    previous = ""
    overall_deadline = time.monotonic() + 95.0
    while time.monotonic() < overall_deadline:
        try:
            command = command_path.read_text(encoding="ascii").strip() if command_path.exists() else ""
        except (OSError, UnicodeError):
            _write_result(result_path, "blocker:command_read_failed")
            return 21
        if command and command != previous:
            previous = command
            if command not in COMMANDS:
                _write_result(result_path, "blocker:unknown_command")
                return 21
            try:
                result, stop = _process(command, desktop, marker)
            except ControlBlocked as error:
                safe = str(error)
                allowed = {"tree_limit", "ambiguous_dialog", "dialog_timeout", "fixture_missing",
                           "fixture_not_unique", "fixture_not_selectable", "accept_action_unavailable",
                           "cancel_action_unavailable"}
                reason = safe if safe in allowed else "control_failed"
                result, stop = f"{command}:blocker:{reason}", False
            except Exception:
                reason = "accessibility_error"
                result, stop = f"{command}:blocker:{reason}", False
            if ":blocker:" in result and not first_error_path.exists():
                _write_result(first_error_path, reason)
            _write_result(result_path, result)
            if stop:
                return 0
        time.sleep(0.05)
    _write_result(result_path, "blocker:controller_timeout")
    return 22


if __name__ == "__main__":
    raise SystemExit(main())
