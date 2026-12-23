import Foundation

/// What is being dragged, as plain text for the drag and drop system.
enum BlockDrag {
    case new(BlockType)
    case move(UUID)

    var text: String {
        switch self {
        case .new(let type): "new:\(type.rawValue)"
        case .move(let id): "move:\(id.uuidString)"
        }
    }

    init?(text: String) {
        let parts = text.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        if parts[0] == "new", let type = BlockType(rawValue: parts[1]) {
            self = .new(type)
        } else if parts[0] == "move", let id = UUID(uuidString: parts[1]) {
            self = .move(id)
        } else {
            return nil
        }
    }
}
