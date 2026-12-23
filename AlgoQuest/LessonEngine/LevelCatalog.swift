enum LevelCatalog {
    private static let variableTools: [BlockType] = [.declare, .assignment, .read, .write]

    static let levels: [Level] = [
        Level(
            id: 1, world: .basics, title: "Say Hello",
            lesson: "Hi! I'm Bolt. An algorithm runs from Start to End. An Output block makes me speak!",
            question: "Make me say Hello.",
            hints: [
                "Tap Output in the toolbox, then tap the + on the arrow.",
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
                TestCase(inputs: ["5"], outputs: ["Odd"])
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
                "In the loop, output n, then assign n = n - 1. After the loop, output \"Go!\"."
            ],
            tools: variableTools + [.whileLoop], required: [.whileLoop],
            cases: [TestCase(outputs: ["3", "2", "1", "Go!"])]
        ),
        Level(
            id: 12, world: .loops, title: "Treasure Total",
            lesson: "A loop can build up an answer. Start a total at 0 and add to it each time.",
            question: "Input n. Output the total of all numbers from 1 to n. For 4, that is 1 + 2 + 3 + 4 = 10.",
            hints: [
                "Declare n and total. Set total to 0.",
                "Loop with i from 1 to n.",
                "In the loop, assign total = total + i. After the loop, output total."
            ],
            tools: variableTools + [.forLoop, .whileLoop],
            cases: [
                TestCase(inputs: ["4"], outputs: ["10"]),
                TestCase(inputs: ["6"], outputs: ["21"])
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
                TestCase(inputs: ["3"], outputs: ["Step", "Jump", "Step"])
            ]
        )
    ]

    static func levels(in world: World) -> [Level] {
        levels.filter { $0.world == world }
    }

    static func next(after level: Level) -> Level? {
        levels.first { $0.id == level.id + 1 }
    }
}
