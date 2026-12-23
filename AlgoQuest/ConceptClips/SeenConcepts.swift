import Foundation

/// The concepts whose clip has already been offered.
struct SeenConcepts {
    private static let key = "seenConceptClips"
    var defaults = UserDefaults.standard

    func contains(_ concept: Concept) -> Bool {
        stored.contains(concept.rawValue)
    }

    func insert(_ concept: Concept) {
        guard !contains(concept) else { return }
        defaults.set(stored + [concept.rawValue], forKey: Self.key)
    }

    func clear() {
        defaults.removeObject(forKey: Self.key)
    }

    private var stored: [String] {
        defaults.stringArray(forKey: Self.key) ?? []
    }
}
