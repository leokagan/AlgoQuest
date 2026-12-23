import Foundation
import Observation

/// Stars per level, kept only on this device.
@MainActor
@Observable
final class ProgressStore {
    private static let key = "levelStars"
    private static let reachedKey = "reachedLevels"
    private(set) var stars: [Int: Int] = [:]
    /// Levels a player had already opened before new levels were added between them.
    private var reached: Set<Int> = []
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Stored as "level:stars" pairs, such as "1:3,2:2".
        for pair in (defaults.string(forKey: Self.key) ?? "").split(separator: ",") {
            let numbers = pair.split(separator: ":").compactMap { Int($0) }
            if numbers.count == 2 { stars[numbers[0]] = min(max(numbers[1], 1), 3) }
        }
        if let saved = defaults.string(forKey: Self.reachedKey) {
            reached = Set(saved.split(separator: ",").compactMap { Int($0) })
        } else {
            // Saved by the first version: levels 1...13, each one opened the next.
            reached = Set(stars.keys.filter { (1..<13).contains($0) }.map { $0 + 1 })
            save()
        }
    }

    /// The castle is the last level. Players who won it before keep their ending.
    var hasFinishedGame: Bool {
        LevelCatalog.levels.last.map { stars[$0.id] != nil } ?? false
    }

    /// Pieces of the star found so far, worked out from the saved stars.
    var starPieces: Int {
        LevelCatalog.starPieceLevels.filter { stars[$0.id] != nil }.count
    }

    /// The first unsolved level.
    var currentLevel: Level? {
        LevelCatalog.levels.first { stars[$0.id] == nil }
    }

    func isUnlocked(_ level: Level) -> Bool {
        let levels = LevelCatalog.levels
        guard let index = levels.firstIndex(where: { $0.id == level.id }) else { return false }
        return index == 0 || reached.contains(level.id) || stars[levels[index - 1].id] != nil
            // Nothing before a solved level is ever locked.
            || levels[index...].contains { stars[$0.id] != nil }
    }

    func record(stars count: Int, for level: Level) {
        guard count > stars[level.id, default: 0] else { return }
        stars[level.id] = count
        save()
    }

    func reset() {
        stars = [:]
        reached = []
        save()
    }

    private func save() {
        let text = stars.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ",")
        defaults.set(text, forKey: Self.key)
        defaults.set(reached.sorted().map(String.init).joined(separator: ","), forKey: Self.reachedKey)
    }
}
