# SPDX-License-Identifier: Apache-2.0
"""Local Switch2Bridge reader. Only gamepad samples go to the parent process."""
import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(sys.executable).parent.parent.parent))
import Switch2Bridge as bridge

BUTTONS = ("B", "A", "Y", "X", "L", "R", "ZL", "ZR", "-", "+", "LS", "RS",
           "DUP", "DDOWN", "DLEFT", "DRIGHT", "HOME", "CAPT", "GL", "GR", "C")


class Gamepad:
    running = True

    def __init__(self):
        self.last = None

    def set_connected(self, connected):
        if not connected:
            self.last = None
            print("-1", flush=True)

    def push(self, buttons, lx, ly, rx, ry):
        buttons.update(GL=self.extras & 8, GR=self.extras & 4, C=self.extras & 16)
        mask = sum(1 << i for i, key in enumerate(BUTTONS) if buttons.get(key))
        axes = [round(value * 100) if abs(value) >= .12 else 0 for value in (lx, -ly, rx, -ry)]
        sample = ("switch2", mask, 0, self.battery, *axes)
        if sample != self.last:
            print(*sample, flush=True)
            self.last = sample


class Reader(bridge.ControllerBridge):
    async def vibrate(self):
        client = self._client
        if not client or not client.is_connected:
            return
        # Switch 2 vibration preset 1, a single short pulse. The preset
        # completes on the controller and needs no timed stop packet.
        command = bytes.fromhex("0a 91 01 02 00 04 00 00 01 00 00 00")
        try:
            await client.write_gatt_char(bridge.COMMAND_CHAR_UUID, command, response=False)
        except Exception:
            print("vibration-failed", flush=True)

    def _on_data(self, sender, data):
        # The upstream DSU sink omits three Switch 2 buttons. Preserve them
        # without opening a socket or synthesizing global keyboard events.
        if len(data) < bridge.MIN_REPORT_LEN:
            return
        # BLE omits the USB report ID. Power info bits 2–5 encode 0–9.
        level = (data[1] >> 2) & 15
        self.dsu.battery = round(level * 100 / 9) if level <= 9 else -1
        self.dsu.extras = data[4]
        super()._on_data(sender, data)


def matches(device, advertisement):
    return any(bridge.SWITCH2_PRO_PID_LE in advertisement.manufacturer_data.get(cid, b"")
               for cid in bridge.NINTENDO_COMPANY_IDS) or (
        "Pro Controller" in (advertisement.local_name or device.name or "")
        and any(cid in advertisement.manufacturer_data for cid in bridge.NINTENDO_COMPANY_IDS))


async def run():
    sink = Gamepad()
    reader = Reader(bridge.Mappings(), sink)
    loop = asyncio.get_running_loop()

    def on_command():
        command = sys.stdin.readline()
        if not command:
            loop.remove_reader(sys.stdin)
        elif command == "identify\n":
            loop.create_task(reader.vibrate())

    loop.add_reader(sys.stdin, on_command)
    while True:
        print("searching", flush=True)
        try:
            device = await bridge.BleakScanner.find_device_by_filter(matches, timeout=30)
            if device:
                print("connecting", flush=True)
                await reader._session(device, "Switch 2 Pro Controller")
                if reader.last_error:
                    print("failed", flush=True)
                    await asyncio.sleep(3)
        except Exception as error:
            print("denied" if "authoriz" in str(error).lower() else "failed", flush=True)
            await asyncio.sleep(5)


if __name__ == "__main__":
    asyncio.run(run())
