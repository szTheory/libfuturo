// SPDX-License-Identifier: Apache-2.0
// Measures one window from outside its process: injects arrow keys with
// CGEvent and watches the composited window with ScreenCaptureKit. Every time
// is mach_absolute_time, converted to milliseconds. Writes one JSON file.
//
//   screen-probe --pid PID --out FILE [--trials N] [--seconds S]
//                [--key CODE] [--alt-key CODE] [--reset-key CODE]
//                [--warmup-ms MS]
//   screen-probe --selftest --out FILE   opens its own small window: the
//                                        floor of this method
//
// Scene script, the same for every target: wait --warmup-ms on the title
// screen; learn which pixels move by themselves; press --key to open the
// game's option screen and learn again; press --alt-key and keep the region it
// changes (the option text) and its size; then N timed presses, each at a random
// moment, each timed to the first captured frame where at least half that many
// points of the region differ from the frame before the press. Then hold
// --reset-key to start a game and record every captured frame for --seconds.
// Grey snapshots of the option screen and of the start and end of the
// recording are saved beside the result, so the scene can be checked.
//
// Needs the Screen Recording and Accessibility (event posting) permissions for
// the terminal that runs it. Opens nothing itself except in --selftest.
import AppKit
import CoreMedia
import CoreVideo
import Foundation
import ScreenCaptureKit

// MARK: arguments

var options: [String: String] = [:]
var flags = Set<String>()
do {
  var index = 1
  let args = CommandLine.arguments
  while index < args.count {
    let arg = args[index]
    if arg == "--selftest" {
      flags.insert(arg)
      index += 1
    } else if arg.hasPrefix("--"), index + 1 < args.count {
      options[arg] = args[index + 1]
      index += 2
    } else {
      FileHandle.standardError.write("screen-probe: bad argument \(arg)\n".data(using: .utf8)!)
      exit(2)
    }
  }
}
let selftest = flags.contains("--selftest")
guard let outPath = options["--out"] else {
  FileHandle.standardError.write("screen-probe: --out is required\n".data(using: .utf8)!)
  exit(2)
}
let targetPid: pid_t = selftest ? getpid() : pid_t(options["--pid"] ?? "") ?? 0
let trials = Int(options["--trials"] ?? "") ?? 40
let cadenceSeconds = Double(options["--seconds"] ?? "") ?? 35
let pressKey = CGKeyCode(options["--key"] ?? "") ?? 123  // Left arrow
// The second calibration press and then the timed presses alternate --alt-key
// and --key, so that a choice at the end of its range still changes each time.
let altKey = CGKeyCode(options["--alt-key"] ?? "") ?? pressKey
let resetKey = CGKeyCode(options["--reset-key"] ?? "") ?? 0xFFFF
let warmupMs = Double(options["--warmup-ms"] ?? "") ?? 7000
if targetPid <= 0 {
  FileHandle.standardError.write("screen-probe: --pid is required\n".data(using: .utf8)!)
  exit(2)
}

// MARK: clock

var timebase = mach_timebase_info_data_t()
mach_timebase_info(&timebase)
func ms(_ ticks: UInt64) -> Double {
  Double(ticks) * Double(timebase.numer) / Double(timebase.denom) / 1e6
}
func nowMs() -> Double { ms(mach_absolute_time()) }
// One pairing of the two clocks, so a page's epoch times can be placed.
let clockPair = (mach: nowMs(), epoch: Date().timeIntervalSince1970 * 1000)

func fail(_ message: String) -> Never {
  FileHandle.standardError.write("screen-probe: \(message)\n".data(using: .utf8)!)
  exit(1)
}

// MARK: frames

/// One captured frame reduced to one byte of brightness per point.
final class Capture: NSObject, SCStreamOutput, SCStreamDelegate {
  let lock = NSLock()
  var width = 0
  var height = 0
  var latest: [UInt8] = []
  var previous: [UInt8] = []
  var latestDisplay = 0.0
  var complete = 0
  var idle = 0
  var stopped: Error?

  // Learned noise: pixels that changed while nothing was pressed.
  var learning = false
  var noise: [Bool] = []
  // Region to watch and the time it last changed by itself.
  var region = (x0: 0, y0: 0, x1: -1, y1: -1)
  var regionChangedAt = 0.0
  // An armed trial: baseline, and the first frame that differs from it.
  var armed = false
  var hitPoints = 8  // changed points that count as the response
  var baseline: [UInt8] = []
  var hit: (display: Double, arrival: Double, pixels: Int)?
  // Cadence recording.
  var recording = false
  var frames: [[Double]] = []  // display, arrival, changed points

  static let threshold = 24  // brightness steps; ignores blending noise

  func stream(_ stream: SCStream, didStopWithError error: Error) {
    lock.lock()
    stopped = error
    lock.unlock()
  }

  func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer,
              of type: SCStreamOutputType) {
    let arrival = nowMs()
    guard type == .screen,
          let attachments = CMSampleBufferGetSampleAttachmentsArray(
            sample, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
          let info = attachments.first,
          let statusRaw = info[.status] as? Int,
          let status = SCFrameStatus(rawValue: statusRaw) else { return }
    lock.lock()
    defer { lock.unlock() }
    if status != .complete {
      idle += 1
      return
    }
    guard let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
    let display = (info[.displayTime] as? UInt64).map(ms) ?? arrival
    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    let w = CVPixelBufferGetWidth(buffer)
    let h = CVPixelBufferGetHeight(buffer)
    let row = CVPixelBufferGetBytesPerRow(buffer)
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    if w != width || h != height {
      width = w
      height = h
      latest = [UInt8](repeating: 0, count: w * h)
      noise = [Bool](repeating: false, count: w * h)
    }
    previous = latest
    latest.withUnsafeMutableBufferPointer { out in
      for y in 0..<h {
        let line = base + y * row
        for x in 0..<w {
          let p = line + x * 4  // BGRA
          out[y * w + x] = UInt8((Int(p[0]) + Int(p[1]) * 2 + Int(p[2])) >> 2)
        }
      }
    }
    CVPixelBufferUnlockBaseAddress(buffer, .readOnly)
    complete += 1
    latestDisplay = display

    if learning {
      for i in 0..<(w * h) where abs(Int(latest[i]) - Int(previous[i])) > Capture.threshold {
        noise[i] = true
      }
    }
    if region.x1 >= 0 {
      if countChanged(latest, previous, in: region) > 0 { regionChangedAt = display }
      if armed && hit == nil {
        let changed = countChanged(latest, baseline, in: region)
        if changed >= hitPoints { hit = (display, arrival, changed) }
      }
    }
    if recording {
      var changed = 0
      for i in 0..<(w * h) where abs(Int(latest[i]) - Int(previous[i])) > Capture.threshold {
        changed += 1
      }
      frames.append([display, arrival, Double(changed)])
    }
  }

  /// Points in the region that differ, ignoring learned noise. Caller holds lock.
  func countChanged(_ a: [UInt8], _ b: [UInt8],
                    in r: (x0: Int, y0: Int, x1: Int, y1: Int)) -> Int {
    guard a.count == b.count, a.count == width * height else { return 0 }
    var changed = 0
    for y in r.y0...r.y1 {
      for x in r.x0...r.x1 {
        let i = y * width + x
        if !noise[i] && abs(Int(a[i]) - Int(b[i])) > Capture.threshold { changed += 1 }
      }
    }
    return changed
  }

  func dilateNoise() {
    var grown = noise
    for y in 0..<height {
      for x in 0..<width where noise[y * width + x] {
        for dy in -2...2 {
          for dx in -2...2 {
            let yy = y + dy, xx = x + dx
            if yy >= 0 && yy < height && xx >= 0 && xx < width { grown[yy * width + xx] = true }
          }
        }
      }
    }
    noise = grown
  }
}

// MARK: input

func post(_ key: CGKeyCode, down: Bool) {
  guard let event = CGEvent(keyboardEventSource: CGEventSource(stateID: .hidSystemState),
                            virtualKey: key, keyDown: down) else { fail("CGEvent failed") }
  if key >= 123 && key <= 126 { event.flags = [.maskNumericPad, .maskSecondaryFn] }
  event.postToPid(targetPid)
}

func sleepMs(_ value: Double) async {
  try? await Task.sleep(nanoseconds: UInt64(max(0, value) * 1e6))
}

/// Whether the target is the focused application, asked live through
/// Accessibility (NSRunningApplication.isActive is stale without a run loop).
func isActive() -> Bool {
  var value: CFTypeRef?
  guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(),
                                      kAXFocusedApplicationAttribute as CFString,
                                      &value) == .success,
        let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return false }
  var pid: pid_t = 0
  AXUIElementGetPid(value as! AXUIElement, &pid)
  if pid == targetPid { return true }
  return NSWorkspace.shared.frontmostApplication?.processIdentifier == targetPid
}

/// Brings the target to the front. macOS 14 and later refuse a plain
/// activate() unless the frontmost app yields, so use Accessibility.
func bringToFront() {
  AXUIElementSetAttributeValue(AXUIElementCreateApplication(targetPid),
                               kAXFrontmostAttribute as CFString, kCFBooleanTrue)
}

/// Requests activation through the SDK's cooperative API (macOS 14+) or the
/// legacy call, then the Accessibility frontmost attribute, and waits for the
/// target to actually become active. The activation return value is a request,
/// not a state: only `isActive()` is evidence. Returns whether the target is
/// active after the poll.
func activateAndWait(_ timeoutMs: Double = 2000) async -> Bool {
  if let app = NSRunningApplication(processIdentifier: targetPid) {
    if #available(macOS 14.0, *) {
      _ = app.activate(from: NSRunningApplication.current, options: [.activateAllWindows])
    } else {
      _ = app.activate(options: [.activateAllWindows])
    }
  }
  bringToFront()
  let deadline = nowMs() + timeoutMs
  while nowMs() < deadline {
    if isActive() { return true }
    await sleepMs(50)
  }
  return isActive()
}

// MARK: self-test target

/// A window that inverts on the key and repaints a bar on every display refresh.
final class ProbeView: NSView {
  var on = false
  var tick = 0
  override var acceptsFirstResponder: Bool { true }
  override func keyDown(with event: NSEvent) {
    if (event.keyCode == pressKey || event.keyCode == altKey) && !event.isARepeat {
      on.toggle()
      needsDisplay = true
    }
  }
  override func keyUp(with event: NSEvent) {}
  override func draw(_ dirtyRect: NSRect) {
    (on ? NSColor.white : NSColor.black).setFill()
    NSRect(x: 0, y: 60, width: bounds.width, height: bounds.height - 60).fill()
    NSColor.darkGray.setFill()
    NSRect(x: 0, y: 0, width: bounds.width, height: 60).fill()
    NSColor.orange.setFill()
    NSRect(x: CGFloat(tick % 30) * 10, y: 10, width: 10, height: 40).fill()
  }
  @objc func step(_ link: CADisplayLink) {
    tick += 1
    setNeedsDisplay(NSRect(x: 0, y: 0, width: bounds.width, height: 60))
  }
}

// MARK: driver

/// Saves the latest captured frame as a grey PGM beside the result.
func snapshot(_ capture: Capture, _ suffix: String) {
  capture.lock.lock()
  let (w, h, pixels) = (capture.width, capture.height, capture.latest)
  capture.lock.unlock()
  guard w > 0, pixels.count == w * h else { return }
  var data = "P5\n\(w) \(h)\n255\n".data(using: .ascii)!
  data.append(contentsOf: pixels)
  try? data.write(to: URL(fileURLWithPath: outPath.replacingOccurrences(of: ".json", with: ".\(suffix).pgm")))
}

/// Points that changed since `before`, outside learned noise, and their box.
func changes(_ capture: Capture, since before: [UInt8]) -> (x0: Int, y0: Int, x1: Int, y1: Int, count: Int) {
  capture.lock.lock()
  defer { capture.lock.unlock() }
  let w = capture.width, h = capture.height
  var r = (x0: w, y0: h, x1: -1, y1: -1, count: 0)
  guard before.count == w * h else { return r }
  for y in 0..<h {
    for x in 0..<w {
      let i = y * w + x
      if !capture.noise[i] && abs(Int(capture.latest[i]) - Int(before[i])) > Capture.threshold {
        r.count += 1
        r.x0 = min(r.x0, x); r.y0 = min(r.y0, y); r.x1 = max(r.x1, x); r.y1 = max(r.y1, y)
      }
    }
  }
  return r
}

func writeResult(_ result: [String: Any]) {
  do {
    let data = try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys])
    try data.write(to: URL(fileURLWithPath: outPath))
  } catch {
    fail("could not write the result: \(error)")
  }
}

func run() async {
  var result: [String: Any] = [
    "clock": ["mach_ms": clockPair.mach, "epoch_ms": clockPair.epoch],
    "selftest": selftest,
  ]
  // The window may still be opening: look for up to five seconds.
  var found: SCWindow?
  for _ in 0..<25 {
    let content: SCShareableContent
    do {
      content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    } catch {
      fail("ScreenCaptureKit refused (Screen Recording permission?): \(error)")
    }
    found = content.windows.filter {
      $0.owningApplication?.processID == targetPid && $0.frame.width > 200 && $0.frame.height > 150
    }.max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height })
    if found != nil { break }
    await sleepMs(200)
  }
  guard let window = found else { fail("no on-screen window for the target process") }

  // Activate and prove it before any calibration press: an occluded or
  // unfocused page paints nothing, so a silent 0/40 would be a lie (D-13, N8).
  if !(await activateAndWait()) {
    result["error"] = "target_not_frontmost"
    result["active"] = false
    writeResult(result)
    exit(1)
  }
  result["active_at_start"] = isActive()

  let filter = SCContentFilter(desktopIndependentWindow: window)
  let config = SCStreamConfiguration()
  config.width = Int(window.frame.width)  // points: half the pixels on Retina
  config.height = Int(window.frame.height)
  config.minimumFrameInterval = CMTime(value: 1, timescale: 240)
  config.queueDepth = 8
  config.pixelFormat = kCVPixelFormatType_32BGRA
  config.showsCursor = false
  let capture = Capture()
  let stream = SCStream(filter: filter, configuration: config, delegate: capture)
  let queue = DispatchQueue(label: "libfuturo-latency-capture", qos: .userInteractive)
  do {
    try stream.addStreamOutput(capture, type: .screen, sampleHandlerQueue: queue)
    try await stream.startCapture()
  } catch {
    fail("could not start capture: \(error)")
  }
  result["window_points"] = [Int(window.frame.width), Int(window.frame.height)]
  if let screen = NSScreen.main {
    result["display_max_fps"] = screen.maximumFramesPerSecond
    result["display_scale"] = Double(screen.backingScaleFactor)
  }

  func locked<T>(_ body: () -> T) -> T {
    capture.lock.lock()
    defer { capture.lock.unlock() }
    return body()
  }

  // Title screen, then learn what moves by itself.
  await sleepMs(selftest ? 1000 : warmupMs)
  locked { capture.learning = true }
  await sleepMs(2000)
  locked { capture.learning = false }

  // First press: opens the game's option screen (or, in the self-test, flips
  // the window). Then learn what moves there by itself.
  let before = locked { capture.latest }
  post(pressKey, down: true)
  await sleepMs(120)
  post(pressKey, down: false)
  await sleepMs(900)
  let opened = changes(capture, since: before)
  if opened.count < 30 {
    snapshot(capture, "no-response")
    stream.stopCapture { _ in }
    result["error"] = "the key changed only \(opened.count) points; the window may not have had focus"
    result["active"] = isActive()
    writeResult(result)
    exit(1)
  }
  locked { capture.learning = true }
  await sleepMs(1500)
  locked {
    capture.learning = false
    capture.dilateNoise()
  }
  // Second press, the other key: the region one timed press changes (the
  // option text alone) and how many points it changes.
  let before2 = locked { capture.latest }
  post(altKey, down: true)
  await sleepMs(120)
  post(altKey, down: false)
  await sleepMs(700)
  let calibration = changes(capture, since: before2)
  if calibration.count < 30 {
    snapshot(capture, "no-response")
    stream.stopCapture { _ in }
    result["error"] = "the second key changed only \(calibration.count) points"
    writeResult(result)
    exit(1)
  }
  locked {
    capture.region = (max(0, calibration.x0 - 4), max(0, calibration.y0 - 4),
                      min(capture.width - 1, calibration.x1 + 4), min(capture.height - 1, calibration.y1 + 4))
    capture.hitPoints = max(8, calibration.count / 2)
  }
  snapshot(capture, "options")
  result["region_points"] = locked { [capture.region.x0, capture.region.y0, capture.region.x1, capture.region.y1] }
  result["calibration_points"] = calibration.count
  result["hit_points"] = locked { capture.hitPoints }

  // Timed presses.
  var presses: [[String: Any]] = []
  for trial in 0..<trials {
    let key = trial % 2 == 0 ? pressKey : altKey  // the second press was altKey
    await sleepMs(Double.random(in: 450...750))
    // Wait for the region to be still for 150 ms, at most one more second.
    let quietBy = nowMs() + 1000
    while nowMs() < quietBy {
      let last = locked { capture.regionChangedAt }
      if nowMs() - last > 150 { break }
      await sleepMs(20)
    }
    var refocused = false
    if !isActive() {
      refocused = true
      _ = await activateAndWait()
    }
    let active = isActive()
    let t0: Double = locked {
      capture.baseline = capture.latest
      capture.hit = nil
      capture.armed = true
      return nowMs()
    }
    post(key, down: true)
    let posted = nowMs()
    let deadline = t0 + 600
    var upSent = false
    while nowMs() < deadline {
      if !upSent && nowMs() - t0 >= 100 {
        post(key, down: false)
        upSent = true
      }
      if locked({ capture.hit }) != nil && upSent { break }
      await sleepMs(4)
    }
    if !upSent { post(key, down: false) }
    let hit = locked { () -> (display: Double, arrival: Double, pixels: Int)? in
      capture.armed = false
      return capture.hit
    }
    var press: [String: Any] = ["key": Int(key), "t0": t0, "posted": posted, "active": active, "refocused": refocused]
    if let hit {
      press["display"] = hit.display
      press["arrival"] = hit.arrival
      press["points"] = hit.pixels
    }
    presses.append(press)
  }
  result["presses"] = presses

  // Cadence: start the game and record every captured frame.
  if !selftest && resetKey != 0xFFFF {
    post(resetKey, down: true)
    await sleepMs(400)
    post(resetKey, down: false)
    await sleepMs(3000)
  }
  if !isActive() { _ = await activateAndWait() }
  snapshot(capture, "cadence-start")
  let cadenceStart = nowMs()
  locked {
    capture.frames = []
    capture.recording = true
  }
  await sleepMs((selftest ? 3 : cadenceSeconds) * 1000)
  let (frames, completeCount, idleCount) = locked { () -> ([[Double]], Int, Int) in
    capture.recording = false
    return (capture.frames, capture.complete, capture.idle)
  }
  snapshot(capture, "cadence-end")
  result["cadence"] = ["start": cadenceStart, "end": nowMs(), "active_at_end": isActive(), "frames": frames]
  result["captured_complete"] = completeCount
  result["captured_idle"] = idleCount
  if let error = locked({ capture.stopped }) { result["stream_error"] = "\(error)" }
  try? await stream.stopCapture()
  writeResult(result)
}

// AppKit must be initialised before NSScreen, CGEvent and AX calls; without a
// window the probe stays out of the Dock and never takes focus.
let app = NSApplication.shared
app.setActivationPolicy(selftest ? .regular : .prohibited)
if selftest {
  let window = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 420, height: 300),
                        styleMask: [.titled], backing: .buffered, defer: false)
  window.title = "LibFuturo latency probe check"
  let view = ProbeView(frame: window.contentLayoutRect)
  window.contentView = view
  window.makeKeyAndOrderFront(nil)
  window.makeFirstResponder(view)
  let link = view.displayLink(target: view, selector: #selector(ProbeView.step(_:)))
  link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
  link.add(to: .main, forMode: .common)
  app.activate(ignoringOtherApps: true)
}
Task.detached {
  await run()
  exit(0)
}
app.run()
