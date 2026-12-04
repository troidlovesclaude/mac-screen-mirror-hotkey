// Registers Shift+Command+Comma as a system-wide hot key and opens "Mirror Screen.app" when it is pressed.
// System hot keys are delivered before the frontmost app sees the key press, so no app can intercept it.
// Mirror Screen.app does the actual work and holds the Accessibility permission; this helper needs none.

import AppKit
import Carbon.HIToolbox

let mirrorAppURL = Bundle.main.bundleURL
    .deletingLastPathComponent()
    .appendingPathComponent("Mirror Screen.app")

func showAlert(_ title: String, _ message: String) {
    let alert = NSAlert()
    alert.alertStyle = .critical
    alert.messageText = title
    alert.informativeText = message
    NSApp.activate(ignoringOtherApps: true)
    alert.runModal()
}

func failAndExit(_ message: String) -> Never {
    showAlert("Screen mirroring hotkey could not start", message)
    exit(1)
}

func openMirrorApp() {
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = false
    NSWorkspace.shared.openApplication(at: mirrorAppURL, configuration: configuration) { _, error in
        guard let error else { return }
        DispatchQueue.main.async {
            showAlert("Screen mirroring hotkey failed",
                      "Could not open \(mirrorAppURL.path): \(error.localizedDescription)")
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

guard FileManager.default.fileExists(atPath: mirrorAppURL.path) else {
    failAndExit("Mirror Screen.app was not found at \(mirrorAppURL.path). It must sit in the same folder as this helper.")
}

var pressedEvent = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
let handlerStatus = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
    openMirrorApp()
    return noErr
}, 1, &pressedEvent, nil, nil)
guard handlerStatus == noErr else {
    failAndExit("Could not install the key handler (error \(handlerStatus)).")
}

var hotKeyRef: EventHotKeyRef?
let hotKeyID = EventHotKeyID(signature: OSType(0x4D49_5250), id: 1) // "MIRP"
let registerStatus = RegisterEventHotKey(UInt32(kVK_ANSI_Comma),
                                         UInt32(cmdKey | shiftKey),
                                         hotKeyID,
                                         GetApplicationEventTarget(),
                                         0,
                                         &hotKeyRef)
guard registerStatus == noErr else {
    failAndExit("Shift+Command+, could not be registered (error \(registerStatus)). Another app has probably claimed it as a system-wide shortcut.")
}

app.run()
