extends Screen
## Home: the bureau's door. The title, one big PLAY / CONTINUE button, the
## cases closed, and settings. A tiny diorama of the first case loops behind.

var _view: SceneView
var _minute: Minute
var _t: float = 0.0


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var b := Progress.bureau(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.SLATE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var c1: Dictionary = b.cases()[0]
	_minute = Minute.new(GameData.db(), c1, Minute.fresh_state(c1))
	_view = SceneView.new()
	_view.name = "HomeScene"
	_view.minute = _minute
	_view.show_all = true
	add_child(_view)
	var safe := UI.safe_area(20.0, 520.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("%d of %d cases closed" % [(b.s["solved"] as Dictionary).size(), b.cases().size()], Pal.CHALK, Pal.INK, 15)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 52.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("ONE-MINUTE", 40.0 / UI.text_scale, Pal.BRASS)), 0.8))
	logo.add_child(UI.snug(UI.fit(UI.title("DETECTIVE", 48.0 / UI.text_scale, Pal.CHALK)), 0.8))
	var tag := UI.label("Every crime takes a minute. You have as many as you need.", 16, Pal.CHALK, true)
	tag.name = "Tagline"
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)
	col.add_child(UI.spacer(true))
	var next := UI.card(10.0, Pal.CHALK, false)
	next.name = "NextCard"
	var line := UI.label(_progress_line(b), 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	line.name = "ProgressLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.add_child(line)
	col.add_child(next)
	var board := UI.button("Case board", "secondary", "list")
	board.name = "BoardButton"
	board.pressed.connect(func() -> void: App.go("board", {}))
	col.add_child(board)
	var play := UI.button("CONTINUE" if Progress.has_played(Save.data) else "PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 68
	play.pressed.connect(func() -> void:
		var nxt := b.next_case()
		App.go("case" if not nxt.is_empty() else "board", {"case": nxt}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)


func _progress_line(b: Bureau) -> String:
	if not Progress.has_played(Save.data):
		return "Your first case is waiting: something is about to happen at the City Museum."
	if b.finished():
		return "Every case is closed. Any of them can be opened again from the case board."
	var c := b.case_def(b.next_case())
	return "%s: %s, at the %s." % ["Continue" if b.in_progress(str(c["id"])) else "Next", str(c["title"]), str(c["place"])]


func _process(delta: float) -> void:
	_t += delta
	if not App.reduced_motion():
		_minute.s["t"] = fmod(_t * 1.5, 60.0)
	var tag := find_child("Tagline", true, false) as Control
	var next := find_child("NextCard", true, false) as Control
	if tag == null or next == null:
		return
	var top := tag.get_global_rect().end.y + 10.0
	_view.area = Rect2(30.0, top, App.viewport_size().x - 60.0, maxf(100.0, next.get_global_rect().position.y - 10.0 - top))


func on_back() -> bool:
	return false
