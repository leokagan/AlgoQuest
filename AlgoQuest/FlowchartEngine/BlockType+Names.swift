extension BlockType {
    /// The name shown in Flowgorithm.
    var title: String {
        switch self {
        case .start: "Start"
        case .end: "End"
        case .declare: "Declare"
        case .assignment: "Assignment"
        case .ifBlock: "If"
        case .forLoop: "For"
        case .whileLoop: "While"
        case .read: "Input"
        case .write: "Output"
        }
    }
}

extension FlowchartBlock {
    /// The text Flowgorithm writes inside the shape. Empty blocks show their name.
    var label: String {
        func filled(_ parts: String?...) -> Bool {
            parts.allSatisfy { !($0 ?? "").isEmpty }
        }
        switch type {
        case .declare where filled(variableName):
            return "\((dataType ?? .integer).rawValue.capitalized) \(variableName ?? "")"
        case .assignment where filled(variableName, expression):
            return "\(variableName ?? "") = \(expression ?? "")"
        case .read where filled(variableName):
            return "Input \(variableName ?? "")"
        case .write where filled(expression):
            return "Output \(expression ?? "")"
        case .ifBlock where filled(condition), .whileLoop where filled(condition):
            return condition ?? ""
        case .forLoop:
            guard let loop = forLoop, filled(loop.counter, loop.start, loop.end) else { return title }
            let text = "\(loop.counter) = \(loop.start) to \(loop.end)"
            return loop.step == "1" ? text : text + " step \(loop.step)"
        default:
            return title
        }
    }

    private var title: String { type.title }
}
