import SwiftUI

struct Welcome: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Welcome to CardVault").font(.largeTitle.bold())
            Label("Plug in your backup drives and switch them on in the menu.", systemImage: "externaldrive.fill")
            Label("Insert a card, name the project and press Back up now.", systemImage: "sdcard.fill")
            Label("Wait for the green result before you format anything.", systemImage: "checkmark.shield.fill")
            Text("CardVault lives in the menu bar, at the top of your screen.").foregroundStyle(.secondary)
        }
        .padding(30).frame(width: 460)
    }
}

struct About: View {
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    let owner = Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? ""
    var body: some View {
        TabView {
            VStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96)
                Text("CardVault").font(.title.bold())
                Text("Version \(version)")
                Text("Safe, verified camera card backups.").foregroundStyle(.secondary)
                Text(owner).font(.caption)
            }.tabItem { Text("About") }
            page("""
            CardVault is a free software. Use as you please. Just dont steal other people's work please.
            """).tabItem { Text("Terms") }
            page("""
            CardVault does not collect or send any personal data. It has no accounts, analytics or advertising, and makes no network connections.

            Settings, remembered drive names and backup history are stored only on this Mac. You can clear the history in Settings.
            """).tabItem { Text("Privacy") }
        }
        .padding().frame(width: 460, height: 420)
    }
    func page(_ text: String) -> some View {
        ScrollView { Text(text).frame(maxWidth: .infinity, alignment: .leading).padding() }
    }
}
