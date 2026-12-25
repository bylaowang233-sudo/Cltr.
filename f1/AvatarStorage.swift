import Foundation
import UIKit

final class AvatarStorage {
    static let shared = AvatarStorage()

    private init() {}

    private var avatarURL: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("user-avatar.jpg")
    }

    func save(imageData: Data) {
        try? imageData.write(to: avatarURL, options: [.atomic])
    }

    func load() -> Data? {
        try? Data(contentsOf: avatarURL)
    }
}
