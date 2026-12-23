import Foundation

/// The worlds whose intro the child has finished or skipped.
struct SeenIntros {
    private static let key = "seenUnitIntros"
    var defaults = UserDefaults.standard

    func contains(_ world: World) -> Bool {
        stored.contains(world.rawValue)
    }

    func insert(_ world: World) {
        guard !contains(world) else { return }
        defaults.set(stored + [world.rawValue], forKey: Self.key)
    }

    func clear() {
        defaults.removeObject(forKey: Self.key)
    }

    private var stored: [Int] {
        defaults.array(forKey: Self.key) as? [Int] ?? []
    }
}
