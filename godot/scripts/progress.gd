extends RefCounted
class_name SliceProgress

## Use-based skills, trades, inventory, worn gear, and the Godot local save.
## The Canvas fallback keeps cinderborn-rpg-v1. This build writes cinderborn-godot-v1.

const SAVE_KEY := "cinderborn-godot-v1"
const MAX_LEVEL := 10

const SKILLS := ["swordplay", "archery", "fire", "stealth", "endurance"]
const TRADES := ["foraging", "remedies", "mining", "smithing"]

const SKILL_NAMES := {
	"swordplay": "Swordplay",
	"archery": "Archery",
	"fire": "Fire",
	"stealth": "Stealth",
	"endurance": "Endurance",
	"foraging": "Foraging",
	"remedies": "Remedies",
	"mining": "Mining",
	"smithing": "Smithing",
}

var skills := {}
var look := {
	"name": "Ash",
	"body": "even",
	"skin": 1,
	"hair": 0,
	"hair_style": "crop",
	"starting_look": "hooded",
}
var bag := {}
var worn := {"weapon": "worn_blade", "armor": "travel_cloth", "bow": ""}
var style := "melee"
var level_ups: Array = []

const RECIPES := [
	{"id": "draught", "name": "Healing draught", "trade": "remedies", "need": 1, "cost": {"silverleaf": 2}, "give": "potion"},
	{"id": "scrap_blade", "name": "Scrap iron blade", "trade": "smithing", "need": 1, "cost": {"scrap_ore": 2}, "give": "scrap_blade"},
	{"id": "scrap_mail", "name": "Scrap iron mail", "trade": "smithing", "need": 1, "cost": {"scrap_ore": 2}, "give": "scrap_mail"},
	{"id": "road_bow", "name": "Road bow", "trade": "smithing", "need": 2, "cost": {"scrap_ore": 3}, "give": "road_bow"},
	{"id": "ember_blade", "name": "Embersteel blade", "trade": "smithing", "need": 4, "cost": {"scrap_ore": 2, "ember_ore": 1}, "give": "ember_blade"},
	{"id": "ember_mail", "name": "Embersteel mail", "trade": "smithing", "need": 4, "cost": {"scrap_ore": 3, "ember_ore": 1}, "give": "ember_mail"},
	{"id": "ember_bow", "name": "Embersteel bow", "trade": "smithing", "need": 4, "cost": {"scrap_ore": 2, "ember_ore": 1}, "give": "ember_bow"},
]

func can_craft(recipe: Dictionary) -> bool:
	if level_of(str(recipe.trade)) < int(recipe.need):
		return false
	var cost: Dictionary = recipe.cost
	for item in cost.keys():
		if count_item(str(item)) < int(cost[item]):
			return false
	return true

func _init() -> void:
	reset()

func reset() -> void:
	skills.clear()
	for id in SKILLS + TRADES:
		skills[id] = {"level": 1, "xp": 0}
	look = {
		"name": "Ash",
		"body": "even",
		"skin": 1,
		"hair": 0,
		"hair_style": "crop",
		"starting_look": "hooded",
	}
	bag = {"silverleaf": 0, "scrap_ore": 0, "ember_ore": 0}
	worn = {"weapon": "worn_blade", "armor": "travel_cloth", "bow": ""}
	style = "melee"
	level_ups.clear()

func xp_to_next(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	# Short slice curve: the first road fight can raise a skill.
	return 16 + level * 10

func level_of(id: String) -> int:
	if not skills.has(id):
		return 1
	return int(skills[id].level)

func xp_of(id: String) -> int:
	if not skills.has(id):
		return 0
	return int(skills[id].xp)

func ratio(id: String) -> float:
	var need = xp_to_next(level_of(id))
	if need <= 0:
		return 1.0
	return clamp(float(xp_of(id)) / float(need), 0.0, 1.0)

func grant(id: String, amount: int) -> Array:
	var gained: Array = []
	if not skills.has(id) or amount <= 0:
		return gained
	var row: Dictionary = skills[id]
	if int(row.level) >= MAX_LEVEL:
		row.xp = 0
		return gained
	row.xp = int(row.xp) + amount
	while int(row.level) < MAX_LEVEL and int(row.xp) >= xp_to_next(int(row.level)):
		row.xp = int(row.xp) - xp_to_next(int(row.level))
		row.level = int(row.level) + 1
		var note = "%s level %d" % [SKILL_NAMES.get(id, id), int(row.level)]
		gained.append(note)
		level_ups.append(note)
	if int(row.level) >= MAX_LEVEL:
		row.xp = 0
	skills[id] = row
	return gained

func combat_level() -> int:
	return max(level_of("swordplay"), max(level_of("archery"), level_of("fire")))

func add_item(id: String, count: int = 1) -> void:
	bag[id] = int(bag.get(id, 0)) + count

func count_item(id: String) -> int:
	return int(bag.get(id, 0))

func take_item(id: String, count: int) -> bool:
	if count_item(id) < count:
		return false
	bag[id] = count_item(id) - count
	return true

func to_dict() -> Dictionary:
	return {
		"version": 1,
		"skills": skills.duplicate(true),
		"look": look.duplicate(true),
		"bag": bag.duplicate(true),
		"worn": worn.duplicate(true),
		"style": style,
	}

func from_dict(data: Dictionary) -> bool:
	if data.is_empty() or int(data.get("version", 0)) < 1:
		return false
	reset()
	var saved_skills = data.get("skills", {})
	if typeof(saved_skills) == TYPE_DICTIONARY:
		for id in SKILLS + TRADES:
			if saved_skills.has(id) and typeof(saved_skills[id]) == TYPE_DICTIONARY:
				skills[id] = {
					"level": clamp(int(saved_skills[id].get("level", 1)), 1, MAX_LEVEL),
					"xp": max(0, int(saved_skills[id].get("xp", 0))),
				}
	var saved_look = data.get("look", {})
	if typeof(saved_look) == TYPE_DICTIONARY:
		for key in look.keys():
			if saved_look.has(key):
				look[key] = saved_look[key]
	var saved_bag = data.get("bag", {})
	if typeof(saved_bag) == TYPE_DICTIONARY:
		for key in saved_bag.keys():
			bag[str(key)] = max(0, int(saved_bag[key]))
	var saved_worn = data.get("worn", {})
	if typeof(saved_worn) == TYPE_DICTIONARY:
		for key in worn.keys():
			if saved_worn.has(key):
				worn[key] = str(saved_worn[key])
	style = str(data.get("style", "melee"))
	if style != "melee" and style != "ranged" and style != "fire":
		style = "melee"
	return true

func save_local(extra: Dictionary = {}) -> void:
	var payload = to_dict()
	for key in extra.keys():
		payload[key] = extra[key]
	var text = JSON.stringify(payload)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.localStorage.setItem('%s', %s)" % [SAVE_KEY, JSON.stringify(text)], true)
	else:
		var file = FileAccess.open("user://%s.json" % SAVE_KEY, FileAccess.WRITE)
		if file:
			file.store_string(text)

static func load_local() -> Dictionary:
	var text := ""
	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("window.localStorage.getItem('%s')" % SAVE_KEY, true)
		if raw == null:
			return {}
		text = str(raw)
	else:
		if not FileAccess.file_exists("user://%s.json" % SAVE_KEY):
			return {}
		var file = FileAccess.open("user://%s.json" % SAVE_KEY, FileAccess.READ)
		if file:
			text = file.get_as_text()
	if text.strip_edges() == "":
		return {}
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed

static func has_save() -> bool:
	return not load_local().is_empty()
