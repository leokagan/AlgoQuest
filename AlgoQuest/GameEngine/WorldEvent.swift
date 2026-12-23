/// What the platform world shows. Every event comes from the running algorithm.
enum WorldEvent: Equatable, Sendable {
    /// Back to the beginning, with one coin for each expected output.
    case reset(coins: Int)
    /// The robot says something, such as a new variable value.
    case say(String)
    /// The algorithm wrote the right output, so the robot jumps to the next coin.
    case collectCoin(Int)
    /// The answer of an If.
    case decide(Bool)
    /// A loop starts another round, counting from 1.
    case lap(Int)
    case loopDone
    /// A value arrived through an Input block.
    case receive(String)
    case fail
    case win
}
