extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.

const HOW_TO_PLAY := "Each case is one minute, and it repeats as often as you like.\n\nPress play and the minute runs. You only see the room you are standing in: tap another room to walk there (it takes a moment, and you see nothing on the way). Tap an object with a magnifier to inspect it; what it shows depends on the time.\n\nEverything you see is pinned to the timeline at the bottom, on the track of the person who did it. Tap a marker to read it again and jump back to just before it. Rewind to start the minute again: everyone goes back to where they began, and you remember everything.\n\nWhen you can say who did it, which clue proves it, and the moment it happened, press Accuse. A wrong accusation costs a star but nothing else. Hint tokens show where to be and when.\n\nEvery suspect has their own colour and their own shape; every kind of clue has its own symbol: an eye for something seen, a speech bubble for something heard, footsteps for a movement, a magnifier for something found."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Outfit-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/SpaceGrotesk-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 500), UI.weight(body, 700), UI.weight(display, 700), 16.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"board": load("res://scenes/board.tscn"),
			"case": load("res://scenes/case.tscn"),
		},
		"first": "home",
		"bg": Pal.SLATE,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"version": "One-Minute Detective %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "One-Minute Detective\nGame design, cases, code, art and sound are original to this project.\n\nFonts: Outfit and Space Grotesk, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("How to play", HOW_TO_PLAY))


func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 340.0)
	var l := UI.label("The minute stands still. Your case is kept exactly as it is.", 15, Pal.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(l)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Save & go home", "ghost", func() -> void:
		if App.current != null and App.current.has_method("leave_to_home"):
			App.current.call("leave_to_home")
		else:
			App.go("home", {}), "home", "PauseHome")
	return m
