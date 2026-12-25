import Foundation
import SwiftData
internal import UniformTypeIdentifiers

@MainActor
final class StorageController {
    static let shared = StorageController()

    let container: ModelContainer

    private init() {
        let schema = Schema([JournalRecord.self, CheckinRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            Self.removePersistentStoreFiles()
            do {
                container = try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                fatalError("Failed to initialize SwiftData container after reset: \(error)")
            }
        }
    }

    private static func removePersistentStoreFiles() {
        let fm = FileManager.default
        let urls = [
            storeURL(withExtension: "sqlite"),
            storeURL(withExtension: "sqlite-shm"),
            storeURL(withExtension: "sqlite-wal")
        ]

        for url in urls where fm.fileExists(atPath: url.path) {
            try? fm.removeItem(at: url)
        }
    }

    private static func storeURL(withExtension ext: String) -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent("default", conformingTo: .fileURL).appendingPathExtension(ext)
    }
}
