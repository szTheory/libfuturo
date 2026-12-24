// SPDX-License-Identifier: Apache-2.0
// Development-only macOS reader. Report one supported gamepad using standard button positions.
import AppKit
import GameController
import CoreHaptics

#if NODE_ADDON
// Electron owns the app and the run loop. Never change its activation policy.
private var emit: (@convention(c) (UnsafePointer<CChar>) -> Void)?
private var timer: Timer?
#endif

var current: GCController?
var engine: CHHapticEngine?
var last = ""
var captureHome = false
var captureShare = false
var pendingButtons = 0

// Keep short taps visible until the next sample, even if released between ticks.
func watchButton(_ button: GCControllerButtonInput?, bit: Int) {
    button?.pressedChangedHandler = { _, _, pressed in
        if pressed { pendingButtons |= 1 << bit }
        #if NODE_ADDON
        DispatchQueue.main.async { sample() }
        #endif
    }
}

func updateGestures() {
    current?.extendedGamepad?.buttonHome?.preferredSystemGestureState = captureHome ? .disabled : .enabled
    current?.physicalInputProfile.buttons[GCInputButtonShare]?.preferredSystemGestureState =
        captureHome && captureShare ? .disabled : .enabled
}

func family(_ controller: GCController) -> String? {
    switch controller.productCategory {
    case "Switch Pro Controller": return "switch"
    case GCProductCategoryXboxOne: return "xbox"
    case GCProductCategoryDualSense: return "dualsense"
    case GCProductCategoryDualShock4: return "dualshock"
    default: return nil
    }
}
func identify() {
    guard let haptics = current?.haptics else { return }
    do {
        if engine == nil {
            engine = haptics.createEngine(withLocality: .default)
        }
        guard let engine else { return }
        try engine.start()
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
        ], relativeTime: 0, duration: 0.15)
        let pattern = try CHHapticPattern(events: [event], parameters: [])
        try engine.makePlayer(with: pattern).start(atTime: 0)
    } catch {
        engine = nil
        fputs("Controller haptics unavailable\n", stderr)
    }
}

func sample(force: Bool = false) {
    let controllers = GCController.controllers()
    let controller = current.flatMap { controllers.contains($0) ? $0 : nil }
        ?? controllers.first { family($0) != nil && $0.extendedGamepad != nil }
    if controller !== current {
        current?.extendedGamepad?.buttonHome?.preferredSystemGestureState = .enabled
        current?.physicalInputProfile.buttons[GCInputButtonShare]?.preferredSystemGestureState = .enabled
        current?.extendedGamepad?.buttonHome?.pressedChangedHandler = nil
        current?.physicalInputProfile.buttons[GCInputButtonShare]?.pressedChangedHandler = nil
        pendingButtons = 0
        engine = nil
        current = controller
        watchButton(current?.extendedGamepad?.buttonHome, bit: 16)
        watchButton(current?.physicalInputProfile.buttons[GCInputButtonShare], bit: 17)
        updateGestures()
    }
    var message = "-1"
    if let controller, let type = family(controller), let pad = controller.extendedGamepad {
        let nintendo = type == "switch"
        // Nintendo A is right and B is bottom. Gamepad API indices are positional.
        let buttons: [GCControllerButtonInput?] = [
            nintendo ? pad.buttonB : pad.buttonA, nintendo ? pad.buttonA : pad.buttonB,
            nintendo ? pad.buttonY : pad.buttonX, nintendo ? pad.buttonX : pad.buttonY,
            pad.leftShoulder, pad.rightShoulder, pad.leftTrigger, pad.rightTrigger,
            pad.buttonOptions, pad.buttonMenu, pad.leftThumbstickButton, pad.rightThumbstickButton,
            pad.dpad.up, pad.dpad.down, pad.dpad.left, pad.dpad.right, pad.buttonHome,
            controller.physicalInputProfile.buttons[GCInputButtonShare]
        ]
        var mask = pendingButtons
        pendingButtons = 0
        for (index, button) in buttons.enumerated() where button?.isPressed == true {
            mask |= 1 << index
        }
        let axes = [pad.leftThumbstick.xAxis.value, -pad.leftThumbstick.yAxis.value,
                    pad.rightThumbstick.xAxis.value, -pad.rightThumbstick.yAxis.value]
        let values = axes.map { abs($0) < 0.12 ? 0 : Int(($0 * 100).rounded()) }
        let bound = pad.buttonHome?.isBoundToSystemGesture == true ? 1 : 0
        let charge = controller.battery?.batteryLevel ?? -1
        let battery = (0...1).contains(charge) ? Int((charge * 100).rounded()) : -1
        message = type + " " + ([mask, bound, battery] + values).map(String.init).joined(separator: " ")
    }
    if force || message != last {
        last = message
        #if NODE_ADDON
        message.withCString { emit?($0) }
        #else
        print(message)
        fflush(stdout)
        #endif
    }
}

func handleCommand(_ command: String) {
    switch command {
    case "identify": identify()
    case "refresh": sample(force: true)
    case "capture-home", "release-home":
        captureHome = command == "capture-home"
        updateGestures()
    case "capture-share", "release-share":
        captureShare = command == "capture-share"
        updateGestures()
    default: break
    }
}

#if NODE_ADDON
@_cdecl("lf_controller_start")
public func startReader(_ callback: @escaping @convention(c) (UnsafePointer<CChar>) -> Void) {
    emit = callback
    last = ""
    timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 120.0, repeats: true) { _ in sample() }
    sample(force: true)
}

@_cdecl("lf_controller_command")
public func commandReader(_ value: UnsafePointer<CChar>) {
    handleCommand(String(cString: value))
}

@_cdecl("lf_controller_stop")
public func stopReader() {
    timer?.invalidate()
    timer = nil
    captureHome = false
    captureShare = false
    updateGestures()
    current?.extendedGamepad?.buttonHome?.pressedChangedHandler = nil
    current?.physicalInputProfile.buttons[GCInputButtonShare]?.pressedChangedHandler = nil
    current = nil
    engine = nil
    emit = nil
    pendingButtons = 0
}
#else
@main
struct StandaloneReader {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        GCController.shouldMonitorBackgroundEvents = true
        let commands = DispatchSource.makeReadSource(fileDescriptor: STDIN_FILENO, queue: .main)
        commands.setEventHandler {
            let data = FileHandle.standardInput.availableData
            if data.isEmpty { exit(0) }
            for command in String(decoding: data, as: UTF8.self).split(separator: "\n") {
                handleCommand(String(command))
            }
        }
        commands.resume()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 120.0, repeats: true) { _ in
            if getppid() == 1 { exit(0) }
            sample()
        }
        withExtendedLifetime((commands, timer)) { app.run() }
    }
}
#endif
