#if DEBUG
import Foundation

/// Lets the UI tests start from a known state. Does nothing without the `-uitest` argument.
@MainActor
enum TestLaunch {
    static func apply(arguments: [String] = ProcessInfo.processInfo.arguments, defaults: UserDefaults = .standard) {
        guard arguments.contains("-uitest") else { return }
        for key in ["levelStars", "reachedLevels", "seenUnitIntros", "seenConceptClips"] {
            defaults.removeObject(forKey: key)
        }
        defaults.set(false, forKey: RobotVoice.enabledKey)
        defaults.set(false, forKey: MusicPlayer.enabledKey)

        // "-solved N": the first N levels already have three stars.
        if let flag = arguments.firstIndex(of: "-solved"), arguments.indices.contains(flag + 1),
           let count = Int(arguments[flag + 1]) {
            let stars = LevelCatalog.levels.prefix(count).map { "\($0.id):3" }.joined(separator: ",")
            defaults.set(stars, forKey: "levelStars")
            defaults.set("", forKey: "reachedLevels")
        }
        if arguments.contains("-skip-intros") {
            defaults.set(World.allCases.map(\.rawValue), forKey: "seenUnitIntros")
            defaults.set(Concept.allCases.map(\.rawValue), forKey: "seenConceptClips")
        }
    }
}
#endif
