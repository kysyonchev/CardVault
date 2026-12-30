import Foundation
import CryptoKit

/// Only ever reads the card. Never overwrites a file on a backup drive.
enum Copier {
    static let fm = FileManager.default

    static let media: Set<String> = ["jpg","jpeg","png","heic","tif","tiff","dng","cr2","cr3","nef","arw","raf","rw2","orf","mp4","mov","mxf","avi","braw","r3d","wav","mp3"]

    static var cancelled = false

    static func run(card: URL, roots: [URL], verify: Bool, mediaOnly: Bool,
                    update: (Double, String) -> Void) -> (message: String, ok: Bool, files: Int) {
        var skipped = 0
        var failures: [String] = []
        var files: [(URL, Int)] = []
        let walker = fm.enumerator(at: card, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: .skipsHiddenFiles) { url, _ in failures.append(url.lastPathComponent); return true }
        while let url = walker?.nextObject() as? URL {
            guard let v = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]) else {
                failures.append(url.lastPathComponent); continue }
            if v.isRegularFile == true {
                if mediaOnly && !media.contains(url.pathExtension.lowercased()) { skipped += 1 }
                else { files.append((url, v.fileSize ?? 0)) }
            }
        }
        if files.isEmpty { return ("⚠️ No matching files could be read from the card.", false, 0) }

        for root in roots {
            let need = files.reduce(0) { sum, f in
                let rel = f.0.pathComponents.dropFirst(card.pathComponents.count).joined(separator: "/")
                return fm.fileExists(atPath: root.appendingPathComponent(rel).path) ? sum : sum + f.1
            }
            var base = root
            while !fm.fileExists(atPath: base.path) && base.pathComponents.count > 1 { base.deleteLastPathComponent() }
            if let free = (try? base.resourceValues(forKeys: [.volumeAvailableCapacityKey]))?.volumeAvailableCapacity, free < need {
                return ("⚠️ Not enough space on \(base.pathComponents.dropFirst(2).first ?? "a drive"). Nothing was copied.", false, 0)
            }
        }
        let total = Double(max(1, files.reduce(0) { $0 + $1.1 } * roots.count))
        var done = 0
        let depth = card.pathComponents.count
        for (file, size) in files {
            if cancelled { break }
            let rel = file.pathComponents.dropFirst(depth).joined(separator: "/")
            for root in roots {
                update(Double(done) / total, rel)
                do { try copy(file, to: root.appendingPathComponent(rel), verify: verify) }
                catch is CancellationError { break }
                catch { failures.append("\(rel): \(error.localizedDescription)") }
                done += size
            }
        }
        if cancelled { return ("⚠️ Cancelled. The backup is incomplete, so do NOT format the card.", false, 0) }
        update(1, "")
        let note = skipped > 0 ? " \(skipped) non-media file(s) left on the card." : ""
        let message = failures.isEmpty
            ? "✅ \(files.count) files \(verify ? "verified" : "copied, not verified") on \(roots.count) drive(s)." + note
            : "⚠️ \(failures.count) problem(s). Do NOT format the card.\n" + failures.prefix(3).joined(separator: "\n")
        return (message, failures.isEmpty, files.count)
    }

    static func copy(_ source: URL, to wanted: URL, verify: Bool) throws {
        try fm.createDirectory(at: wanted.deletingLastPathComponent(), withIntermediateDirectories: true)
        var target = wanted
        var n = 1
        var sourceHash: SHA256.Digest?
        while fm.fileExists(atPath: target.path) {
            if sourceHash == nil { sourceHash = try hash(source) }
            if try hash(target) == sourceHash { return }   // already backed up
            n += 1
            let ext = wanted.pathExtension
            let stem = wanted.deletingPathExtension().lastPathComponent
            target = wanted.deletingLastPathComponent()
                .appendingPathComponent("\(stem)-\(n)" + (ext.isEmpty ? "" : ".\(ext)"))
        }
        let temp = target.deletingLastPathComponent().appendingPathComponent(UUID().uuidString + ".part")
        defer { try? fm.removeItem(at: temp) }
        guard fm.createFile(atPath: temp.path, contents: nil) else { throw CocoaError(.fileWriteUnknown) }
        let out = try FileHandle(forWritingTo: temp)
        _ = fcntl(out.fileDescriptor, F_NOCACHE, 1)
        let written = try hash(source) { try out.write(contentsOf: $0) }
        try out.synchronize()
        try out.close()
        if verify, try hash(temp) != written { throw CocoaError(.fileReadCorruptFile) }
        try fm.moveItem(at: temp, to: target)
        if let date = try fm.attributesOfItem(atPath: source.path)[.modificationDate] {
            try? fm.setAttributes([.modificationDate: date], ofItemAtPath: target.path)
        }
    }

    static func hash(_ url: URL, each: (Data) throws -> Void = { _ in }) throws -> SHA256.Digest {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        _ = fcntl(handle.fileDescriptor, F_NOCACHE, 1)
        var sha = SHA256()
        var more = true
        while more {
            if cancelled { throw CancellationError() }
            try autoreleasepool {
                guard let chunk = try handle.read(upToCount: 4 << 20), !chunk.isEmpty else { more = false; return }
                sha.update(data: chunk)
                try each(chunk)
            }
        }
        return sha.finalize()
    }
}
