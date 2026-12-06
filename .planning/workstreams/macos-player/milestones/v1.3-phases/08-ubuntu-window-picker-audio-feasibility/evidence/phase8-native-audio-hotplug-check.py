import ctypes as c
import json
import os
import re
import secrets
import signal
import subprocess
import sys
import time

class Spec(c.Structure):
    _fields_ = [("format", c.c_uint32), ("channels", c.c_int), ("freq", c.c_int)]

class DeviceEvent(c.Structure):
    _fields_ = [("kind", c.c_uint32), ("reserved", c.c_uint32), ("timestamp", c.c_uint64),
                ("device", c.c_uint32), ("recording", c.c_bool)]

class Event(c.Union):
    _fields_ = [("audio", DeviceEvent), ("padding", c.c_uint8 * 128)]

def bind(name, result, *args):
    function = getattr(sdl, name)
    function.restype, function.argtypes = result, args
    return function

def pactl(*args):
    done = subprocess.run(["/usr/bin/pactl", *args], capture_output=True, text=True, timeout=3)
    if done.returncode != 0 or len(done.stdout) > 32000:
        raise RuntimeError("pactl")
    return done.stdout.strip()

def check(test):
    if not test:
        raise RuntimeError("check")

def pause_until(predicate):
    deadline = time.monotonic() + 7
    while time.monotonic() < deadline:
        if predicate():
            return True
        pump()
        time.sleep(0.025)
    return False

def expect_restored():
    return pactl("get-default-sink") == "auto_null" and         all(line.split()[1:2] != [name] for line in pactl("list", "short", "sinks").splitlines())

def stop(*args):
    raise RuntimeError("interrupted")

signal.signal(signal.SIGTERM, stop)
sdl = c.CDLL(sys.argv[1])
init = bind("SDL_Init", c.c_bool, c.c_uint32)
quit_sdl = bind("SDL_Quit", None)
version = bind("SDL_GetVersion", c.c_int)
driver = bind("SDL_GetCurrentAudioDriver", c.c_char_p)
pump = bind("SDL_PumpEvents", None)
devices = bind("SDL_GetAudioPlaybackDevices", c.POINTER(c.c_uint32), c.POINTER(c.c_int))
name_of = bind("SDL_GetAudioDeviceName", c.c_char_p, c.c_uint32)
free = bind("SDL_free", None, c.c_void_p)
open_stream = bind("SDL_OpenAudioDeviceStream", c.c_void_p, c.c_uint32, c.POINTER(Spec), c.c_void_p, c.c_void_p)
stream_id = bind("SDL_GetAudioStreamDevice", c.c_uint32, c.c_void_p)
destroy = bind("SDL_DestroyAudioStream", None, c.c_void_p)
paused = bind("SDL_AudioStreamDevicePaused", c.c_bool, c.c_void_p)
resume = bind("SDL_ResumeAudioStreamDevice", c.c_bool, c.c_void_p)
submit = bind("SDL_PutAudioStreamData", c.c_bool, c.c_void_p, c.c_void_p, c.c_int)
queued = bind("SDL_GetAudioStreamQueued", c.c_int, c.c_void_p)
poll = bind("SDL_PollEvent", c.c_bool, c.POINTER(Event))

marker = secrets.token_hex(8)
name = "lfp8_diag_" + marker
description = "LFPhase8Diag-" + marker
stage = "idle_baseline"
report = {"baseline": False, "module_visible": False, "physical_device": False,
          "logical_stream": False, "loss_event": False, "physical_event": False,
          "explicit_reopen_rejected": False, "default_restored": False}
module = None
stream = None
initialized = False
try:
    check(pactl("get-default-sink") == "auto_null")
    check([line.split()[1] for line in pactl("list", "short", "sinks").splitlines()] == ["auto_null"])
    check(not pactl("list", "short", "sink-inputs"))
    report["baseline"] = True
    stage = "initialize"
    check(init(0x10 | 0x4000))
    initialized = True
    check(version() == 3004020 and driver() == b"pulseaudio")
    stage = "temporary_sink"
    identifier = pactl("load-module", "module-null-sink", "sink_name=" + name,
                       "sink_properties=device.description=" + description)
    check(re.fullmatch(r"[0-9]{1,10}", identifier))
    module = identifier
    check(pactl("get-default-sink") in ("auto_null", name))
    check(not pactl("list", "short", "sink-inputs"))
    names = [line.split()[1] for line in pactl("list", "short", "sinks").splitlines()]
    check(name in names and set(names) <= {name, "auto_null"})
    report["module_visible"] = True
    stage = "enumerate"
    physical = 0
    def see_device():
        global physical
        count = c.c_int()
        listing = devices(c.byref(count))
        if not listing:
            return False
        try:
            matches = [listing[i] for i in range(count.value) if name_of(listing[i]) == description.encode()]
            if len(matches) == 1:
                physical = matches[0]
            return len(matches) == 1
        finally:
            free(listing)
    check(pause_until(see_device))
    report["physical_device"] = True
    stage = "open_stream"
    spec = Spec(0x8010, 1, 48000)
    stream = open_stream(physical, c.byref(spec), None, None)
    check(stream)
    logical = stream_id(stream)
    check(logical and logical != physical and paused(stream))
    data = (c.c_int16 * 1024)()
    check(submit(stream, data, c.sizeof(data)) and queued(stream) == c.sizeof(data))
    check(resume(stream) and not paused(stream))
    report["logical_stream"] = True
    stage = "module_removal"
    pactl("unload-module", module)
    module = None
    check(pause_until(expect_restored))
    report["default_restored"] = True
    stage = "logical_removal"
    event = Event()
    def see_removal():
        while poll(c.byref(event)):
            if event.audio.kind == 0x1101 and not event.audio.recording:
                report["loss_event"] |= event.audio.device == logical
                report["physical_event"] |= event.audio.device == physical
        return report["loss_event"]
    check(pause_until(see_removal))
    stage = "explicit_reopen"
    destroy(stream)
    stream = None
    stream = open_stream(physical, c.byref(spec), None, None)
    check(not stream)
    report["explicit_reopen_rejected"] = True
    stage = "pass"
except (RuntimeError, OSError, subprocess.TimeoutExpired):
    pass
finally:
    if stream:
        destroy(stream)
    if initialized:
        quit_sdl()
    if report["baseline"]:
        try:
            lines = [line.split() for line in pactl("list", "short", "modules").splitlines()]
            owned = [row[0] for row in lines if len(row) > 2 and row[1] == "module-null-sink"
                     and "sink_name="+name in row[2:] and re.fullmatch(r"[0-9]{1,10}", row[0])]
            if len(owned) == 1:
                pactl("unload-module", owned[0])
            until = time.monotonic() + 4
            while not expect_restored() and time.monotonic() < until:
                time.sleep(0.1)
            report["default_restored"] = expect_restored()
        except (RuntimeError, OSError, subprocess.TimeoutExpired):
            report["default_restored"] = False
report["stage"] = stage
print(json.dumps(report, sort_keys=True))
