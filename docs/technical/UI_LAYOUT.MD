# Klondike UI layout

Structure and flow of the board UI (`klondike/board.tscn` +
`board.gd`), plus the seeded screenshots that show each state.
Review these together: the diagram says what should exist, the
screenshots show what actually rendered. See
`SCREENSHOT_CAPTURE.MD` for how the captures are produced and
`GHCR_VISUAL_IMAGE.MD` for why only the pinned image's output is a
valid baseline.

## Overlay and popup structure

Every overlay is a full-screen `ColorRect` dim containing a centered,
dark `PanelContainer` card. The settings panel wraps that card in a
`ScrollContainer` so grown touch fonts stay reachable on small
screens.

```mermaid
graph TD
    Board["Board (Control)"]
    Board --> VBox["VBox"]
    VBox --> TopBar["TopBar: Klondike / Moves / Stock"]
    VBox --> BoardArea["BoardArea"]
    BoardArea --> MenuColumn["MenuColumn:<br/>New game - Settings -<br/>Undo - Auto check"]
    BoardArea --> StockWaste["Stock + Waste"]
    BoardArea --> Foundations["Foundations x4"]
    BoardArea --> Tableau["Tableau x7"]

    Board --> SettingsPanel["SettingsPanel (dim overlay)"]
    SettingsPanel --> Scroll["Scroll (ScrollContainer)"]
    Scroll --> SettingsCard["Panel card"]
    SettingsCard --> SettingsVBox["VBox:<br/>Title - Drag toggle - Auto-reveal<br/>toggle - Card back - New game from<br/>seed - Exit - Debug - Autoplay -<br/>Force end game - Close"]
    SettingsVBox -->|"Card back"| CardBackPanel["CardBackPanel (dim overlay)"]
    CardBackPanel --> BackCard["Panel card"]
    BackCard --> BackVBox["VBox:<br/>Title - Grid 4xN TextureButton<br/>previews - Close"]

    SettingsVBox -->|"New game from seed"| SeedPanel["SeedPanel (dim overlay)"]
    SeedPanel --> SeedCard["Panel card"]
    SeedCard --> SeedVBox["VBox:<br/>Prompt - SeedInput - Deal / Cancel"]

    Board --> GameOver["GameOver (dim overlay)"]
    GameOver --> OverCard["Panel card"]
    OverCard --> OverVBox["VBox:<br/>You win! - New game"]
```

## Interaction flow

```mermaid
flowchart TD
    Deal["Deal (fixed seed in captures)"] --> Board2["Board"]
    Board2 -->|"Settings"| Settings["Settings panel"]
    Settings -->|"toggle row press"| Toggle["Flip setting<br/>(pressed banner = on)"]
    Settings -->|"Card back"| Picker["Preview popup"]
    Picker -->|"tap a back"| Apply["Apply + save + close"]
    Picker -->|"backdrop / Close"| Settings
    Settings -->|"New game from seed"| Seed["Seed popup"]
    Settings -->|"Close / backdrop"| Board2
    Board2 -->|"all cards auto-checkable"| AutoCheck["Auto check enabled"]
    AutoCheck -->|"press"| Win["You win! + New game"]
    Win -->|"New game"| Deal
```

## Seeded screenshots

One set per target, fixed `KLONDIKE_SCREENSHOT_SEED` (default 1).
The committed baselines live in `godot/solitaire_godot3/screenshots/`:
`klondike/` (desktop 1280x800), `phone/` (2400x1080 touch UI +
safe-area insets), `gamehat/` (480x320 Pi GAME HAT panel). Paths below
are relative to this file.

| State | Desktop | Phone | GAME HAT |
|---|---|---|---|
| New game | [01](../../godot/solitaire_godot3/screenshots/klondike/01-new-game.png) | [01](../../godot/solitaire_godot3/screenshots/phone/01-new-game.png) | [01](../../godot/solitaire_godot3/screenshots/gamehat/01-new-game.png) |
| Settings | [02](../../godot/solitaire_godot3/screenshots/klondike/02-settings.png) | [02](../../godot/solitaire_godot3/screenshots/phone/02-settings.png) | [02](../../godot/solitaire_godot3/screenshots/gamehat/02-settings.png) |
| Card-back picker | [03](../../godot/solitaire_godot3/screenshots/klondike/03-card-back.png) | [03](../../godot/solitaire_godot3/screenshots/phone/03-card-back.png) | [03](../../godot/solitaire_godot3/screenshots/gamehat/03-card-back.png) |
| Settings scrolled | [04](../../godot/solitaire_godot3/screenshots/klondike/04-settings-scrolled.png) | [04](../../godot/solitaire_godot3/screenshots/phone/04-settings-scrolled.png) | [04](../../godot/solitaire_godot3/screenshots/gamehat/04-settings-scrolled.png) |
| In progress | [05](../../godot/solitaire_godot3/screenshots/klondike/05-in-progress.png) | [05](../../godot/solitaire_godot3/screenshots/phone/05-in-progress.png) | [05](../../godot/solitaire_godot3/screenshots/gamehat/05-in-progress.png) |
| Auto check offered | [06](../../godot/solitaire_godot3/screenshots/klondike/06-auto-check.png) | [06](../../godot/solitaire_godot3/screenshots/phone/06-auto-check.png) | [06](../../godot/solitaire_godot3/screenshots/gamehat/06-auto-check.png) |
| Win cascade | [07](../../godot/solitaire_godot3/screenshots/klondike/07-win-bounce.png) | [07](../../godot/solitaire_godot3/screenshots/phone/07-win-bounce.png) | [07](../../godot/solitaire_godot3/screenshots/gamehat/07-win-bounce.png) |
| Game over | [08](../../godot/solitaire_godot3/screenshots/klondike/08-game-over.png) | [08](../../godot/solitaire_godot3/screenshots/phone/08-game-over.png) | [08](../../godot/solitaire_godot3/screenshots/gamehat/08-game-over.png) |

## Phone screenshots

The phone set inline - the reference device (Moto G Stylus 5G 2024,
2400x1080 with touch UI and safe-area insets) is where layout
problems show up first.

### 01 - New game

<img src="../../godot/solitaire_godot3/screenshots/phone/01-new-game.png" width="640" alt="New game">

### 02 - Settings

<img src="../../godot/solitaire_godot3/screenshots/phone/02-settings.png" width="640" alt="Settings">

### 03 - Card-back picker

<img src="../../godot/solitaire_godot3/screenshots/phone/03-card-back.png" width="640" alt="Card-back picker">

### 04 - Settings scrolled

<img src="../../godot/solitaire_godot3/screenshots/phone/04-settings-scrolled.png" width="640" alt="Settings scrolled to the bottom">

### 05 - In progress

<img src="../../godot/solitaire_godot3/screenshots/phone/05-in-progress.png" width="640" alt="In progress">

### 06 - Auto check offered

<img src="../../godot/solitaire_godot3/screenshots/phone/06-auto-check.png" width="640" alt="Auto check offered">

### 07 - Win cascade

<img src="../../godot/solitaire_godot3/screenshots/phone/07-win-bounce.png" width="640" alt="Win cascade">

### 08 - Game over

<img src="../../godot/solitaire_godot3/screenshots/phone/08-game-over.png" width="640" alt="Game over">
