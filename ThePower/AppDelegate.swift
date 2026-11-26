import AppKit
import AVFoundation
import IOKit.ps
import ServiceManagement

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var enabledMenuItem: NSMenuItem!
    private var launchAtStartupMenuItem: NSMenuItem!
    private var audioPlayer: AVAudioPlayer?
    private var powerSourceRunLoopSource: CFRunLoopSource?
    private var wasOnACPower = true

    private var enabled = true

    func applicationDidFinishLaunching(_ notification: Notification) {
        createStatusItem()
        startObservingPowerSource()
    }

    private func createStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            let image = NSImage(named: "plug")
            image?.isTemplate = true
            button.image = image
        }

        let menu = NSMenu()

        enabledMenuItem = NSMenuItem(title: "Enabled", action: #selector(toggleEnabled), keyEquivalent: "")
        enabledMenuItem.target = self
        enabledMenuItem.state = enabled ? .on : .off
        menu.addItem(enabledMenuItem)

        menu.addItem(.separator())

        launchAtStartupMenuItem = NSMenuItem(title: "Launch at Startup", action: #selector(toggleLaunchAtStartup), keyEquivalent: "")
        launchAtStartupMenuItem.target = self
        launchAtStartupMenuItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(launchAtStartupMenuItem)

        menu.addItem(.separator())

        let quitMenuItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "")
        quitMenuItem.target = self
        menu.addItem(quitMenuItem)

        statusItem.menu = menu
    }

    @objc private func toggleEnabled(_ sender: NSMenuItem) {
        enabled = !enabled
        sender.state = enabled ? .on : .off
    }

    @objc private func toggleLaunchAtStartup(_ sender: NSMenuItem) {
        let shouldEnable = SMAppService.mainApp.status != .enabled
        do {
            if shouldEnable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            sender.state = shouldEnable ? .on : .off
        } catch {
            NSLog("Failed to update launch-at-startup setting: \(error)")
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func startObservingPowerSource() {
        wasOnACPower = currentlyOnACPower()

        let context = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        let runLoopSource = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let appDelegate = Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue()
            appDelegate.handlePowerSourceChange()
        }, context).takeRetainedValue()

        powerSourceRunLoopSource = runLoopSource
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)
    }

    private func currentlyOnACPower() -> Bool {
        IOPSGetProvidingPowerSourceType(nil)?.takeRetainedValue() as String? == kIOPSACPowerValue
    }

    private func handlePowerSourceChange() {
        let onACPower = currentlyOnACPower()
        defer { wasOnACPower = onACPower }

        guard onACPower, !wasOnACPower, enabled else { return }
        playSound()
    }

    private func playSound() {
        guard let url = Bundle.main.url(forResource: "thepower", withExtension: "mp3") else {
            NSLog("thepower.mp3 not found in bundle")
            return
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = 0.5
            player.play()
            audioPlayer = player
        } catch {
            NSLog("Failed to play thepower.mp3: \(error)")
        }
    }
}
