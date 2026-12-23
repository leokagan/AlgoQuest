# ALGO QUEST

A pixel-art adventure for iPhone and iPad that teaches children aged 7-12 how algorithms work. Players build real flowcharts by dragging blocks, and Bolt the robot runs them in a platform world.

*Türkçe özet aşağıda.*

| Adventure map | Building an algorithm |
|---|---|
| ![The adventure map with levels along a road](docs/images/map.png) | ![A flowchart with Start, Output "Hello" and End above the game world](docs/images/play.png) |
| **Animated introductions** | **A solved level** |
| ![Dragging an Output block between Start and End](docs/images/intro.png) | ![Great job screen with three stars](docs/images/win.png) |

## Features

- 20 levels in 5 worlds: output and order, variables, decisions, loops, and a final challenge
- Three kinds of tasks: build an algorithm, fix a broken one, finish an incomplete one
- Drag-and-drop flowchart editor with undo, zoom and step-by-step running
- A real interpreter with integers, reals, strings, booleans and protection against endless loops
- Animated unit introductions and short topic animations that can be replayed with "Show me"
- A story: help Bolt collect the star pieces and light the big star again
- Natural recorded voice and original 8-bit music, each with its own switch
- Works offline. Progress stays on the device. No ads, no accounts, no tracking

## Requirements

- iOS or iPadOS 17 or later, landscape
- Xcode with support for iOS 17 or later

## Run it

1. Open `AlgoQuest.xcodeproj` in Xcode.
2. Choose an iPhone or iPad.
3. Press Run. There are no packages to install.

## Tests

Run the `AlgoQuest` scheme's tests in Xcode, or a single target:

```sh
xcodebuild test -project AlgoQuest.xcodeproj -scheme AlgoQuest \
  -destination 'platform=iOS Simulator,name=<your simulator>' \
  -only-testing:AlgoQuestTests
```

`AlgoQuestTests` covers the interpreter, the editor and every level. `AlgoQuestUITests` plays the game with real drags and takes several minutes.

## Project structure

| Folder | Contents |
|---|---|
| `AlgoQuest/ExpressionParser` | Expressions, operators and values |
| `AlgoQuest/FlowchartEngine` | Flowchart model and interpreter |
| `AlgoQuest/FlowchartEditor` | Drag-and-drop editor |
| `AlgoQuest/LessonEngine` | Levels, answer checking and the map |
| `AlgoQuest/GameEngine`, `GameWorlds` | Play screen and the SpriteKit world |
| `AlgoQuest/UnitIntro`, `ConceptClips` | Animated explanations |
| `AlgoQuest/AudioManager` | Voice and music |
| `tools/voice`, `tools/music` | Scripts that generate the audio files |

After changing any text that Bolt says, run the `VoiceTests`. They update `tools/voice/lines.txt`; then run `tools/voice/generate.py` to record the missing lines.

## Credits

- Bolt's voice was generated with [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0). The model is not part of the app.
- The music and the pixel art are original and made in code.
- The flowchart style is inspired by Flowgorithm. This project is not affiliated with or endorsed by Flowgorithm.

## Türkçe özet

ALGO QUEST, 7-12 yaş arası çocuklara algoritma mantığını öğreten bir iPhone ve iPad oyunudur. Çocuk, blokları sürükleyerek gerçek akış şemaları kurar; robot Bolt da bu algoritmayı oyun dünyasında çalıştırır. Oyunda 5 dünya ve 20 bölüm vardır, oyun dili İngilizcedir ve internet gerekmez.

Çalıştırmak için `AlgoQuest.xcodeproj` dosyasını Xcode'da açın, bir cihaz seçin ve Run'a basın.
