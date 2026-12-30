import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = Model()
    let popover = NSPopover()
    var item: NSStatusItem!

    func applicationDidFinishLaunching(_ note: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "sdcard.fill", accessibilityDescription: "CardVault")
        item.button?.target = self
        item.button?.action = #selector(toggle)
        popover.behavior = .transient
        let host = NSHostingController(rootView: Panel(model: model, openViewer: { [unowned self] in window("Viewer", Viewer(model: model)) },
                                                         openSettings: { [unowned self] in window("Settings", Settings(model: model)) },
                                                         openAbout: { [unowned self] in window("About", About()) }))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host

        // Menu bar apps need an Edit menu for copy and paste in text fields.
        let main = NSMenu(), edit = NSMenu(title: "Edit"), holder = NSMenuItem()
        for (title, action, key) in [("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"),
                                     ("Select All", "selectAll:", "a"), ("Close Window", "performClose:", "w")] {
            edit.addItem(withTitle: title, action: Selector((action)), keyEquivalent: key)
        }
        holder.submenu = edit
        main.addItem(holder)
        NSApp.mainMenu = main
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
        if !UserDefaults.standard.bool(forKey: "welcomed") {
            UserDefaults.standard.set(true, forKey: "welcomed")
            window("Welcome", Welcome())
        }

        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didMountNotification, object: nil, queue: .main) { [weak self] n in
            guard let self else { return }
            model.volumes = Volume.mounted()
            let url = n.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL
            guard let card = model.volumes.first(where: { $0.url.path == url?.path && $0.isCard }),
                  model.drives[card.id] == nil else { return }
            if UserDefaults.standard.bool(forKey: "popOnInsert") { show() }
            if UserDefaults.standard.bool(forKey: "auto") && card.isCamera { model.backUp(card) }
        }
        center.addObserver(forName: NSWorkspace.didUnmountNotification, object: nil, queue: .main) { [weak self] _ in
            self?.model.volumes = Volume.mounted()
        }
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        model.busy ? .terminateCancel : .terminateNow
    }
    var windows: [String: NSWindow] = [:]
    func window<V: View>(_ title: String, _ view: V) {
        popover.performClose(nil)
        if windows[title] == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: view))
            w.title = "CardVault " + title
            w.isReleasedWhenClosed = false
            w.center()
            windows[title] = w
        }
        NSApp.activate(ignoringOtherApps: true)
        windows[title]?.makeKeyAndOrderFront(nil)
    }
    func show() {
        guard let button = item.button, !popover.isShown else { return }
        model.volumes = Volume.mounted()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
    @objc func toggle() { popover.isShown ? popover.performClose(nil) : show() }
}

@main enum Main {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
