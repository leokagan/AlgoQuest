enum AppRoute: Hashable {
    case map
    case level(Level)
    /// A replay of a world's intro.
    case intro(World)
    case ending
}
