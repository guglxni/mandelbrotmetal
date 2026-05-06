import Cocoa

// Main application entry point
@main
class AppDelegate: NSObject, NSApplicationDelegate {
    
    private var window: NSWindow!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create the window
        let windowRect = NSRect(x: 100, y: 100, width: 1024, height: 768)
        window = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Mandelbrot Metal — RV College PADP Report"
        window.center()
        
        // Create and set the view controller (window retains it; no extra strong ref needed)
        window.contentViewController = MandelbrotViewController()
        
        // Show the window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
} 