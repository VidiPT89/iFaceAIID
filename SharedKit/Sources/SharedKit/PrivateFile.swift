import Foundation

/// A small file only this app reads: left out of iCloud and Time Machine
/// backups and, on iPhone, encrypted while the device is locked.
///
/// Face data used to live in `UserDefaults`, which is part of the device
/// backup, so it could end up on Apple's servers or on another device
/// despite the app saying it stays on this one.
struct PrivateFile {
    let url: URL

    init(name: String, directory: URL = PrivateFile.defaultDirectory) {
        url = directory.appendingPathComponent(name)
    }

    private static var defaultDirectory: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent(Bundle.main.bundleIdentifier ?? "dev.ividi.faceaiid", isDirectory: true)
    }

    /// Nil when there is no file yet; throws when there is one that can't be
    /// read right now (an iPhone still locked). Callers must not take the
    /// second for an empty file, or their next save would wipe it.
    func read() throws -> Data? {
        do {
            return try Data(contentsOf: url)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    /// The stored value, nil when there is none. A file that reads but makes
    /// no sense is kept under another name rather than overwritten.
    func load<Value: Decodable>(_ type: Value.Type) throws -> Value? {
        guard let data = try read() else { return nil }
        if let value = try? JSONDecoder().decode(type, from: data) { return value }
        let aside = url.appendingPathExtension("damaged-\(UUID().uuidString)")
        try FileManager.default.moveItem(at: url, to: aside)
        print("[FaceAIID] \(url.lastPathComponent) is damaged; kept as \(aside.lastPathComponent)")
        return nil
    }

    @discardableResult
    func write(_ data: Data) -> Bool {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            #if os(iOS)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            #else
            try data.write(to: url, options: .atomic)
            #endif
            // An atomic write replaces the file, so this is needed every time.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var file = url
            try file.setResourceValues(values)
            return true
        } catch {
            print("[FaceAIID] could not save \(url.lastPathComponent): \(error)")
            return false
        }
    }
}

/// "Ana", "ana" and " Ana " are the same name.
func nameKey(_ name: String) -> String {
    name.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping.lowercased()
}
