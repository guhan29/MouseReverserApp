import Cocoa
import CoreGraphics

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var statusLabel: NSTextField!
    var toggleButton: NSButton!
    
    var eventTap: CFMachPort?
    var runLoopSource: CFRunLoopSource?
    var isRunning: Bool = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 160),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Mouse Scroll Reverser"
        window.center()
        
        let contentView = NSView(frame: window.contentRect(forFrameRect: window.frame))
        
        statusLabel = NSTextField(frame: NSRect(x: 20, y: 95, width: 260, height: 30))
        statusLabel.stringValue = "Status: Stopped"
        statusLabel.isEditable = false
        statusLabel.isBordered = false
        statusLabel.backgroundColor = .clear
        statusLabel.font = NSFont.boldSystemFont(ofSize: 14)
        contentView.addSubview(statusLabel)
        
        toggleButton = NSButton(frame: NSRect(x: 75, y: 35, width: 150, height: 40))
        toggleButton.title = "Start Reverser"
        toggleButton.bezelStyle = .rounded
        toggleButton.target = self
        toggleButton.action = #selector(toggleReverser)
        contentView.addSubview(toggleButton)
        
        window.contentView = contentView
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        startReverser()
    }

    @objc func toggleReverser() {
        if isRunning {
            stopReverser()
        } else {
            startReverser()
        }
    }

    func startReverser() {
        let eventMask = (1 << CGEventType.scrollWheel.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                if type == .scrollWheel {
                    let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous)
                    if isContinuous == 0 {
                        let deltaY = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
                        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: -deltaY)
                        let deltaX = event.getIntegerValueField(.scrollWheelEventDeltaAxis2)
                        event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: -deltaX)
                    }
                }
                return Unmanaged.passRetained(event)
            },
            userInfo: nil
        ) else {
            statusLabel.stringValue = "Error: Enable Accessibility Access"
            return
        }

        self.eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        
        isRunning = true
        statusLabel.stringValue = "Status: Running (Inverting Mouse)"
        toggleButton.title = "Stop Reverser"
    }

    func stopReverser() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource {
                CFRunLoopSourceInvalidate(source)
            }
            eventTap = nil
        }
        isRunning = false
        statusLabel.stringValue = "Status: Stopped"
        toggleButton.title = "Start Reverser"
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()