# Game Design Document - Solitaire

**Genre:** Solitaire card games | **Audience:** Casual gamers,
card-game fans | **Platforms:** Desktop and mobile

## Elevator Pitch

Windows used to ship with minesweeper, solitaire, and pinball without
any internet connectivity. The fact that all things are now connected
to the internet also means that all things can have ads served to them.
Even very simple apps are now free with ads. This app offers a way for
users to enjoy very basic card games without being subjected to these
ads.

These games are quick 5-10 minute sessions in most cases.

One app, a shelf of classic solitaire games: starting with Klondike -
the game most people simply call "Solitaire" - with Spider, TriPeaks,
and Golf to follow. Open the app and you're playing in seconds -
familiar rules, clean presentation, no friction.

## Vision

A solitaire collection where each game stands on its own but they feel
like family. Games should be easy to pick up cold and satisfying to
replay - a quiet, offline alternative to ad-funded card apps.

## Who It's For

- Casual players who want a quick card game without installing several
  apps.
- Solitaire regulars who expect correct rules, undo, and no ads.
- Players on low-end or offline hardware who still want a polished
  game.

## Core Pillars

- **One home for the family** - the app launches straight into a game;
  adding a new solitaire variant means adding its board, not a new
  app.
- **Correct rules, always** - every game follows its standard ruleset;
  undo and auto-complete mean bad luck is never the only reason you
  lose.
- **Casual-friendly** - local offline play, simple controls, short
  sessions.
- **Consistent look** - shared card art and theming across the titles
  so the collection feels cohesive.

## The Games

### Klondike Solitaire

The classic Klondike ruleset: stock and waste, seven tableau columns,
foundations from Ace up. Draw-1 or Draw-3, undo, auto-to-foundations,
and instant win/lose detection.

- **Mockup:** [`klondike/board_setup.drawio`](klondike/board_setup.drawio) - see also [`klondike/BOARD_SETUP.MD`](klondike/BOARD_SETUP.MD)

Future additions to the shelf - Spider Solitaire, TriPeaks, and Golf -
are implemented in the sibling `godot-tetris` repository and will be
ported here.

## Gameplay Loop

Launch the app -> a fresh deal is already on the table -> play a
session, undo when needed, win or restart -> deal again. Sessions are
self-contained; a seeded redeal lets a player replay or share an
interesting deal.

## Art Direction

Card art is the classic public-domain set, consistent across games.
The board chrome stays clean and minimal - the cards are the content,
the UI should get out of the way. A table-felt background keeps the
traditional look.

## Success Criteria

- A new player is dealt a game within seconds of launching.
- Rules are correct and forgiving (undo, auto-complete).
- The app runs fully offline on modest hardware.

## Out of Scope (for now)

Scoring or leaderboards beyond basic win/lose, cloud saves across
devices, achievements, online play of any kind, and additional
solitaire variants beyond the planned ports (FreeCell, Pyramid) -
natural candidates for future additions to the shelf.
