import AppKit
import ApplicationServices
import CoreGraphics
import WorkspaceCore

enum DesktopError: LocalizedError {
    case accessibility, conflict, window(String)
    var errorDescription: String? {
        switch self {
        case .accessibility: "Grant Spacey Accessibility access in System Settings."
        case .conflict: "AeroSpace is running. Spacey starts as soon as it quits."
        case .window(let message): message
        }
    }
}

@MainActor
final class MacDesktop {
    struct Window {
        var element: AXUIElement
        var pid: pid_t
        var appID: String
        var title: String
        var identifier: String
        var frame: Frame
        var minimized: Bool
        // A settings window floats in Others whatever the app; a dialog or a window that can't be
        // zoomed does when no category claims its app.
        var settings = false
        var fixedSize = false
        // False for a window that can be moved but not resized, like a phone simulator.
        var resizable = true
    }

    static let settingsTitles: Set<String> = ["Settings", "Preferences", "Options", "Settings…", "Preferences…"]

    static func isSettings(_ window: AXUIElement, title: String) -> Bool { settingsTitles.contains(title) }

    // Some apps' main windows report themselves as dialogs on macOS 26, so a dialog only counts
    // when its app is unclaimed, like a window that can't be zoomed.
    static func isFixedSize(_ window: AXUIElement) -> Bool {
        if attribute(window, kAXSubroleAttribute) as? String == kAXDialogSubrole { return true }
        guard let zoom = attribute(window, kAXZoomButtonAttribute), CFGetTypeID(zoom) == AXUIElementGetTypeID() else { return true }
        return attribute(zoom as! AXUIElement, kAXEnabledAttribute) as? Bool == false
    }

    static var trusted: Bool { AXIsProcessTrusted() }

    static func requestAccess() {
        let options = ["AXTrustedCheckOptionPrompt": true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func displays() -> [Display] {
        let mainHeight = CGDisplayBounds(CGMainDisplayID()).height
        return NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
                  let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue() else { return nil }
            let id = CFUUIDCreateString(nil, uuid)! as String
            let bounds = CGDisplayBounds(number.uint32Value)
            let visible = screen.visibleFrame
            // AX/CoreGraphics use a top-left origin; AppKit uses bottom-left.
            return Display(id: id, name: screen.localizedName,
                           frame: Frame(x: bounds.minX, y: bounds.minY, width: bounds.width, height: bounds.height),
                           usableFrame: Frame(x: visible.minX, y: mainHeight - visible.maxY,
                                              width: visible.width, height: visible.height))
        }
    }

    static func screen(for display: Display) -> NSScreen? {
        NSScreen.screens.first { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
                  let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue() else { return false }
            return CFUUIDCreateString(nil, uuid)! as String == display.id
        }
    }

    // Set when an app was too busy to answer, so its windows aren't mistaken for closed.
    static var timedOut = false

    static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, name as CFString, &value)
        if result == .cannotComplete { timedOut = true }
        guard result == .success else { return nil }
        return value
    }

    static func frame(_ element: AXUIElement) -> Frame? {
        guard let p = attribute(element, kAXPositionAttribute), CFGetTypeID(p) == AXValueGetTypeID(),
              let s = attribute(element, kAXSizeAttribute), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(p as! AXValue, .cgPoint, &point),
              AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
        return Frame(x: point.x, y: point.y, width: size.width, height: size.height)
    }

    // Standard windows, plus "dialogs" that have the full set of title-bar buttons. macOS 26 reports
    // some ordinary windows (minimized Zen and Finder windows, for one) as dialogs; real panels like
    // status popovers have no buttons and stay unmanaged.
    static func isWindow(_ window: AXUIElement) -> Bool {
        let subrole = attribute(window, kAXSubroleAttribute) as? String
        if subrole == kAXStandardWindowSubrole { return true }
        guard subrole == kAXDialogSubrole, attribute(window, kAXModalAttribute) as? Bool != true else { return false }
        return [kAXCloseButtonAttribute, kAXMinimizeButtonAttribute, kAXZoomButtonAttribute].allSatisfy { attribute(window, $0) != nil }
    }

    // Every manageable window, and the apps that were too busy to say what windows they have. A
    // browser in the middle of loading a page can miss the deadline; its windows are still there.
    static func windows() -> (windows: [Window], unreachable: Set<pid_t>) {
        guard trusted else { return ([], []) }
        var unreachable: Set<pid_t> = []
        let found = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.processIdentifier != ProcessInfo.processInfo.processIdentifier
        }.flatMap { app -> [Window] in
            guard let appID = app.bundleIdentifier else { return [] }
            let element = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(element, 0.25)
            timedOut = false
            defer { if timedOut { unreachable.insert(app.processIdentifier) } }
            guard let windows = attribute(element, kAXWindowsAttribute) as? [AXUIElement] else { return [] }
            return windows.compactMap { window in
                guard isWindow(window),
                      attribute(window, "AXFullScreen") as? Bool != true,
                      let rect = frame(window) else { return nil }
                var positionSettable = DarwinBoolean(false)
                var sizeSettable = DarwinBoolean(false)
                AXUIElementIsAttributeSettable(window, kAXPositionAttribute as CFString, &positionSettable)
                AXUIElementIsAttributeSettable(window, kAXSizeAttribute as CFString, &sizeSettable)
                // Simulator windows can't be resized, but they still belong in a workspace.
                guard positionSettable.boolValue, sizeSettable.boolValue || DesktopState.companions.contains(appID) else { return nil }
                let title = attribute(window, kAXTitleAttribute) as? String ?? ""
                return Window(element: window, pid: app.processIdentifier, appID: appID, title: title,
                              identifier: attribute(window, kAXIdentifierAttribute) as? String ?? "",
                              frame: rect,
                              minimized: attribute(window, kAXMinimizedAttribute) as? Bool ?? false,
                              settings: isSettings(window, title: title), fixedSize: isFixedSize(window),
                              resizable: sizeSettable.boolValue)
            }
        }
        return (found, unreachable)
    }

    static func setMinimized(_ window: Window, _ minimized: Bool) throws {
        let result = AXUIElementSetAttributeValue(window.element, kAXMinimizedAttribute as CFString,
                                                 minimized ? kCFBooleanTrue : kCFBooleanFalse)
        guard result == .success else { throw DesktopError.window("\(window.appID): minimize failed (\(result.rawValue)).") }
    }

    // Apps that enable AXEnhancedUserInterface (Chrome, Electron, anything a screen reader touched)
    // animate every AX move. Turning it off for the duration makes moves land instantly.
    static func withoutEnhancedUI<T>(_ pid: pid_t, _ body: () throws -> T) rethrows -> T {
        let app = AXUIElementCreateApplication(pid)
        let enhanced = attribute(app, "AXEnhancedUserInterface") as? Bool == true
        if enhanced { AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, kCFBooleanFalse) }
        defer { if enhanced { AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue) } }
        return try body()
    }

    static func setPosition(_ window: Window, _ target: Frame) {
        var point = CGPoint(x: target.x, y: target.y)
        withoutEnhancedUI(window.pid) {
            _ = AXUIElementSetAttributeValue(window.element, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &point)!)
        }
    }

    static func setFrame(_ window: Window, _ target: Frame) throws {
        if frame(window.element)?.approximatelyEquals(target) == true { return }
        var point = CGPoint(x: target.x, y: target.y)
        var size = CGSize(width: target.width, height: target.height)
        let position = AXValueCreate(.cgPoint, &point)!
        let dimensions = AXValueCreate(.cgSize, &size)!
        try withoutEnhancedUI(window.pid) {
            // Some apps clamp sizes differently depending on the current position.
            _ = AXUIElementSetAttributeValue(window.element, kAXSizeAttribute as CFString, dimensions)
            let moved = AXUIElementSetAttributeValue(window.element, kAXPositionAttribute as CFString, position)
            let resized = AXUIElementSetAttributeValue(window.element, kAXSizeAttribute as CFString, dimensions)
            guard moved == .success, resized == .success,
                  let actual = frame(window.element), near(actual, target) else {
                throw DesktopError.window("\(window.appID) refused its tile size. Its minimum size may exceed the available tile.")
            }
        }
    }

    static func raise(_ window: Window) {
        NSRunningApplication(processIdentifier: window.pid)?.activate()
        _ = AXUIElementPerformAction(window.element, kAXRaiseAction as CFString)
        _ = AXUIElementSetAttributeValue(window.element, kAXMainAttribute as CFString, kCFBooleanTrue)
    }

    // Within 24pt: terminals and editors snap their size to whole character cells.
    static func near(_ a: Frame, _ b: Frame) -> Bool {
        abs(a.x - b.x) < 24 && abs(a.y - b.y) < 24 && abs(a.width - b.width) < 24 && abs(a.height - b.height) < 24
    }

    static func close(_ window: Window) {
        if let button = attribute(window.element, kAXCloseButtonAttribute), CFGetTypeID(button) == AXUIElementGetTypeID() {
            _ = AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString)
        }
    }

    // Cmd-N to the frontmost app: a new window, the same as choosing File > New Window.
    static func newWindow() {
        let source = CGEventSource(stateID: .hidSystemState)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: 45, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }

    static func focusedIsFullscreen() -> Bool {
        guard let element = focusedElement() else { return false }
        return attribute(element, "AXFullScreen") as? Bool == true
    }

    static func focusedElement() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let value = attribute(AXUIElementCreateApplication(app.processIdentifier), kAXFocusedWindowAttribute),
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
}
