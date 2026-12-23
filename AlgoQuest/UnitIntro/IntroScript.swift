import CoreGraphics

/// What the stage acts out while Bolt talks.
enum IntroAct: Hashable {
    case hello, runBlocks, addWrite, order
    case declare, assign, reassign, input
    case question, truePath, falsePath
    case round, forLoop, whileLoop, repeatWrite
    case castle, together, openDoor
}

/// One thing the child drags. Points are on the stage canvas.
struct IntroDrag: Hashable {
    enum Item: Hashable {
        case block, value, bolt
    }

    let item: Item
    let home: CGPoint
    let target: CGPoint
    /// Spoken name of the accessibility action that does the drag.
    let actionName: String

    func accepts(_ point: CGPoint) -> Bool {
        abs(point.x - target.x) <= 55 && abs(point.y - target.y) <= 40
    }
}

struct IntroScene: Hashable {
    let act: IntroAct
    let text: String
    var drag: IntroDrag?
}

enum IntroScript {
    static let canvas = CGSize(width: 440, height: 220)

    static func scenes(for world: World) -> [IntroScene] {
        switch world {
        case .basics: [
            IntroScene(act: .castle, text: "The big star on Star Castle went dark. Help me light it!"),
            IntroScene(act: .hello, text: "Hi! I am Bolt. An algorithm is a list of steps."),
            IntroScene(act: .runBlocks, text: "We begin at Start. One block runs at a time. We stop at End."),
            IntroScene(act: .addWrite, text: "An Output block shows words. Drag it between Start and End.",
                       drag: IntroDrag(item: .block, home: CGPoint(x: 90, y: 100), target: CGPoint(x: 250, y: 100),
                                       actionName: "Put the Output block in place")),
            IntroScene(act: .order, text: "Order matters. The top block runs first.")
        ]
        case .variables: [
            IntroScene(act: .declare, text: "A variable is a box with a name. Declare makes the box."),
            IntroScene(act: .assign, text: "Assignment puts a value in the box. Drag the 5 into score.",
                       drag: IntroDrag(item: .value, home: CGPoint(x: 120, y: 90), target: CGPoint(x: 300, y: 130),
                                       actionName: "Put 5 in the box")),
            IntroScene(act: .reassign, text: "Now a 9 goes in. The old value is gone."),
            IntroScene(act: .input, text: "Input asks you for a value. The value goes into a box. In levels, the value is given.")
        ]
        case .decisions: [
            IntroScene(act: .question, text: "An If block asks a question. The answer is True or False."),
            IntroScene(act: .truePath, text: "Here score is 8. Is 8 more than 5? Drag me to the right path.",
                       drag: IntroDrag(item: .bolt, home: CGPoint(x: 220, y: 158), target: CGPoint(x: 370, y: 158),
                                       actionName: "Take the True path")),
            IntroScene(act: .falsePath, text: "Now score is 3. The answer is False. I take the False path.")
        ]
        case .loops: [
            IntroScene(act: .round, text: "A loop repeats steps. Watch me go round!"),
            IntroScene(act: .forLoop, text: "A For loop counts for you. It counts from 1 to 3."),
            IntroScene(act: .whileLoop, text: "A While loop checks a question. It repeats while the answer is True."),
            IntroScene(act: .repeatWrite, text: "Drag the Output block into the loop. It will run again and again.",
                       drag: IntroDrag(item: .block, home: CGPoint(x: 75, y: 60), target: CGPoint(x: 250, y: 105),
                                       actionName: "Put the Output block in the loop"))
        ]
        case .final: [
            IntroScene(act: .castle, text: "Look! Star Castle is ahead."),
            IntroScene(act: .together, text: "You know blocks, variables, decisions and loops. Now they work together."),
            IntroScene(act: .openDoor, text: "The door needs your algorithm. Drag it to the door.",
                       drag: IntroDrag(item: .block, home: CGPoint(x: 90, y: 100), target: CGPoint(x: 340, y: 150),
                                       actionName: "Give the algorithm to the door"))
        ]
        }
    }
}
