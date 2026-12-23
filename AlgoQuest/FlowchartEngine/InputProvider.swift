/// Supplies answers for READ blocks.
protocol InputProvider {
    /// Returns what the player typed, or `nil` if there is no answer yet.
    mutating func nextInput(for variable: String, type: DataType) -> String?
}

/// Hands out prepared answers in order.
struct QueuedInputProvider: InputProvider {
    private var answers: ArraySlice<String>

    init(_ answers: [String] = []) {
        self.answers = answers[...]
    }

    mutating func nextInput(for variable: String, type: DataType) -> String? {
        answers.popFirst()
    }
}
