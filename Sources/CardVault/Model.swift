import AppKit
import CryptoKit
import UserNotifications

struct Volume: Identifiable {
    let id: String, url: URL, name: String, isCard: Bool, isCamera: Bool, total: Int, free: Int
    static func mounted() -> [Volume] {
        let keys: [URLResourceKey] = [.volumeUUIDStringKey, .volumeNameKey, .volumeTotalCapacityKey, .volumeIsRemovableKey, .volumeAvailableCapacityKey]
        let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: .skipHiddenVolumes) ?? []
        return urls.compactMap { url in
            guard let v = try? url.resourceValues(forKeys: Set(keys)), url.path.hasPrefix("/Volumes/"),
                  let name = v.volumeName else { return nil }
            let id = v.volumeUUIDString ?? "\(name)-\(v.volumeTotalCapacity ?? 0)"
            let camera = ["DCIM", "PRIVATE", "CLIP", "CONTENTS", "AVF_INFO", "MP_ROOT"].contains {
                FileManager.default.fileExists(atPath: url.appendingPathComponent($0).path) }
            return Volume(id: id, url: url, name: name, isCard: camera || v.volumeIsRemovable == true, isCamera: camera,
                          total: v.volumeTotalCapacity ?? 0, free: v.volumeAvailableCapacity ?? 0)
        }
    }
}

struct Record: Codable, Identifiable {
    var id = UUID()
    let date: Date, card: String, folders: [String], files: Int, ok: Bool
}

final class Model: ObservableObject {
    private let store = UserDefaults.standard
    @Published var volumes = Volume.mounted()
    @Published var drives: [String: String]   // UUID -> name, remembered
    @Published var project: String { didSet { store.set(project, forKey: "project") } }
    @Published var template: String { didSet { store.set(template, forKey: "template") } }
    @Published var progress = 0.0
    @Published var busy = false
    @Published var status = "Insert a card to begin."

    @Published var history: [Record] = []

    init() {
        store.register(defaults: ["verify": true, "popOnInsert": true, "sound": true])
        if let data = store.data(forKey: "history") { history = (try? JSONDecoder().decode([Record].self, from: data)) ?? [] }
        drives = store.dictionary(forKey: "drives") as? [String: String] ?? [:]
        project = store.string(forKey: "project") ?? "Untitled"
        template = store.string(forKey: "template") ?? "{date} {project}/{card}"
    }
    var targets: [Volume] { volumes.filter { drives[$0.id] != nil } }

    func toggle(_ v: Volume) {
        drives[v.id] = drives[v.id] == nil ? v.name : nil
        store.set(drives, forKey: "drives")
    }
    func clearHistory() { history = []; store.removeObject(forKey: "history") }

    func exportHistory() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "CardVault history.csv"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let quote = { (s: String) in "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        let rows = history.map { r in
            [r.date.ISO8601Format(), r.card, "\(r.files)", r.ok ? "OK" : "FAILED", r.folders.joined(separator: "; ")].map(quote).joined(separator: ",")
        }
        do { try (["Date,Card,Files,Result,Folders"] + rows).joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8) }
        catch { status = "Export failed: \(error.localizedDescription)" }
    }

    func forget(_ id: String) { drives[id] = nil; store.set(drives, forKey: "drives") }

    func folder(for card: Volume) -> [String] {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        let clean = { (s: String) in s.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-") }
        return template
            .replacingOccurrences(of: "{date}", with: f.string(from: Date()))
            .replacingOccurrences(of: "{project}", with: clean(project))
            .replacingOccurrences(of: "{card}", with: clean(card.name))
            .split(separator: "/").map(String.init).filter { $0 != "." && $0 != ".." }
    }

    func backUp(_ card: Volume) {
        let dests = targets.filter { $0.id != card.id }
        guard !busy, !dests.isEmpty else { return }
        let parts = folder(for: card)
        Copier.cancelled = false
        busy = true; progress = 0; status = "Reading \(card.name)…"
        let verify = store.bool(forKey: "verify"), mediaOnly = store.bool(forKey: "mediaOnly")
        let roots = dests.map { d in parts.reduce(d.url) { $0.appendingPathComponent($1) } }
        let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "Card backup")
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Copier.run(card: card.url, roots: roots, verify: verify, mediaOnly: mediaOnly) { p, name in
                DispatchQueue.main.async { self.progress = p; self.status = name }
            }
            DispatchQueue.main.async {
                self.busy = false; self.status = result.message
                self.history.insert(Record(date: Date(), card: card.name, folders: roots.map(\.path),
                                           files: result.files, ok: result.ok), at: 0)
                self.history = Array(self.history.prefix(50))
                self.store.set(try? JSONEncoder().encode(self.history), forKey: "history")
                if result.ok && verify && self.store.bool(forKey: "eject") {
                    do { try NSWorkspace.shared.unmountAndEjectDevice(at: card.url); self.status += " Card ejected." }
                    catch { self.status += " Could not eject the card." }
                }
                ProcessInfo.processInfo.endActivity(activity)
                let note = UNMutableNotificationContent()
                note.title = result.ok ? "Backup complete" : "Backup needs attention"
                note.body = self.status
                UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: note, trigger: nil))
                if self.store.bool(forKey: "sound") { NSSound(named: result.ok ? "Glass" : "Basso")?.play() }
            }
        }
    }
}
