# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never run on a physical phone. | Tapping a room, tapping a small object and tapping a timeline marker all depend on real fingers. Everything was tested with scripted touches. | Run `docs/MANUAL_TEST.md` on real devices. |
| 2 | Whether the cases are fun is untested with people. | The content report proves each case is a fair puzzle. It cannot prove a case is satisfying, or that a clue's meaning reads naturally. For example, the lesson that a guard who was in the lobby could not have been in the gallery. | Watch five players solve the first three cases. |
| 3 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 4 | Bundle identifier is a placeholder (`com.harry0052.oneminutedetective`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 5 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 6 | The blueprint's loop mentions "intervene" as well as inspect. | The detective observes and inspects but cannot change what suspects do. Changing events would break T02 (the same minute always plays the same). Intervening could be added later as a separate mode. |
| 7 | The blueprint asks a win to name the "motive/evidence". | An accusation names a clue that proves it. Motive is told in the briefing, in the overheard lines and in the reveal; it is not a separate choice. |
| 8 | The pause menu has no "Restart". | Rewind (on the controls, always available) is the restart. It never loses anything, so it needs no confirmation. |
| 9 | A wrong accusation costs a star, and a hint costs a token, not a star. | Both are explained in the game. Tokens are earned back by solving cases, and replays keep the best stars. |
| 10 | Six cases is a short game (roughly 40-60 minutes). | Content is data-driven. A new case needs only JSON; the rooms are drawn from a small set of room kinds. |
| 11 | Pawn initials and room names are drawn text, not labels. | The on-screen label audit covers labels and buttons. Drawn text is at least 12 px at the smallest screen, with the room's name also given in the note when you arrive. |
| 12 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 13 | English only. | All text is in data. |
| 14 | The debug APK manifest lists `android.permission.DUMP` (from Godot's debug template). | Confirm it is absent from the release build's manifest. |
| 15 | Safe-area insets were only exercised with simulated values. | Check on a notched device. |
