# One-Minute Detective

**[Play it in your browser](https://harry0052.github.io/one-minute-detective/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original deduction game for phones, built with **Godot 4.7** and GDScript.

Every crime takes exactly one minute. You can be in only one room at a time,
and you only see what happens where you stand. So you watch, rewind, stand
somewhere else, and watch again. Everything you have seen and found is kept.
When you can say **who** did it, **which clue** proves it and **the moment**
it happened, you accuse. Then a freeze-frame shows the move you overlooked
the first time.

There are six authored cases: a museum, a baking contest, a railway station,
a theatre, a library and a post office. Solving them earns three investigation
tools and fills the bureau's case board.

Portrait only, and fully offline. There are no accounts, ads, analytics or purchases.

| Every crime takes a minute | The Moonstone | Watch who goes where | Rewind and watch again | Every clue kept | Who, which clue, when | Case closed | Lights Out | The case board |
|---|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_every_crime_takes_a_minute.png) | ![](store/screenshots/02_the_moonstone.png) | ![](store/screenshots/03_watch_who_goes_where.png) | ![](store/screenshots/04_rewind_and_watch_again.png) | ![](store/screenshots/05_every_clue_kept.png) | ![](store/screenshots/06_who_which_clue_when.png) | ![](store/screenshots/07_case_closed.png) | ![](store/screenshots/08_lights_out.png) | ![](store/screenshots/09_the_case_board.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the minute's rules:
    - rewinding restores every suspect and object exactly;
    - the minute plays in the same order at any frame rate;
    - inspecting stops time and never skips an event;
    - of every possible accusation, only the solution solves;
    - a case left mid-minute comes back exactly;
    - hints never name the culprit;
    - save repair;
    - random play.
  - A content report covering every case. For each, it checks that:
    - no single room is enough to solve it;
    - only the exact answer solves it;
    - a player who only follows hints still gets there.
  - An automated play-through that solves all six cases through the real accusation dialog, with real touch input, at four screen sizes, with larger text, and on a simulated notched phone. On every screen it checks that no text is smaller than 13 px, that all text has enough contrast, and that every suspect has a shape as well as a colour.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - Play on a physical phone.
  - Whether the cases are satisfying to real players.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **Play and pause.** The big button runs the minute and stands it still. The clock at the top counts 0:00 to 1:00.
- **Move between rooms.** Tap a dark room to walk there. Walking takes a moment, and you see nothing on the way.
  - Everyone is a pawn with their own colour **and** shape (circle, square or triangle) and their initial.
- **Watch.** When something happens in your room, a bubble with its kind appears and the moment is written down:
  - an eye means something seen;
  - a speech bubble means something heard;
  - footprints mean someone moved.
- **Inspect.** Tap an object that has a magnifier badge to look closely, playing or paused. Time never moves while you look. Objects change during the minute, so *when* you look matters.
- **Rewind.** Rewind goes back to 0:00. Everyone returns to where they started, and you keep everything you know.
  - Tap a marker on the timeline to read it and jump back to just before it.
- **Accuse.** Choose who did it, a clue that proves it, and the moment it happened.
  - A wrong accusation explains what doesn't add up. It costs a star, and the case goes on.
- **Hints.** You start with two hint tokens and earn one for every case solved. A hint marks a room and a time to watch. It never names anyone.
- **Tools.** Closing cases earns three tools: slow motion, ten seconds back, and links on the evidence board.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/detective-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home, the case board, a case
scripts/core/           boot, palette, content loading, the save model
scripts/game/           the minute's rules, the bureau's progress, the reference detective
scripts/ui/             screens, the diorama, pawns, timeline, clue icons, panels
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   cases.json, tuning.json
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (audio, icons, content report, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

In `scripts/game/minute.gd`, where every suspect stands and what every object
shows are pure functions of the time. Rewinding to any second therefore
restores exactly what was there. Only the detective's position and what they
have seen and found are saved, after every change.

## Writing cases

- Cases are in `data/cases.json`. Each case has:
  - four rooms;
  - three suspects, each with a shape, a colour and a path through the minute (time, room, spot);
  - timed events, each with a kind;
  - objects whose state changes at given times, revealing clues;
  - the solution: culprit, decisive moment, and the clues that prove it;
  - a lesson for each wrong suspect;
  - the freeze-frame reveal.
- After writing or changing a case, check it is a fair puzzle:

```bash
godot --headless --path . --script res://tools/minute_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, cases, code, art and audio in this repository are original to
this project. See [LICENSE.md](LICENSE.md) for terms and third-party notices:
the Godot Engine, and the Outfit and Space Grotesk fonts under the SIL Open
Font License. The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
