/// The clip for each concept. Every example differs from the level questions.
/// Sentences are fixed text, so voice clips can be recorded for them.
extension ConceptClip {
    static func clip(for concept: Concept) -> ConceptClip {
        switch concept {
        case .output:
            ConceptClip(concept, "Output", [.output("\"Meow\""), .output("\"Woof\"")], outputs: ["Meow", "Woof"], sentences: [
                "We begin at Start.", "Output shows Meow.", "Output shows Woof.", "We stop at End."
            ])
        case .order:
            ConceptClip(concept, "Order", [.output("\"Socks\""), .output("\"Shoes\"")], outputs: ["Socks", "Shoes"], sentences: [
                "Blocks run from top to bottom.", "Socks come first.", "Shoes come next.", "The order matters."
            ])
        case .math:
            ConceptClip(concept, "Math", [.output("7 + 2"), .output("\"7 + 2\"")], outputs: ["9", "7 + 2"], sentences: [
                "We begin at Start.", "Output can do math.", "Quotes show the text itself.", "Two blocks, two results."
            ])
        case .variable:
            ConceptClip(concept, "Variables", [.declare("gems"), .set("gems", "4"), .output("gems")], outputs: ["4"], sentences: [
                nil, "Declare makes a box called gems.", "Assignment puts 4 in the box.", "Output shows what is inside.", nil
            ])
        case .input:
            ConceptClip(concept, "Input", [.declare("pets"), .input("pets"), .output("pets")], inputs: ["3"], outputs: ["3"], sentences: [
                nil, "Declare makes a box called pets.", "Input gets 3 from you.", "Output shows your number.", nil
            ])
        case .ifPath:
            ConceptClip(concept, "If", [
                .declare("heat"), .set("heat", "30"),
                .when("heat > 20", [.output("\"Hot\"")], [.output("\"Cold\"")])
            ], outputs: ["Hot"], sentences: [
                nil, nil, "Here heat is 30.", "If asks a question. It is True.", "So we take the True path.", "Only one path runs."
            ])
        case .compare:
            ConceptClip(concept, "Comparing", [.output("8 > 3"), .output("2 == 5"), .output("4 >= 4")], outputs: ["true", "false", "true"], sentences: [
                nil, "8 is bigger than 3.", "2 is not equal to 5.", "4 is at least 4.", nil
            ])
        case .andOr:
            ConceptClip(concept, "AND and OR", [.output("5 > 1 AND 5 > 9"), .output("5 > 1 OR 5 > 9")], outputs: ["false", "true"], sentences: [
                "One part is true, one is false.", "AND needs both parts true.", "OR needs just one part true.", nil
            ])
        case .forLoop:
            ConceptClip(concept, "For", [.count("k", to: "2", [.output("\"Beep\"")])], outputs: ["Beep", "Beep"], sentences: [
                nil, "For sets k to 1.", "Output runs inside the loop.", "Now k is 2.", "Output runs again.",
                "k passed 2. The loop stops.", nil
            ])
        case .whileLoop:
            ConceptClip(concept, "While", [
                .declare("fuel"), .set("fuel", "2"),
                FlowNode(block: FlowchartBlock(type: .whileLoop, condition: "fuel > 0"), inner: [.set("fuel", "fuel - 1")])
            ], outputs: [], sentences: [
                nil, nil, "We have 2 fuel.", "While asks. It is True.", "Use one fuel.", "Still True.",
                "Use one more.", "Now False. The loop stops.", nil
            ])
        case .total:
            ConceptClip(concept, "Building a total", [
                .declare("sum"), .count("k", to: "2", [.set("sum", "sum + 5")]), .output("sum")
            ], outputs: ["10"], sentences: [
                nil, "The box sum starts at 0.", nil, "Add 5. Now sum is 5.", nil, "Add 5 again. Now sum is 10.",
                nil, "Output shows the total.", nil
            ])
        }
    }
}
