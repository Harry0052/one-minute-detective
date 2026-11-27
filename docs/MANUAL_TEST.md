# Manual test plan (physical devices)

Automated tests cover the rules, the save file and a scripted play-through.
They cannot judge feel, sound or real fingers. Run this list on real hardware
before publishing. Mark each line PASS / FAIL and note the device.

## First launch

- [ ] A fresh install starts with no network connection and reaches the home screen.
- [ ] Nothing important sits under the notch, status bar or home indicator.
- [ ] Hand the phone to five people who have never seen the game. Note whether they follow the two guided steps (play, then walk to the gallery) and then solve the Moonstone without help.

## Core feel

- [ ] Tapping a dark room to walk there is easy with a thumb; the walk is clear.
- [ ] Objects with a magnifier badge are easy to tap; tapping elsewhere in the room does nothing surprising.
- [ ] The event bubbles and the note at the top are noticed when something happens.
- [ ] Timeline markers are big enough to tap, and jumping back to them makes sense.
- [ ] Rewinding feels like a tool, not a punishment.
- [ ] Suspects can be told apart in a greyscale display mode, by shape and initial alone.
- [ ] The accusation dialog is understood: who, which clue, which moment.
- [ ] A wrong accusation's lesson points the right way.
- [ ] The freeze-frame reveal lands as a "so that's what I missed" moment.

## Readability (the blueprint's T06)

- [ ] All text is comfortable to read at arm's length, including the room names and the timeline times.
- [ ] With Larger text on, nothing is clipped on the case screen or in the accusation dialog.

## Interruptions

- [ ] Phone call or notification shade mid-minute: the minute is paused on return, and nothing is lost.
- [ ] Swipe the app away mid-minute and reopen it: the case resumes at the same second, in the same room.
- [ ] Rotate the phone: the game stays in portrait.
- [ ] Android back button: on a case it pauses; on the case board it goes home.

## Sound and settings

- [ ] Music and sound volumes work separately; mute is silent.
- [ ] Reduce motion stops the pawns bobbing and the pulsing rings.
- [ ] Vibration can be turned off.

## Performance

- [ ] The minute plays smoothly (no stutter) on a low-end Android phone.
- [ ] Battery and heat are reasonable over 15 minutes of play.

## Store build

- [ ] A release-signed build installs and runs (see `docs/EXPORT.md`).
- [ ] The release manifest has no unexpected permissions.
