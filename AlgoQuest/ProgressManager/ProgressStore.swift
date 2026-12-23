import Foundation
import Observation

/// Stars per level, kept only on this device.
@MainActor
@Observable
final class ProgressStore {
    private static let key = "levelStars"
    private(set) var stars: [Int: Int] = [:]
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Stored as "level:stars" pairs, such as "1:3,2:2".
        for pair in (defaults.string(forKey: Self.key) ?? "").split(separator: ",") {
            let numbers = pair.split(separator: ":").compactMap { Int($0) }
            if numbers.count == 2 { stars[numbers[0]] = min(max(numbers[1], 1), 3) }
        }
    }

    var hasFinishedGame: Bool {
        LevelCatalog.levels.allSatisfy { stars[$0.id] != nil }
    }

    /// The first unsolved level.
    var currentLevel: Level? {
        LevelCatalog.levels.first { stars[$0.id] == nil }
    }

    func isUnlocked(_ level: Level) -> Bool {
        level.id == 1 || stars[level.id] != nil || stars[level.id - 1] != nil
    }

    func record(stars count: Int, for level: Level) {
        guard count > stars[level.id, default: 0] else { return }
        stars[level.id] = count
        save()
    }

    func reset() {
        stars = [:]
        save()
    }

    private func save() {
        let text = stars.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ",")
        defaults.set(text, forKey: Self.key)
    }
}
