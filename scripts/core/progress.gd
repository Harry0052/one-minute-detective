class_name Progress
extends RefCounted
## SaveV1: what One-Minute Detective keeps between sessions - cases solved
## and their stars, every case in progress exactly as it was left (the moment
## in the minute, the room, what has been seen and found, the accusations
## made - blueprint T05), and the hint tokens.

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	"bureau": {"started": false, "solved": {}, "progress": {}, "tokens": 0},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("bureau")) != TYPE_DICTIONARY:
		d["bureau"] = (DEFAULTS["bureau"] as Dictionary).duplicate(true)
	var b := Bureau.new(GameData.db(), d["bureau"])
	if typeof(d.get("unlocked_content_ids")) == TYPE_ARRAY:
		for id in b.s["solved"]:
			if not (d["unlocked_content_ids"] as Array).has(id):
				(d["unlocked_content_ids"] as Array).append(id)


static func bureau(d: Dictionary) -> Bureau:
	return Bureau.new(GameData.db(), d["bureau"])


static func has_played(d: Dictionary) -> bool:
	return not (d["bureau"]["solved"] as Dictionary).is_empty() or not (d["bureau"]["progress"] as Dictionary).is_empty()
