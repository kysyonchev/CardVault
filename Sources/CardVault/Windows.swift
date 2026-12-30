import SwiftUI
import QuickLookThumbnailing
import ServiceManagement

struct Settings: View {
    @ObservedObject var model: Model
    @AppStorage("auto") var auto = false
    @AppStorage("popOnInsert") var pop = true
    @AppStorage("verify") var verify = true
    @AppStorage("eject") var eject = false
    @AppStorage("mediaOnly") var mediaOnly = false
    @AppStorage("sound") var sound = true

    var body: some View {
        Form {
            Section("When a card is inserted") {
                Toggle("Open the menu", isOn: $pop)
                Toggle("Start backing up automatically", isOn: $auto)
            }
            Section("Copying") {
                Toggle("Verify every new copy (SHA-256)", isOn: $verify)
                Toggle("Only photos, video and audio", isOn: $mediaOnly)
                Toggle("Eject card after a verified backup", isOn: $eject).disabled(!verify)
                TextField("Folder layout", text: $model.template)
                Text("{date} {project} {card}; / makes a subfolder").font(.caption)
            }
            Section("General") {
                Toggle("Play a sound when done", isOn: $sound)
                Toggle("Launch at login", isOn: Binding(
                    get: { SMAppService.mainApp.status == .enabled },
                    set: { on in
                        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
                        catch { model.status = "Login item: \(error.localizedDescription)" }
                        model.objectWillChange.send()
                    }))
            }
            Section("History") {
                Button("Export as CSV…") { model.exportHistory() }.disabled(model.history.isEmpty)
                Button("Clear history", role: .destructive) { model.clearHistory() }.disabled(model.history.isEmpty)
            }
            Section("Remembered drives") {
                ForEach(model.drives.keys.sorted(), id: \.self) { id in
                    LabeledContent(model.drives[id] ?? "") { Button("Forget") { model.forget(id) } }
                }
            }
        }
        .formStyle(.grouped).frame(width: 440, height: 560)
    }
}

final class Gallery: ObservableObject {
    @Published var files: [URL] = []
    @Published var folder: String?
    func load(_ path: String?) {
        folder = path; files = []
        guard let path else { return }
        DispatchQueue.global().async {
            let walker = FileManager.default.enumerator(at: URL(fileURLWithPath: path), includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            var found: [URL] = []
            while found.count < 500, let url = walker?.nextObject() as? URL {
                if Copier.media.contains(url.pathExtension.lowercased()) { found.append(url) }
            }
            DispatchQueue.main.async { if self.folder == path { self.files = found } }
        }
    }
}

final class Thumb: ObservableObject {
    @Published var image: NSImage?
    func load(_ url: URL) {
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 160, height: 120), scale: 2, representationTypes: .all)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { rep, _ in
            DispatchQueue.main.async { self.image = rep?.nsImage }
        }
    }
}

struct Cell: View {
    let url: URL
    @StateObject var thumb = Thumb()
    var body: some View {
        VStack {
            Group {
                if let image = thumb.image { Image(nsImage: image).resizable().scaledToFit() }
                else { Image(systemName: "doc").font(.largeTitle) }
            }.frame(width: 160, height: 120)
            Text(url.lastPathComponent).font(.caption).lineLimit(1)
        }
        .onAppear { thumb.load(url) }
        .onTapGesture(count: 2) { NSWorkspace.shared.open(url) }
        .contextMenu { Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) } }
    }
}

struct Viewer: View {
    @ObservedObject var model: Model
    @StateObject var gallery = Gallery()
    var body: some View {
        NavigationSplitView {
            List {
                Section("On cards now") {
                    ForEach(model.volumes.filter(\.isCard)) { v in Button(v.name) { gallery.load(v.url.path) } }
                }
                Section("Backup history") {
                    ForEach(model.history) { r in
                        ForEach(r.folders, id: \.self) { path in
                            Button { gallery.load(path) } label: {
                                Label {
                                    VStack(alignment: .leading) {
                                        Text("\(r.card) · \(r.files) files")
                                        Text("\(r.date.formatted()) · \(URL(fileURLWithPath: path).pathComponents.dropFirst(2).first ?? "")").font(.caption2)
                                    }
                                } icon: { Image(systemName: r.ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill") }
                            }
                        }
                    }
                }
            }.buttonStyle(.plain).navigationSplitViewColumnWidth(260)
        } detail: {
            ScrollView {
                if gallery.files.isEmpty { Text("Pick a card or backup. Double-click a file to open it.").foregroundStyle(.secondary).padding(40) }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 170))], spacing: 14) {
                    ForEach(gallery.files, id: \.self) { Cell(url: $0) }
                }.padding()
            }
        }
        .frame(minWidth: 800, minHeight: 500)
    }
}
