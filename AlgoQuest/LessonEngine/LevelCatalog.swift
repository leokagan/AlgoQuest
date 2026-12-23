enum LevelCatalog {
    private static let variableTools: [BlockType] = [.declare, .assignment, .read, .write]

    /// In playing order. New levels get new ids; old ids must keep their level.
    static let levels: [Level] = [
        Level(
            id: 1, world: .basics, title: "Say Hello",
            lesson: "Hi! I'm Bolt. An algorithm runs from Start to End. An Output block makes me speak!",
            question: "Make me say Hello.",
            hints: [
                "Drag an Output block onto the arrow.",
                "Text needs quote marks around it.",
                "Write \"Hello\" in the Output block."
            ],
            tools: [.write],
            cases: [TestCase(outputs: ["Hello"])]
        ),
        Level(
            id: 2, world: .basics, title: "One, Two, Three",
            lesson: "I follow the arrows and run one block at a time. The order matters!",
            question: "Output 1, then 2, then 3.",
            hints: [
                "You need one Output block for each number.",
                "Numbers don't need quote marks.",
                "Stack three Output blocks: 1, 2 and 3."
            ],
            tools: [.write],
            cases: [TestCase(outputs: ["1", "2", "3"])]
        ),
        Level(
            id: 14, world: .basics, title: "Mixed-Up Morning",
            lesson: "Oh no, my blocks got mixed up! I run them from top to bottom. You can drag a block to a new place.",
            question: "Fix my morning. Output Wake up, then Eat, then Play.",
            hints: [
                "Press Step and watch which block runs first.",
                "One block is too high. Which thing must happen first?",
                "Drag the Wake up block above the Eat block."
            ],
            tools: [.write],
            starter: [
                .output("\"Eat\""),
                .output("\"Wake up\""),
                .output("\"Play\"")
            ],
            cases: [
                TestCase(outputs: ["Wake up", "Eat", "Play"])
            ]
        ),
        Level(
            id: 3, world: .basics, title: "Door Codes",
            lesson: "I can do math! Use + to add, - to subtract, * to multiply and / to divide.",
            question: "Output the answer to 5 + 3, then the answer to 6 * 4.",
            hints: [
                "Let me do the math: an Output block can hold a calculation.",
                "The first Output block is 5 + 3, with no quote marks.",
                "The second Output block is 6 * 4."
            ],
            tools: [.write],
            cases: [TestCase(outputs: ["8", "24"])]
        ),
        Level(
            id: 4, world: .variables, title: "The Coin Box",
            lesson: "A variable is a box with a name. Declare makes the box. Assignment puts a value inside.",
            question: "Declare an Integer called coins. Set it to 10, then output coins.",
            hints: [
                "You need three blocks: Declare, Assignment, Output.",
                "In the Assignment block, the variable is coins and the value is 10.",
                "Output coins without quote marks, or I'll just say the word."
            ],
            tools: [.declare, .assignment, .write], required: [.declare, .assignment],
            cases: [TestCase(outputs: ["10"])]
        ),
        Level(
            id: 5, world: .variables, title: "Double Jump",
            lesson: "An Input block asks for a value and keeps it in a variable. Declare the variable first!",
            question: "Input a number and output its double.",
            hints: [
                "Declare an Integer called n, then use Input n.",
                "Double means times 2.",
                "The blocks are: Declare n, Input n, Output n * 2."
            ],
            tools: variableTools, required: [.read],
            cases: [
                TestCase(inputs: ["4"], outputs: ["8"]),
                TestCase(inputs: ["15"], outputs: ["30"])
            ]
        ),
        Level(
            id: 15, world: .variables, title: "Name Badge",
            lesson: "A String variable holds text, like a name. The + sign can glue text together.",
            question: "Input a name. Output Hi, a space, and the name. For Mia, output Hi Mia",
            hints: [
                "You need a variable for the name. Which type holds text?",
                "Declare a String called name, then drag in an Input block.",
                "Output \"Hi \" + name. Keep the space inside the quotes."
            ],
            tools: variableTools, required: [.read],
            cases: [
                TestCase(inputs: ["Mia"], outputs: ["Hi Mia"]),
                TestCase(inputs: ["Leo"], outputs: ["Hi Leo"])
            ]
        ),
        Level(
            id: 6, world: .variables, title: "Garden Size",
            lesson: "You can use as many variables as you like. Good names make them easy to remember.",
            question: "Input the width and then the height of a garden. Output its area (width * height).",
            hints: [
                "You need two variables, so use two Declare blocks.",
                "Use two Input blocks: first width, then height.",
                "Finish with Output width * height."
            ],
            tools: variableTools, required: [.read],
            cases: [
                TestCase(inputs: ["6", "3"], outputs: ["18"]),
                TestCase(inputs: ["5", "10"], outputs: ["50"])
            ]
        ),
        Level(
            id: 7, world: .decisions, title: "The Bridge",
            lesson: "An If block asks a question. I go right when it's True and left when it's False.",
            question: "Input the coins. If there are 10 or more, output Open. If not, output Closed.",
            hints: [
                "Declare coins and input it before the If block.",
                "\"10 or more\" is written coins >= 10.",
                "Put Output \"Open\" under True and Output \"Closed\" under False."
            ],
            tools: variableTools + [.ifBlock], required: [.ifBlock],
            cases: [
                TestCase(inputs: ["12"], outputs: ["Open"]),
                TestCase(inputs: ["4"], outputs: ["Closed"]),
                TestCase(inputs: ["10"], outputs: ["Open"])
            ]
        ),
        Level(
            id: 8, world: .decisions, title: "The Bigger One",
            lesson: "Compare with > and <. Use == to check if two things are equal.",
            question: "Input two numbers. Output the bigger one.",
            hints: [
                "Declare a and b, then input both.",
                "Ask the question a > b.",
                "Under True output a. Under False output b."
            ],
            tools: variableTools + [.ifBlock], required: [.ifBlock],
            cases: [
                TestCase(inputs: ["7", "3"], outputs: ["7"]),
                TestCase(inputs: ["2", "9"], outputs: ["9"])
            ]
        ),
        Level(
            id: 9, world: .decisions, title: "Even or Odd",
            lesson: "The % sign gives the remainder. 7 % 2 is 1, because 7 is 2 + 2 + 2 and 1 is left.",
            question: "Input a number. Output Even if it is even, or Odd if it is odd.",
            hints: [
                "An even number has no remainder when you divide it by 2.",
                "Ask the question n % 2 == 0.",
                "Under True output \"Even\". Under False output \"Odd\"."
            ],
            tools: variableTools + [.ifBlock], required: [.ifBlock],
            cases: [
                TestCase(inputs: ["8"], outputs: ["Even"]),
                TestCase(inputs: ["5"], outputs: ["Odd"]),
                TestCase(inputs: ["3"], outputs: ["Odd"]),
                TestCase(inputs: ["12"], outputs: ["Even"])
            ]
        ),
        Level(
            id: 16, world: .decisions, title: "Free Ice Cream",
            lesson: "OR is True when at least one side is True. AND is True only when both sides are True.",
            question: "Fix my ice cream stand. Input an age. Under 6 or over 60 gets Free. Everyone else gets Pay.",
            hints: [
                "Run it. Can one age be under 6 and also over 60?",
                "Look at the word in the middle of the If question.",
                "Change AND to OR."
            ],
            tools: variableTools + [.ifBlock], required: [.ifBlock],
            starter: [
                .declare("age"),
                .input("age"),
                .when("age < 6 AND age > 60", [.output("\"Free\"")], [.output("\"Pay\"")])
            ],
            cases: [
                TestCase(inputs: ["4"], outputs: ["Free"]),
                TestCase(inputs: ["30"], outputs: ["Pay"]),
                TestCase(inputs: ["70"], outputs: ["Free"]),
                TestCase(inputs: ["6"], outputs: ["Pay"]),
                TestCase(inputs: ["60"], outputs: ["Pay"])
            ]
        ),
        Level(
            id: 17, world: .decisions, title: "Picnic Day",
            lesson: "One If can check two things. Join them with AND when both must be True.",
            question: "Input the weather, then your free hours. If it is sunny and you have 2 or more hours, output Picnic. If not, output Home.",
            hints: [
                "One input is text and one is a number. Pick each type.",
                "Declare a String weather and an Integer hours. Input weather first.",
                "Ask weather == \"sunny\" AND hours >= 2. Use small letters."
            ],
            tools: variableTools + [.ifBlock], required: [.ifBlock],
            cases: [
                TestCase(inputs: ["sunny", "3"], outputs: ["Picnic"]),
                TestCase(inputs: ["rainy", "5"], outputs: ["Home"]),
                TestCase(inputs: ["sunny", "1"], outputs: ["Home"]),
                TestCase(inputs: ["sunny", "2"], outputs: ["Picnic"])
            ]
        ),
        Level(
            id: 10, world: .loops, title: "Five Hops",
            lesson: "A For block counts for you. It repeats the blocks on its right side, once for each number.",
            question: "Use a For loop to output 1, 2, 3, 4, 5.",
            hints: [
                "You need just one Output block, inside the loop.",
                "Make the For block count with i from 1 to 5.",
                "Inside the loop, output i."
            ],
            tools: variableTools + [.forLoop], required: [.forLoop],
            cases: [TestCase(outputs: ["1", "2", "3", "4", "5"])]
        ),
        Level(
            id: 11, world: .loops, title: "Rocket Countdown",
            lesson: "A While block repeats as long as its question is True. Something inside must change, or it never stops!",
            question: "Use a While loop to output 3, 2, 1. Then output Go!",
            hints: [
                "Before the loop, declare n and set it to 3.",
                "Repeat while n > 0.",
                "In the loop, output n, then set n to n - 1. After the loop, output \"Go!\"."
            ],
            tools: variableTools + [.whileLoop], required: [.whileLoop],
            cases: [TestCase(outputs: ["3", "2", "1", "Go!"])]
        ),
        Level(
            id: 12, world: .loops, title: "Treasure Total",
            lesson: "A loop can build up an answer. Start a total at 0 and add to it each time.",
            question: "Input n. Output the total of all numbers from 1 to n. For 4, that is 1 + 2 + 3 + 4 = 10.",
            hints: [
                "Declare n and total. Use Input n. Set total to 0.",
                "Loop with i from 1 to n.",
                "In the loop, set total to total + i. After the loop, output total."
            ],
            tools: variableTools + [.forLoop, .whileLoop],
            cases: [
                TestCase(inputs: ["4"], outputs: ["10"]),
                TestCase(inputs: ["6"], outputs: ["21"])
            ]
        ),
        Level(
            id: 18, world: .loops, title: "Snack Shop",
            lesson: "A loop can ask for a new value each time. Add each one to a total.",
            question: "Finish my shop. It inputs 3 snack prices. Make it output their total.",
            hints: [
                "Press Step. What happens to each price?",
                "Each price must be added to total inside the loop.",
                "Under Input snack, drag an Assignment. Set total to total + snack."
            ],
            tools: variableTools + [.forLoop],
            starter: [
                .declare("snack"),
                .declare("total"),
                .set("total", "0"),
                .count("i", to: "3", [.input("snack")]),
                .output("total")
            ],
            cases: [
                TestCase(inputs: ["2", "5", "1"], outputs: ["8"]),
                TestCase(inputs: ["4", "4", "6"], outputs: ["14"])
            ]
        ),
        Level(
            id: 19, world: .loops, title: "Secret Door",
            lesson: "A While block is great when you don't know how many tries it takes.",
            question: "Input a word. While it is not open, output No and input a new word. After the loop, output Welcome",
            hints: [
                "Get the first word before the loop starts.",
                "Declare a String word. Repeat while word != \"open\". Use small letters.",
                "In the loop, output \"No\", then Input word again. Put \"Welcome\" after the loop."
            ],
            tools: variableTools + [.whileLoop], required: [.whileLoop],
            cases: [
                TestCase(inputs: ["cat", "open"], outputs: ["No", "Welcome"]),
                TestCase(inputs: ["sun", "hat", "open"], outputs: ["No", "No", "Welcome"]),
                TestCase(inputs: ["open"], outputs: ["Welcome"])
            ]
        ),
        Level(
            id: 20, world: .final, title: "The Broken Lock",
            lesson: "The castle lock is broken! Good coders test, find the bug, and fix it. There may be more than one.",
            question: "Fix my lock. Input n. Output the total of the even numbers from 1 to n. For 6, that is 2 + 4 + 6 = 12.",
            hints: [
                "Press Step and watch total. When does it go back to 0?",
                "Set total to 0 only once, before the loop. Then check the If question.",
                "Even numbers have i % 2 == 0."
            ],
            tools: variableTools + [.ifBlock, .forLoop],
            starter: [
                .declare("n"),
                .declare("total"),
                .input("n"),
                .count("i", to: "n", [.set("total", "0"), .when("i % 2 == 1", [.set("total", "total + i")], [])]),
                .output("total")
            ],
            cases: [
                TestCase(inputs: ["6"], outputs: ["12"]),
                TestCase(inputs: ["5"], outputs: ["6"]),
                TestCase(inputs: ["8"], outputs: ["20"])
            ]
        ),
        Level(
            id: 13, world: .final, title: "The Star Castle",
            lesson: "This is the last door! It needs everything you learned: Input, a loop and an If.",
            question: "Input n. Count from 1 to n. For even numbers output Jump, for odd numbers output Step.",
            hints: [
                "Declare and input n. Then add a For loop from 1 to n.",
                "Put an If block inside the loop: i % 2 == 0.",
                "Under True output \"Jump\". Under False output \"Step\"."
            ],
            tools: variableTools + [.ifBlock, .forLoop, .whileLoop], required: [.ifBlock],
            cases: [
                TestCase(inputs: ["4"], outputs: ["Step", "Jump", "Step", "Jump"]),
                TestCase(inputs: ["3"], outputs: ["Step", "Jump", "Step"]),
                TestCase(inputs: ["6"], outputs: ["Step", "Jump", "Step", "Jump", "Step", "Jump"])
            ]
        )
    ]

    /// The story told on the win screen, by the stable level id.
    static let winLines: [Int: String] = [
        1: "The gate bird heard you. It knows where the star went!",
        2: "You counted my steps. Off we go!",
        14: "My morning is right. I am ready to travel!",
        3: "The door opens! You found the first star piece.",
        4: "Ten coins, safe in the box. They will help us.",
        5: "Double jump! We cross the valley.",
        15: "Now the valley knows our names.",
        6: "The farmer loves the garden. You get star piece two!",
        7: "The bridge is down. The desert is waiting!",
        8: "You picked the bigger one. We go that way!",
        9: "Even or odd, you can tell. The sand gate opens.",
        16: "Happy ice cream seller! They point the way.",
        17: "What a picnic! Under the basket is star piece three.",
        10: "Five hops over the lagoon!",
        11: "Lift off! We fly over the water.",
        12: "The treasure is counted. The fish cheer!",
        18: "The shop is fixed. The shopkeeper lends us a boat.",
        19: "Welcome! Behind the door is star piece four.",
        20: "The lock clicks open. One door left!",
        13: "The star shines again! You did it!"
    ]

    /// The last level of each world before the castle gives a piece of the star.
    static var starPieceLevels: [Level] {
        World.allCases.filter { $0 != .final }.compactMap { levels(in: $0).last }
    }

    static func levels(in world: World) -> [Level] {
        levels.filter { $0.world == world }
    }

    static func next(after level: Level) -> Level? {
        levels.drop { $0.id != level.id }.dropFirst().first
    }
}

extension Level {
    /// The number shown to the player: the place in the playing order.
    var number: Int {
        (LevelCatalog.levels.firstIndex { $0.id == id } ?? 0) + 1
    }
}

/// Short names for writing starter flowcharts.
extension FlowNode {
    static func declare(_ name: String) -> FlowNode {
        // Every starter variable is a number.
        FlowNode(block: FlowchartBlock(type: .declare, variableName: name, dataType: .integer))
    }
    static func set(_ name: String, _ value: String) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .assignment, variableName: name, expression: value))
    }
    static func input(_ name: String) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .read, variableName: name))
    }
    static func output(_ value: String) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .write, expression: value))
    }
    static func when(_ condition: String, _ yes: [FlowNode], _ no: [FlowNode]) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .ifBlock, condition: condition), inner: yes, otherwise: no)
    }
    static func count(_ name: String, to end: String, _ body: [FlowNode]) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .forLoop, forLoop: ForLoopSettings(counter: name, start: "1", end: end)), inner: body)
    }
}
