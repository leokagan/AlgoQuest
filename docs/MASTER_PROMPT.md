# MASTER PROMPT — Flowgorithm Platform Adventure

## 1. PROJECT VISION

Create a colorful, child-friendly educational algorithm game inspired by classic side-scrolling platform adventure games.

The game teaches children aged 7–12 how to create algorithms using real Flowgorithm-style flowchart symbols and logic.

The experience combines:
- A platform adventure game.
- A visual Flowgorithm editor.
- Short educational explanations.
- Interactive algorithm challenges.
- A friendly robot teacher.

The complete core game should be finishable in approximately 30–40 minutes.

Do not turn this into a large, endless educational platform. Focus on a polished, short, complete experience.

## 2. VISUAL THEME

Use a colorful 2D platform adventure aesthetic inspired by classic games such as Mario.

Important copyright requirement:
- Do not use Mario characters, names, sprites, music, logos, levels, or copyrighted assets.
- Create original characters, environments, animations, and sound effects.
- Use the familiar colorful platform adventure atmosphere without copying protected content.

The world should include:
- Grass platforms.
- Floating platforms.
- Coins and stars.
- Pipes or original fantasy transport objects.
- Obstacles.
- Doors and keys.
- Colorful environments.
- A friendly robot protagonist.

The robot is the main character and the educational guide.

## 3. MAIN GAME SCREEN

The primary challenge screen should have three main areas.

### TOP AREA — QUESTION AND ROBOT TEACHER

At the top of the screen:
- Display the current challenge.
- Display a short explanation of the concept.
- Show the robot teacher.
- The robot should explain the concept in simple, age-appropriate language.
- Explanations should be short and interactive.
- The robot can provide hints when the player gets stuck.

Example:

Question:
"Robotun kapıyı açması için 5 ve 3 sayılarını toplaması gerekiyor. Algoritmayı oluştur!"

Robot:
"Önce sayıları değişkenlere kaydedelim. Sonra toplama işlemini yapıp sonucu ekrana yazdıralım!"

The robot should not reveal the full answer immediately.

### LEFT AREA — FLOWGORITHM BLOCK TOOLBOX

Display the original Flowgorithm-style flowchart symbols in a toolbox.

Use standard flowchart symbols and their correct meanings.

Blocks include:
- Start
- End
- Declare
- Assignment
- Input
- Output
- If
- While
- For
- Do
- Call
- Function
- Return

The player should be able to drag blocks from the toolbox into the algorithm workspace.

Use recognizable Flowgorithm symbol shapes:
- Start / End: rounded terminator.
- Assignment / Declare: rectangle.
- Input / Output: parallelogram.
- If: diamond.
- Loops: appropriate control-flow structures with clear return paths.
- Function: clearly identifiable function structure.

Do not replace these symbols with generic colorful programming blocks.

### RIGHT AREA — USER FLOWCHART WORKSPACE

The player creates the algorithm independently in this area.

Requirements:
- Drag blocks from the left toolbox.
- Place blocks in the workspace.
- Connect blocks in the correct order.
- Configure each block.
- Edit variable names and expressions.
- Create True and False branches.
- Create loops.
- Delete and reposition blocks.
- Undo and redo.
- Zoom and pan.
- Run and test the algorithm.

The workspace must display actual flowchart structures and directional connections.

The algorithm created by the player must be executed by the real interpreter.

### BOTTOM AREA — GAME WORLD

Display the platform adventure environment.

The robot should move through the world according to the algorithm created by the player.

Examples:
- Correct addition opens a door.
- Correct condition activates a bridge.
- A loop makes the robot repeat a movement.
- A successful algorithm collects a star.
- A wrong algorithm produces understandable feedback.

The game world must respond to actual algorithm execution events.

## 4. ROBOT TEACHER

Create an original friendly robot character.

The robot teaches each concept before or during the challenge.

Teaching principles:
- Use short sentences.
- Use simple Turkish.
- Explain one concept at a time.
- Give examples.
- Offer hints instead of immediately revealing answers.
- Celebrate successful attempts.
- Explain mistakes without making the child feel unsuccessful.

The robot should teach:
- Addition and subtraction.
- Multiplication and division.
- Variables.
- Assignment.
- Input and Output.
- If / Else.
- While.
- For.
- Do While.
- Basic functions.

Educational explanations must be brief so that the player spends most of the time interacting with the game.

## 5. FLOWGORITHM FEATURES

Use real Flowgorithm-style flowchart logic.

Support:
- Start and End.
- Declare.
- Assignment.
- Input.
- Output.
- If / Else.
- While.
- For.
- Do While.
- Function.
- Call.
- Return.
- Variables.
- Integer.
- Real.
- String.
- Boolean.
- Arithmetic operators.
- Comparison operators.
- Logical operators.
- Expressions.

Implement a safe custom interpreter.

Do not execute arbitrary Swift code or user-provided source code.

The editor, flowchart model, interpreter, and game simulation must be separate architectural modules.

## 6. GAME STRUCTURE — 30 TO 40 MINUTES

Design a short, complete educational adventure.

Suggested structure:

World 1 — Algorithm Basics:
- Start and End.
- Sequential instructions.
- Simple addition and subtraction.

World 2 — Variables:
- Declare.
- Assignment.
- Input and Output.
- Multiplication and division.

World 3 — Decisions:
- If.
- If / Else.
- Comparison operators.
- Logical operators.

World 4 — Loops:
- While.
- For.
- Do While.

Final World — Algorithm Challenge:
- Combine multiple concepts.
- Solve a larger algorithm puzzle.
- Complete the adventure.

Target total playtime: approximately 30–40 minutes.

Do not add unnecessary levels, excessive tutorials, repetitive missions, or endless progression systems.

The game should have a clear beginning, middle, and ending.

## 7. DIFFICULTY AND LEARNING

Target age: 7–12.

Start with very simple tasks and gradually increase difficulty.

Each level should contain:
1. A short robot explanation.
2. A clear question.
3. An algorithm-building challenge.
4. An execution attempt.
5. Feedback.
6. A small reward.

The player should learn by constructing algorithms rather than simply selecting multiple-choice answers.

## 8. TECHNICAL REQUIREMENTS

Technology:
- Swift.
- SwiftUI.
- SpriteKit.
- XCTest.

SwiftUI:
- Menus.
- Flowchart editor.
- Toolbox.
- Challenge interface.
- Robot dialogue.

SpriteKit:
- Platform game world.
- Robot movement.
- Animations.
- Environment interactions.

Interpreter:
- Independent Swift module.
- Executes flowcharts.
- Produces execution events.
- Supports step-by-step execution.
- Includes infinite-loop protection.

## 9. DEVICE AND RESPONSIVE DESIGN

Support iPhone and iPad.

On larger screens:
- Toolbox on the left.
- Flowchart workspace on the right.
- Question and robot teacher at the top.
- Game world below.

On smaller screens:
- Adapt the layout intelligently.
- Allow the toolbox and workspace to switch between panels or use a compact layout.
- Do not force an unreadable desktop-style interface onto an iPhone.
- Keep editing controls accessible.

Prioritize iPad for the full editor experience.

## 10. PRODUCT PRIORITIES

Priority order:
1. Correct Flowgorithm behavior.
2. Easy-to-use flowchart editor.
3. Clear educational explanations.
4. Enjoyable platform game.
5. Smooth animations.
6. Polished visual design.

Do not sacrifice algorithm correctness for visual effects.

## 11. DEVELOPMENT RULES

- Inspect the existing project before changing files.
- Preserve existing working code.
- Follow CLAUDE.md.
- Follow the approved development plan.
- Implement features incrementally.
- Build and test after each major phase.
- Avoid unnecessary dependencies.
- Keep architecture simple and maintainable.
- Do not create features outside the defined scope without approval.

## 12. DEFINITION OF DONE

The project is complete when:
- A child can start and finish the game in approximately 30–40 minutes.
- The player can create actual Flowgorithm-style algorithms.
- The interpreter correctly executes supported flowchart structures.
- The robot teaches each topic in short explanations.
- The platform world reacts to algorithm execution.
- The game works on iPhone and iPad.
- Core functionality is covered by automated tests.
- The complete adventure has a satisfying ending.