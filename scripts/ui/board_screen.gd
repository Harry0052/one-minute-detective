extends Screen
## The case board: the bureau's six cases pinned up - solved ones with their
## stars, the one in progress, the next one, the ones still sealed - with the
## hint tokens and the tools earned so far.

func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var b := Progress.bureau(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.SLATE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(16.0, 560.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("home", {}))
	head.add_child(back)
	var title := UI.fit(UI.title("Case board", 30, Pal.CHALK))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var info := UI.label("%d hint token%s - %d stars" % [b.tokens(), "" if b.tokens() == 1 else "s", b.total_stars()], 15, Pal.BRASS, true)
	info.name = "BoardInfo"
	col.add_child(info)
	var list := UI.vbox(8)
	list.name = "Cases"
	col.add_child(UI.scroll(list))
	for i in b.cases().size():
		var c: Dictionary = b.cases()[i]
		var id := str(c["id"])
		var open := b.is_open(id)
		var text := ""
		if b.is_solved(id):
			text = "%s - %d of 3 stars" % [str(c["title"]), b.stars(id)]
		elif b.in_progress(id):
			text = "%s - in progress" % str(c["title"])
		elif open:
			text = "%s - new case" % str(c["title"])
		else:
			text = "Case %d - sealed" % (i + 1)
		var btn := UI.button(text, "primary" if open and not b.is_solved(id) else "secondary", "check" if b.is_solved(id) else ("play" if open else "lock"))
		btn.name = "Case%dButton" % (i + 1)
		btn.clip_text = true
		btn.custom_minimum_size.y = 60
		btn.pressed.connect(func() -> void:
			if not open:
				App.toast("Close the case before it to unseal this one.")
				Audio.play("nope")
				return
			App.go("case", {"case": id}))
		list.add_child(btn)
	list.add_child(UI.label("TOOLS", 14, Pal.CHALK_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
	for t in GameData.db()["tuning"]["tools"]:
		var have := b.has_tool(str(t["id"]))
		var card := UI.card(10.0, Pal.CHALK if have else Pal.SLATE_SOFT, false)
		card.name = "Tool%s" % str(t["id"]).to_pascal_case()
		var l := UI.label("%s - %s" % [str(t["name"]), str(t["text"]) if have else "earned by closing case %d" % (b.index_of(str(t["after"])) + 1)], 14, Pal.INK if have else Pal.CHALK, have, HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(l)
		list.add_child(card)


func on_back() -> bool:
	App.go("home", {})
	return true
