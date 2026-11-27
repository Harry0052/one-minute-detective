class_name CasePanels
extends RefCounted
## The dialogs: the case briefing, the clue sheet, the accusation, and the
## solved summary with its freeze-frame.


class Glyph extends Control:
	var draw_fn: Callable
	func _init(size_px: float, fn: Callable) -> void:
		custom_minimum_size = Vector2(size_px, size_px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		draw_fn = fn
	func _draw() -> void:
		draw_fn.call(self)


## A choice in the accusation: a card whose words wrap, so long clues never widen the dialog.
class OptionCard extends PanelContainer:
	signal chosen
	var label: Label
	var picked: bool = false:
		set(v):
			picked = v
			add_theme_stylebox_override("panel", UI.box_style(Pal.BRASS if v else Pal.CHALK_DEEP, 12.0, 12.0, Pal.INK if v else Color(0, 0, 0, 0), 2 if v else 0))

	func _init(text: String, glyph: Control = null) -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size.y = 52
		picked = false
		var row := UI.hbox(8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		if glyph != null:
			row.add_child(glyph)
		label = UI.label(text, 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)

	func _gui_input(event: InputEvent) -> void:
		var hit := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
		if hit:
			chosen.emit()
			accept_event()


static func suspect_glyph(sp: Dictionary, px: float = 28.0) -> Control:
	return Glyph.new(px, func(ci: CanvasItem) -> void: Pawn.shape(ci, Vector2(px, px) * 0.5, px * 0.36, str(sp["shape"]), Color(str(sp["color"]))))


static func kind_glyph(kind: String, px: float = 26.0) -> Control:
	return Glyph.new(px, func(ci: CanvasItem) -> void: ClueIcon.badge(ci, Vector2(px, px) * 0.5, px * 0.46, kind))


static func briefing(m: Minute) -> KitModal:
	var md := KitModal.new("%s - %s" % [str(m.def["title"]), str(m.def["place"])], false, 390.0)
	md.name = "BriefingModal"
	md.add_text(str(m.def["intro"]), 16.0)
	for sp in m.def["suspects"]:
		var row := UI.hbox(8)
		row.add_child(suspect_glyph(sp))
		var l := UI.label("%s, %s" % [str(sp["name"]), str(sp["role"])], 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		md.add(row)
	var how := UI.label("You only see the room you stand in. Tap a room to walk there; tap an object to inspect it.", 14, Pal.INK_SOFT)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	md.add(how)
	md.add_button("Start the minute", "primary", "start", Callable(), "play")
	return md


static func clue_sheet(m: Minute, linked: bool) -> KitModal:
	var md := KitModal.new("Clue sheet", true, 400.0)
	md.name = "ClueSheetModal"
	var list := UI.vbox(8)
	list.name = "Clues"
	if m.evidence().is_empty():
		list.add_child(UI.label("Nothing yet. Watch the minute from a room and see what happens there.", 15, Pal.INK_SOFT))
	var groups: Array = []
	if linked:
		for sp in m.def["suspects"]:
			groups.append(str(sp["id"]))
	groups.append("")
	for g in groups:
		var ids: Array = []
		for id in m.evidence():
			if not linked or m.clue_suspect(str(id)) == str(g):
				ids.append(str(id))
		if ids.is_empty():
			continue
		if linked:
			var head := UI.hbox(8)
			if not str(g).is_empty():
				head.add_child(suspect_glyph(m.suspect(str(g)), 24.0))
			head.add_child(UI.label((str(m.suspect(str(g))["name"]) + " - linked clues") if not str(g).is_empty() else "Other clues", 14, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT))
			list.add_child(head)
		for id in ids:
			var row := UI.hbox(8)
			row.add_child(kind_glyph(m.clue_kind(str(id))))
			var l := UI.label(m.clue_text(str(id)), 14, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			list.add_child(row)
	var sc := UI.scroll(list)
	sc.custom_minimum_size = Vector2(0, minf(App.viewport_size().y * 0.55, 460.0))
	md.add(sc)
	md.add_button("Close", "secondary", "ok")
	return md


## The accusation: who, with which clue, at which moment. Only things actually seen and found can be chosen.
static func accusation(m: Minute) -> KitModal:
	var md := KitModal.new("Make an accusation", true, 400.0)
	md.name = "AccuseModal"
	var choice := {"who": "", "evidence": "", "moment": ""}
	var body := UI.vbox(8)
	var groups := {}
	var confirm := KitButton.new("Accuse", "secondary")
	var refresh := func() -> void:
		for key in groups:
			for b in groups[key]:
				(b as OptionCard).picked = str((b as OptionCard).get_meta("id")) == str(choice[key])
		var ready: bool = not str(choice["who"]).is_empty() and not str(choice["evidence"]).is_empty() and not str(choice["moment"]).is_empty()
		confirm.set_kind("accent" if ready else "secondary")
		confirm.disabled = not ready
	var add_group := func(key: String, title: String, items: Array) -> void:
		body.add_child(UI.label(title, 14, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT))
		groups[key] = []
		for it in items:
			var card := OptionCard.new(str(it["text"]), it.get("glyph"))
			card.name = str(it["name"])
			card.set_meta("id", str(it["id"]))
			card.chosen.connect(func() -> void:
				choice[key] = str(it["id"])
				Audio.play("tap")
				refresh.call())
			body.add_child(card)
			(groups[key] as Array).append(card)
	var who: Array = []
	for sp in m.def["suspects"]:
		who.append({"id": str(sp["id"]), "name": "Suspect%sButton" % str(sp["id"]).to_pascal_case(), "text": "%s, %s" % [str(sp["name"]), str(sp["role"])], "glyph": suspect_glyph(sp)})
	add_group.call("who", "WHO DID IT?", who)
	var ev: Array = []
	for id in m.evidence():
		ev.append({"id": str(id), "name": "Evidence%sButton" % str(id).to_pascal_case(), "text": m.clue_text(str(id)), "glyph": kind_glyph(m.clue_kind(str(id)))})
	add_group.call("evidence", "WHICH CLUE PROVES IT?", ev)
	var mo: Array = []
	for id in m.s["seen"]:
		var e := m.event(str(id))
		mo.append({"id": str(id), "name": "Moment%sButton" % str(id).to_pascal_case(), "text": "0:%02d - %s" % [int(float(e["t"])), str(e["text"])], "glyph": kind_glyph(str(e["kind"]))})
	add_group.call("moment", "WHEN DID IT HAPPEN?", mo)
	var sc := UI.scroll(body)
	sc.custom_minimum_size = Vector2(0, minf(App.viewport_size().y * 0.5, 440.0))
	md.add(sc)
	confirm.name = "ConfirmAccuseButton"
	confirm.disabled = true
	confirm.pressed.connect(func() -> void:
		md.set_meta("choice", choice.duplicate())
		md.close("accuse"))
	md.add(confirm)
	md.add_button("Not yet", "ghost", "cancel")
	return md


static func solved(m: Minute, done: Dictionary, bureau: Bureau) -> KitModal:
	var md := KitModal.new("Case closed", false, 400.0)
	md.name = "SolvedModal"
	# the freeze-frame: the decisive moment, every room lit, the culprit ringed
	var sol: Dictionary = m.def["solution"]
	var frame_state: Dictionary = m.s.duplicate(true)
	frame_state["t"] = float(m.event(str(sol["moment"]))["t"])
	var frozen := Minute.new(m.db, m.def, frame_state)
	var holder := Control.new()
	holder.name = "FreezeFrame"
	holder.custom_minimum_size = Vector2(0, 240)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SceneView.new()
	view.minute = frozen
	view.show_all = true
	view.fit_self = true
	view.spotlight = str(sol["culprit"])
	view.calm = true
	holder.add_child(view)
	md.add(holder)
	var reveal := UI.label(str(m.def["reveal"]), 15, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	reveal.name = "RevealText"
	reveal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	md.add(reveal)
	var st := int(done.get("stars", m.stars()))
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 32)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.draw.connect(func() -> void:
		for i in 3:
			Draw.star(stars, Vector2(stars.size.x * 0.5 + (float(i) - 1.0) * 34.0, 16.0), 13.0, Pal.BRASS if i < st else Pal.CHALK_DEEP))
	md.add(stars)
	var why := "Solved at the first accusation." if int(m.s["wrong"]) == 0 else "%d wrong accusation%s on the way." % [int(m.s["wrong"]), "" if int(m.s["wrong"]) == 1 else "s"]
	md.add(UI.label(why, 14, Pal.INK_SOFT))
	for t in done.get("tools", []):
		for td in m.db["tuning"]["tools"]:
			if str(td["id"]) == str(t):
				var tl := UI.label("New tool: %s - %s" % [str(td["name"]), str(td["text"])], 15, Pal.INK, true)
				tl.name = "NewTool"
				tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				md.add(tl)
	if bool(done.get("first", false)):
		md.add(UI.label("+1 hint token (%d now)." % bureau.tokens(), 14, Pal.INK_SOFT))
	if not bureau.next_case().is_empty():
		md.add_button("Next case", "primary", "next", Callable(), "play")
		md.add_button("Case board", "secondary", "board", Callable(), "list")
	else:
		md.add_button("Case board", "primary", "board", Callable(), "list")
	return md
