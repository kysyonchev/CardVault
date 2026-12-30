import SwiftUI

func size(_ bytes: Int) -> String { ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file) }

struct VolumeRow: View {
    let volume: Volume
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: volume.isCard ? "sdcard.fill" : "externaldrive.fill").font(.title2).foregroundStyle(.teal)
            VStack(alignment: .leading, spacing: 3) {
                Text(volume.name).fontWeight(.medium).lineLimit(1)
                ProgressView(value: Double(max(0, volume.total - volume.free)), total: Double(max(1, volume.total))).tint(.teal)
                Text("\(size(volume.free)) free of \(size(volume.total))").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}

extension View {
    func tile() -> some View { padding(10).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12)) }
}

struct Panel: View {
    @ObservedObject var model: Model
    let openViewer: () -> Void, openSettings: () -> Void, openAbout: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "lock.shield.fill").font(.title)
                Text("CardVault").font(.title3.bold())
                Spacer()
                Button(action: openViewer) { Image(systemName: "photo.on.rectangle") }.help("Viewer")
                Button(action: openSettings) { Image(systemName: "gearshape.fill") }.help("Settings")
                Button(action: openAbout) { Image(systemName: "info.circle.fill") }.help("About")
                Button { NSApp.terminate(nil) } label: { Image(systemName: "power") }.disabled(model.busy).help("Quit")
            }
            .buttonStyle(.borderless).tint(.white).foregroundStyle(.white)
            .padding(12)
            .background(LinearGradient(colors: [.teal, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 12))

            let cards = model.volumes.filter { $0.isCard && model.drives[$0.id] == nil }
            if cards.isEmpty { Label("Insert a card to begin", systemImage: "sdcard").foregroundStyle(.secondary).frame(maxWidth: .infinity).tile() }
            ForEach(cards) { card in
                VStack(spacing: 8) {
                    VolumeRow(volume: card)
                    Button { model.backUp(card) } label: { Label("Back up now", systemImage: "arrow.down.circle.fill").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).controlSize(.large).tint(.teal)
                        .disabled(model.busy || model.targets.isEmpty)
                }.tile()
            }

            VStack(alignment: .leading, spacing: 6) {
                TextField("Project name", text: $model.project).textFieldStyle(.roundedBorder)
                Label(model.folder(for: cards.first ?? Volume(id: "", url: URL(fileURLWithPath: "/"), name: "Card", isCard: true, isCamera: true, total: 0, free: 0)).joined(separator: " › "),
                      systemImage: "folder.fill").font(.caption).foregroundStyle(.secondary)
            }.tile()

            Text("DRIVES").font(.caption2.bold()).foregroundStyle(.secondary)
            ForEach(model.volumes) { v in
                HStack {
                    VolumeRow(volume: v)
                    Toggle("", isOn: Binding(get: { model.drives[v.id] != nil }, set: { _ in model.toggle(v) }))
                        .labelsHidden().toggleStyle(.switch).disabled(model.busy)
                }.tile()
            }
            if model.targets.isEmpty { Text("Switch on at least one drive.").font(.caption).foregroundStyle(.orange) }

            if model.busy {
                ProgressView(value: model.progress)
                Button("Cancel backup", role: .destructive) { Copier.cancelled = true }
                Text("\(Int(model.progress * 100))%").font(.title2.bold().monospacedDigit())
            }
            Text(model.status).font(.caption).lineLimit(5)
        }
        .padding(12).frame(width: 340)
    }
}
