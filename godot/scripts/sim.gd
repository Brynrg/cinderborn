extends RefCounted
class_name SliceSim

const ProgressScript = preload("res://scripts/progress.gd")

## Real-time slice rules ported from the Canvas RPG: movement, targeting,
## Steel, Firebrand, Mend, Veilstep, focus, suspicion, telegraphs, Arbiter pattern.

const PLAYER_SPEED := 5.4
const DASH_SPEED := 16.0
const FOCUS_MAX := 80.0
const FOCUS_REGEN := 7.0
const CAMP_TENTS := [Vector2(-5.2, -3.4), Vector2(5.6, -3.8), Vector2(-6.0, 4.2), Vector2(6.4, 4.6)]

var time := 0.0
var mode := "playing" # playing, fallen, won
var player := {
	"x": 0.0, "z": 2.4, "hp": 100.0, "max_hp": 100.0, "energy": 80.0,
	"face": 0.0, "dash": 0.0, "evade": 0.0, "level": 1, "xp": 0, "coins": 0,
	"potions": 3, "moving": false,
}
var heat := 0.0
var combat := 0.0
var cooldowns := {"slash": 0.0, "fire": 0.0, "mend": 0.0, "dash": 0.0, "potion": 0.0}
var target_id := ""
var auto := false
var path: Array = []
var quests := {"met_rook": false, "accepted": false, "arbiter_dead": false, "complete": false}
var dialogue := ""
var notices: Array = []
var floats: Array = []
var enemies: Array = []
var npcs := [
	{"id": "rook", "name": "Rook", "title": "Warden of the exiles", "x": 2.6, "z": -1.4},
	{"id": "iona", "name": "Iona", "title": "Herald & healer", "x": -3.2, "z": 2.8},
	{"id": "sable", "name": "Sable", "title": "Scout & outfitter", "x": 3.8, "z": 3.4},
]
var hearth := {"id": "hearth", "name": "Refugee hearth", "x": 0.0, "z": 0.0}
var slash_fx := 0.0
var fire_fx := {}
var arrow_fx := {}
var shake := 0.0
var gear_dirty := true
var progress = ProgressScript.new()
var dirty := false
var craft_open := false
var nodes: Array = []
var station := {"id": "station", "name": "Camp forge", "x": -1.6, "z": -4.8, "kind": "station"}

func _init() -> void:
	_refresh_vitals(true)
	nodes = [
		_node("herb-camp", "herb", "Silverleaf", -4.0, 0.8, "foraging", "silverleaf", 1),
		_node("herb-road", "herb", "Silverleaf", 17.5, 5.0, "foraging", "silverleaf", 1),
		_node("herb-bend", "herb", "Silverleaf", 31.0, -5.4, "foraging", "silverleaf", 1),
		_node("ore-camp", "ore", "Scrap ore", 7.4, -1.4, "mining", "scrap_ore", 1),
		_node("ore-road", "ore", "Scrap ore", 23.0, -6.2, "mining", "scrap_ore", 1),
		_node("ore-bend", "ore", "Scrap ore", 35.5, 5.8, "mining", "scrap_ore", 1),
		_node("ore-ember", "ore", "Ember ore", 57.5, 6.2, "mining", "ember_ore", 3),
	]
	enemies = [
		_enemy("wolf-a", "wolf", 20.0, 3.2),
		_enemy("wolf-b", "wolf", 25.5, -2.6),
		_enemy("wolf-c", "wolf", 30.0, 2.4),
		_enemy("arbiter", "arbiter", 68.0, 0.0),
	]

func _node(id: String, kind: String, node_name: String, x: float, z: float, skill: String, item: String, need: int) -> Dictionary:
	return {"id": id, "kind": kind, "name": node_name, "x": x, "z": z, "skill": skill, "item": item, "need": need, "ready": 0.0}

func _enemy(id: String, type: String, x: float, z: float) -> Dictionary:
	var hp := 68.0 if type == "wolf" else 640.0
	return {
		"id": id, "type": type, "x": x, "z": z, "home_x": x, "home_z": z,
		"hp": hp, "max_hp": hp, "dead": false, "aggro": false,
		"windup": 0.0, "wait": 1.0, "recovery": 0.0, "attack_index": 0,
		"mark": {}, "face": 0.0, "anim": "idle",
	}

func dist(ax, az, bx, bz) -> float:
	return Vector2(ax - bx, az - bz).length()

func notice(text: String, tone := "info") -> void:
	if notices.size() > 0 and notices[0].text == text:
		notices[0].until = time + 4.5
		return
	notices.push_front({"text": text, "tone": tone, "until": time + 4.5})
	if notices.size() > 4:
		notices.resize(4)

func float_text(x, z, text, color) -> void:
	floats.append({"x": x, "z": z, "text": text, "color": color, "life": 1.1})

func stats_atk() -> float:
	return 10.0 + (progress.level_of("swordplay") - 1) * 2.0 + progress.weapon_bonus()

func stats_bow() -> float:
	return 9.0 + (progress.level_of("archery") - 1) * 2.0 + progress.bow_bonus()

func stats_fire() -> float:
	return 26.0 + (progress.level_of("fire") - 1) * 3.0

func _refresh_vitals(fill: bool) -> void:
	var endurance = progress.level_of("endurance")
	player.max_hp = 100.0 + (endurance - 1) * 8.0 + progress.armor_hp()
	player.level = progress.combat_level()
	if fill:
		player.hp = player.max_hp
	else:
		player.hp = min(player.hp, player.max_hp)

func grant_skill(id: String, amount: int) -> void:
	var ups = progress.grant(id, amount)
	player.level = progress.combat_level()
	if id == "endurance" and ups.size() > 0:
		_refresh_vitals(false)
		player.hp = min(player.max_hp, player.hp + 8.0)
	for note in ups:
		notice(note, "gold")
		float_text(player.x, player.z, note, Color(0.95, 0.84, 0.42))
	dirty = true

func fire_power() -> float:
	return stats_fire() * (1.0 + min(100.0, heat) / 250.0)

func enemy_by_id(id: String) -> Dictionary:
	for e in enemies:
		if e.id == id:
			return e
	return {}

func alive() -> Array:
	return enemies.filter(func(e): return not e.dead)

func nearest_enemy(range_m: float) -> Dictionary:
	var best := {}
	var best_d := range_m
	for e in alive():
		var d = dist(player.x, player.z, e.x, e.z)
		if d < best_d:
			best_d = d
			best = e
	return best

func select_target(id: String) -> void:
	var e = enemy_by_id(id)
	if e.is_empty() or e.dead:
		return
	target_id = id
	auto = true
	path.clear()

func cycle_target() -> void:
	var near = alive().filter(func(e): return dist(player.x, player.z, e.x, e.z) < 18.0)
	near.sort_custom(func(a, b): return dist(player.x, player.z, a.x, a.z) < dist(player.x, player.z, b.x, b.z))
	if near.is_empty():
		return
	var idx := 0
	for i in near.size():
		if near[i].id == target_id:
			idx = (i + 1) % near.size()
			break
	target_id = near[idx].id
	auto = false

func nearest_interactable(limit: float) -> Dictionary:
	# Talk walks to a person first. The hearth sits closer to the spawn than Rook,
	# and Rest should not steal the opening conversation.
	# Iona also stands closer than Rook. Until that talk happens, the quest is his.
	if not quests.met_rook:
		for n in npcs:
			if str(n.id) == "rook":
				# The opening talk is Rook even if a missed tap walked Ash toward Sable.
				return n
	var best := {}
	var best_d := limit
	for n in npcs:
		var d = dist(player.x, player.z, n.x, n.z)
		if d < best_d:
			best_d = d
			best = n
	if not best.is_empty():
		return best
	for node in nodes:
		var nd = dist(player.x, player.z, node.x, node.z)
		if nd < best_d:
			best_d = nd
			best = node
	var sd = dist(player.x, player.z, station.x, station.z)
	if sd < best_d:
		best_d = sd
		best = station
	if not best.is_empty():
		return best
	var hd = dist(player.x, player.z, hearth.x, hearth.z)
	if hd < limit:
		return hearth
	return best

func nearby_interact() -> Dictionary:
	var best := {}
	var best_d := 2.6
	for n in npcs:
		# Until Rook has spoken, Talk should not open Sable or Iona just because Ash wandered close.
		if not quests.met_rook and str(n.id) != "rook":
			continue
		var d = dist(player.x, player.z, n.x, n.z)
		if d < best_d:
			best_d = d
			best = n
	# A person in reach wins over the hearth. The fire sits in the middle of camp,
	# and Rest should not steal Talk while Rook, Iona, or Sable is close enough.
	# A gather node or the forge still wins when Ash is standing on it.
	for node in nodes:
		var nd = dist(player.x, player.z, node.x, node.z)
		if nd < best_d:
			best_d = nd
			best = node
	var station_d = dist(player.x, player.z, station.x, station.z)
	if station_d < 2.6 and station_d < best_d:
		best = station
		best_d = station_d
	if not best.is_empty():
		return best
	var hd = dist(player.x, player.z, hearth.x, hearth.z)
	if hd < 2.4:
		return hearth
	return best

func objective() -> Dictionary:
	if not quests.met_rook:
		return {"title": "A borrowed name", "text": "Walk to Rook at the Emberrest tents. Press E to speak.", "x": 2.6, "z": -1.4}
	if not quests.arbiter_dead:
		return {"title": "The judges will not yield", "text": "Take the eastern road. Wolves hunt the path. Defeat the Arbiter of the Crossing.", "x": 68.0, "z": 0.0}
	if not quests.complete:
		return {"title": "The crossing is open", "text": "The Arbiter has fallen. The slice ends here; the Conclave road waits in Phase 2.", "x": 68.0, "z": 0.0}
	return {"title": "A name of your own", "text": "Rest at the hearth or walk the road again.", "x": 0.0, "z": 0.0}

func dialogue_for(id: String) -> Dictionary:
	if id == "rook":
		if not quests.met_rook:
			return {
				"speaker": "Rook", "role": "Warden of the exiles",
				"title": "A dead noble's name. A living cause.",
				"text": "That signet will get you past the houses, Ash. The Arbiter bars the eastern crossing. Judges brace against attacks — step out of their marked strikes, then hit while their guard is down. Iona can mend your wounds, and Sable keeps the camp supplied.",
				"choices": [
					{"id": "begin", "label": "I'll take the eastern road.", "note": "Accept the slice quest"},
					{"id": "close", "label": "Not yet.", "note": ""},
				],
			}
		return {
			"speaker": "Rook", "role": "Warden of the exiles",
			"title": "Keep the road open.",
			"text": "The five houses only see the crest. I see who carries it. The wolves hunt Mistwood Road. The Arbiter waits in the pillar ring.",
			"choices": [{"id": "close", "label": "Back to the road.", "note": ""}],
		}
	if id == "iona":
		return {
			"speaker": "Iona", "role": "Herald & healer",
			"title": "Fire can close a wound, too.",
			"text": "Mend spends focus and closes what the road opens. Rest at the hearth to restore health and draughts. Keep your flame quiet if you can — suspicion makes later casts hit harder, and at 60 their strikes hit harder too.",
			"choices": [{"id": "close", "label": "Thank you, Iona.", "note": ""}],
		}
	if id == "sable":
		return {
			"speaker": "Sable", "role": "Scout & outfitter",
			"title": "An honest edge for a borrowed name.",
			"text": "I have draughts if the wolves bite deeper than Mend can close. You carry %d crowns." % int(player.coins),
			"choices": [
				{"id": "buy-potion", "label": "Buy a healing draught.", "note": "8 crowns · restores 50 health"},
				{"id": "take-bow", "label": "Take the camp bow.", "note": "Needed for the ranged style"},
				{"id": "close", "label": "I'll be back.", "note": ""},
			],
		}
	return {"speaker": "The road", "title": "", "text": "", "choices": [{"id": "close", "label": "Continue.", "note": ""}]}

func talk(id: String) -> bool:
	if id == "hearth":
		if combat > 0.0:
			notice("Lose your pursuers before resting.")
			return false
		player.hp = player.max_hp
		player.energy = FOCUS_MAX
		player.potions = max(player.potions, 3)
		heat = 0.0
		notice("Rested · health, focus and three potions restored.")
		dirty = true
		return true
	# Honor the clicked target. A nearer person should not cancel a gather or the forge.
	for node in nodes:
		if str(node.id) != id:
			continue
		if dist(player.x, player.z, node.x, node.z) > 2.6:
			notice("Move closer to interact.")
			return false
		return gather(id)
	if id == "station":
		if dist(player.x, player.z, station.x, station.z) > 2.6:
			notice("Move closer to interact.")
			return false
		craft_open = true
		auto = false
		path.clear()
		return true
	for n in npcs:
		if str(n.id) != id:
			continue
		if not quests.met_rook and id != "rook":
			notice("Speak to Rook first.")
			return false
		if dist(player.x, player.z, n.x, n.z) > 2.6:
			notice("Move closer to interact.")
			return false
		dialogue = id
		auto = false
		path.clear()
		return true
	notice("Move closer to interact.")
	return false

func gather(id: String) -> bool:
	for node in nodes:
		if str(node.id) != id:
			continue
		if dist(player.x, player.z, node.x, node.z) > 2.6:
			notice("Move closer to gather.")
			return false
		if float(node.ready) > time:
			notice("%s is still growing back." % node.name)
			return false
		if progress.level_of(str(node.skill)) < int(node.need):
			notice("%s needs %s %d." % [node.name, progress.SKILL_NAMES[node.skill], int(node.need)])
			return false
		progress.add_item(str(node.item), 1)
		node.ready = time + 16.0
		grant_skill(str(node.skill), 12)
		notice("Gathered %s." % node.name, "gold")
		dirty = true
		return true
	return false

func craft(recipe_id: String) -> bool:
	if not craft_open:
		notice("Use the camp forge to craft.")
		return false
	for recipe in progress.RECIPES:
		if str(recipe.id) != recipe_id:
			continue
		if progress.level_of(str(recipe.trade)) < int(recipe.need):
			notice("%s needs %s %d." % [recipe.name, progress.SKILL_NAMES[recipe.trade], int(recipe.need)])
			return false
		if not progress.can_craft(recipe):
			notice("Not enough materials for %s." % recipe.name)
			return false
		var cost: Dictionary = recipe.cost
		for item in cost.keys():
			progress.take_item(str(item), int(cost[item]))
		if str(recipe.give) == "potion":
			player.potions += 1
		else:
			progress.add_item(str(recipe.give), 1)
			if progress.can_wear(str(recipe.give)):
				progress.wear(str(recipe.give))
				_refresh_vitals(false)
				gear_dirty = true
		grant_skill(str(recipe.trade), 14)
		notice("Crafted %s." % recipe.name, "gold")
		dirty = true
		return true
	return false

func choose(choice_id: String) -> void:
	if dialogue == "":
		return
	if choice_id == "begin" and not quests.met_rook:
		quests.met_rook = true
		quests.accepted = true
		player.xp += 15
		notice("Quest accepted · The eastern crossing", "gold")
		dirty = true
	if choice_id == "buy-potion":
		if player.coins < 8:
			notice("Not enough crowns.")
			return
		player.coins -= 8
		player.potions += 1
	if choice_id == "take-bow":
		if progress.count_item("ash_bow") <= 0 and str(progress.worn.bow) != "ash_bow":
			progress.add_item("ash_bow", 1)
		progress.wear("ash_bow")
		gear_dirty = true
		notice("Sable hands you a camp bow.", "gold")
		dirty = true
	dialogue = ""

func in_sanctuary() -> bool:
	return dist(player.x, player.z, 0.0, 0.0) < 9.5

const BRIDGE_HALF := 3.4

func in_river(x: float, z: float) -> bool:
	return x > 39.0 and x < 49.0 and abs(z) > BRIDGE_HALF

func blocked(x: float, z: float) -> bool:
	if x < -16.0 or x > 82.0 or z < -22.0 or z > 22.0:
		return true
	# River except the bridge deck. The deck is wide enough for a diagonal walk.
	if x > 40.0 and x < 48.0 and abs(z) > BRIDGE_HALF:
		return true
	# Tent footprints.
	for t in CAMP_TENTS:
		if Vector2(x, z).distance_to(t) < 1.5:
			return true
	# Arena pillars.
	for i in 8:
		var a = i / 8.0 * TAU
		var px = 68.0 + cos(a) * 9.0
		var pz = sin(a) * 9.0
		if Vector2(x, z).distance_to(Vector2(px, pz)) < 0.9:
			return true
	return false

func _tent_on_segment(a: Vector2, b: Vector2) -> Vector2:
	var hit := Vector2(INF, INF)
	var best := 1.7
	for tent in CAMP_TENTS:
		var ab = b - a
		var span = ab.length_squared()
		var u = 0.0 if span < 0.0001 else clamp((tent - a).dot(ab) / span, 0.0, 1.0)
		# Ignore a tent the walker is already leaving, or the destination itself.
		if u < 0.08 or u > 0.92:
			continue
		var d = (a + ab * u).distance_to(tent)
		if d < best:
			best = d
			hit = tent
	return hit

func walk_to(x: float, z: float) -> void:
	# A click on the river means "cross the bridge". The water is not walkable.
	if x > 38.5 and x < 49.5:
		z = 0.0
		x = clamp(x, 39.0, 49.0)
	path.clear()
	var dest := Vector2(x, z)
	var start := Vector2(player.x, player.z)
	if _crosses_river(start, dest):
		if start.x < 44.0:
			path.append(Vector2(39.2, 0.0))
			path.append(Vector2(48.8, 0.0))
		else:
			path.append(Vector2(48.8, 0.0))
			path.append(Vector2(39.2, 0.0))
	# Straight clicks across camp can catch a tent. Step around it.
	var cursor = start if path.is_empty() else path[path.size() - 1]
	for _i in 4:
		var tent = _tent_on_segment(cursor, dest)
		if tent.x == INF:
			break
		var dir = dest - cursor
		if dir.length() < 0.05:
			break
		var side = Vector2(-dir.y, dir.x).normalized()
		var left = tent + side * 2.35
		var right = tent - side * 2.35
		var pick = left
		if blocked(left.x, left.y) or (not blocked(right.x, right.y) and cursor.distance_to(right) < cursor.distance_to(left)):
			pick = right
		if blocked(pick.x, pick.y):
			break
		path.append(pick)
		cursor = pick
	path.append(dest)
	auto = false

func _crosses_river(a: Vector2, b: Vector2) -> bool:
	if (a.x <= 40.0 and b.x >= 48.0) or (a.x >= 48.0 and b.x <= 40.0):
		return true
	for i in 10:
		var p = a.lerp(b, float(i) / 9.0)
		if p.x > 40.0 and p.x < 48.0 and abs(p.y) > BRIDGE_HALF:
			return true
	return false

func _slide_to_bridge(ent: Dictionary, step: float) -> void:
	# Walking into the water slides along the bank onto the bridge deck.
	var reach = max(step, 0.08)
	var toward = 0.0 if abs(ent.z) <= reach else ent.z - sign(ent.z) * reach
	if not blocked(ent.x, toward):
		ent.z = toward

func try_move(ent: Dictionary, dx: float, dz: float) -> void:
	var next_x = ent.x + dx
	if not blocked(next_x, ent.z):
		ent.x = next_x
	elif ent.has("potions") and in_river(next_x, ent.z):
		_slide_to_bridge(ent, abs(dx))
	var next_z = ent.z + dz
	if not blocked(ent.x, next_z):
		ent.z = next_z
	elif ent.has("potions") and in_river(ent.x, next_z):
		_slide_to_bridge(ent, abs(dz))

func cast(id: String) -> bool:
	if mode != "playing" or dialogue != "" or craft_open:
		return false
	if cooldowns.get(id, 0.0) > 0.0:
		if id == "dash" and (notices.is_empty() or notices[0].text != "Veilstep is still recovering. Step out of the red circle."):
			notice("Veilstep is still recovering. Step out of the red circle.")
		return false
	if id == "potion":
		if player.potions <= 0 or player.hp >= player.max_hp:
			return false
		player.potions -= 1
		player.hp = min(player.max_hp, player.hp + 50.0)
		cooldowns.potion = 8.0
		float_text(player.x, player.z, "+50", Color(0.74, 0.88, 0.68))
		grant_skill("endurance", 4)
		return true
	var costs = {"slash": 0.0, "fire": 18.0, "mend": 25.0, "dash": 12.0}
	var cds = {"slash": 0.6, "fire": 3.0, "mend": 10.0, "dash": 1.8}
	if not costs.has(id):
		return false
	if player.energy < costs[id]:
		notice("Not enough focus. It regenerates while you fight.")
		return false
	if id == "slash" and progress.style == "ranged":
		return _shoot()
	if id == "slash" and progress.style == "fire" and player.energy >= 18.0 and cooldowns.fire <= 0.0:
		return cast("fire")
	if id == "slash" or id == "fire":
		var reach = 2.4 if id == "slash" else 12.0
		var e = enemy_by_id(target_id)
		if e.is_empty() or e.dead or dist(player.x, player.z, e.x, e.z) > reach:
			e = nearest_enemy(reach)
		if e.is_empty() or dist(player.x, player.z, e.x, e.z) > reach:
			if id == "fire":
				notice("Select an enemy within Firebrand range.")
			return false
		player.face = atan2(e.x - player.x, e.z - player.z)
		target_id = e.id
		if id == "fire":
			var first = heat < 1.0
			heat = min(100.0, heat + 18.0)
			fire_fx = {"x": player.x, "z": player.z, "tx": e.x, "tz": e.z, "life": 0.72, "span": 0.72}
			if first:
				notice("Forbidden fire raises suspicion. Later casts hit harder. At 60, strikes against you hit harder.", "danger")
			_hit_enemy(e, fire_power(), true)
			grant_skill("fire", 10)
		else:
			slash_fx = 0.18
			_hit_enemy(e, stats_atk(), false)
			heat = max(0.0, heat - 2.0)
			grant_skill("swordplay", 8)
	elif id == "mend":
		if player.hp >= player.max_hp:
			return false
		player.hp = min(player.max_hp, player.hp + 38.0)
		float_text(player.x, player.z, "+38", Color(0.74, 0.88, 0.68))
		grant_skill("endurance", 6)
	elif id == "dash":
		player.dash = 0.16
		player.evade = 0.72 + (progress.level_of("stealth") - 1) * 0.04
		path.clear()
		auto = false
		float_text(player.x, player.z, "VEILSTEP", Color(0.84, 0.95, 1.0))
		grant_skill("stealth", 10)
	player.energy -= costs[id]
	cooldowns[id] = cds[id]
	return true

func set_style(next: String) -> void:
	if next != "melee" and next != "ranged" and next != "fire":
		return
	if next == "ranged" and str(progress.worn.bow) == "":
		notice("Equip a bow before using the ranged style.")
		return
	progress.style = next
	gear_dirty = true
	dirty = true
	notice("%s style." % next.capitalize())

func wear_gear(id: String) -> bool:
	if not progress.can_wear(id):
		var piece = progress.gear(id)
		if piece.is_empty():
			return false
		notice("%s needs %s %d." % [piece.name, progress.SKILL_NAMES[piece.skill], int(piece.need)])
		return false
	if not progress.wear(id):
		notice("You do not have that piece.")
		return false
	_refresh_vitals(false)
	gear_dirty = true
	dirty = true
	notice("Wearing %s." % progress.gear(id).name, "gold")
	return true

func _shoot() -> bool:
	if str(progress.worn.bow) == "":
		notice("Equip a bow to shoot.")
		return false
	var reach = 11.0
	var e = enemy_by_id(target_id)
	if e.is_empty() or e.dead or dist(player.x, player.z, e.x, e.z) > reach:
		e = nearest_enemy(reach)
	if e.is_empty() or dist(player.x, player.z, e.x, e.z) > reach:
		notice("Select an enemy within bow range.")
		return false
	player.face = atan2(e.x - player.x, e.z - player.z)
	target_id = e.id
	arrow_fx = {"x": player.x, "z": player.z, "tx": e.x, "tz": e.z, "life": 0.62, "span": 0.62}
	_hit_enemy(e, stats_bow(), false)
	grant_skill("archery", 8)
	heat = max(0.0, heat - 1.0)
	player.energy -= 0.0
	cooldowns.slash = 0.85
	return true

func _damage_mult(e: Dictionary) -> float:
	if e.type != "arbiter":
		return 1.0
	return 1.5 if e.recovery > 0.0 else 0.4

func _hit_enemy(e: Dictionary, amount: float, fire: bool) -> void:
	amount = round(amount * _damage_mult(e))
	e.hp -= amount
	e.aggro = true
	combat = 4.0
	e.anim = "hit"
	float_text(e.x, e.z, str(int(amount)), Color(1.0, 0.67, 0.39) if fire else Color(1.0, 0.94, 0.8))
	shake = max(shake, 0.18 if fire else 0.1)
	if e.hp <= 0.0:
		_kill(e, fire, progress.style == "ranged" and not fire)

func _kill(e: Dictionary, fire := false, bow := false) -> void:
	e.dead = true
	e.hp = 0.0
	e.windup = 0.0
	e.mark = {}
	e.aggro = false
	e.anim = "death"
	var xp = 18 if e.type == "wolf" else 120
	var coins = 7 if e.type == "wolf" else 45
	player.coins += coins
	player.xp += xp
	var skill = "fire" if fire else ("archery" if bow else "swordplay")
	grant_skill(skill, 12 if e.type == "wolf" else 28)
	float_text(e.x, e.z, "+%d XP" % xp, Color(0.91, 0.81, 0.51))
	dirty = true
	if target_id == e.id:
		target_id = ""
		auto = false
	if e.id == "arbiter":
		quests.arbiter_dead = true
		quests.complete = true
		mode = "won"
		notice("The Conclave road is open.", "gold")

func _hurt(amount: float) -> void:
	if player.dash > 0.0 or player.evade > 0.0:
		float_text(player.x, player.z, "Evaded", Color(0.84, 0.95, 1.0))
		grant_skill("stealth", 6)
		return
	if heat >= 60.0:
		amount *= 1.15
	amount *= 1.0 - progress.armor_guard()
	amount = round(amount)
	player.hp = max(0.0, player.hp - amount)
	combat = 5.0
	shake = max(shake, 0.28)
	float_text(player.x, player.z, "-%d" % int(amount), Color(1.0, 0.55, 0.49))
	grant_skill("endurance", 6)
	if player.hp <= 0.0:
		mode = "fallen"
		auto = false
		path.clear()
		notice("Ash has fallen. Rest returns you to the hearth.")

func in_danger(mark: Dictionary) -> bool:
	if mark.is_empty():
		return false
	var pad := 0.35
	if mark.get("shape", "circle") == "lane":
		var ax = mark.x
		var az = mark.z
		var dx = cos(mark.angle) * mark.length
		var dz = sin(mark.angle) * mark.length
		var t = clamp(((player.x - ax) * dx + (player.z - az) * dz) / max(0.001, dx * dx + dz * dz), 0.0, 1.0)
		var d = Vector2(player.x - ax - t * dx, player.z - az - t * dz).length()
		return d < mark.r + pad
	return dist(player.x, player.z, mark.x, mark.z) < mark.r + pad

func _wolf_plan(e: Dictionary) -> Dictionary:
	return {"x": player.x, "z": player.z, "r": 1.35, "shape": "circle", "name": "Wolf lunge", "hint": "Leave the marked ground", "duration": 0.7}

func _arbiter_plan(e: Dictionary) -> Dictionary:
	var sweep = (e.attack_index % 2) == 0
	var enraged = e.hp < e.max_hp * 0.5
	var range_m = dist(e.x, e.z, player.x, player.z)
	var mark = {
		"x": e.x if sweep and range_m < 6.5 else player.x,
		"z": e.z if sweep and range_m < 6.5 else player.z,
		"r": 4.2 if sweep else 2.4,
		"shape": "circle",
		"name": "Iron sweep" if sweep else "Judgment",
		"hint": "Back away from the boss" if sweep and range_m < 6.5 else "Leave the marked ground",
		"duration": 1.0 if enraged else 1.25,
	}
	if enraged and not sweep:
		mark = {
			"x": e.x, "z": e.z, "r": 0.85, "length": 12.0,
			"angle": atan2(player.z - e.z, player.x - e.x),
			"shape": "lane", "name": "Crossing lane",
			"hint": "Sidestep the Arbiter's lane", "duration": 1.0,
		}
	return mark

func _update_enemy(e: Dictionary, dt: float) -> void:
	if e.dead:
		return
	e.wait = max(0.0, e.wait - dt)
	e.recovery = max(0.0, e.recovery - dt)
	var reach = 7.5 if e.type == "arbiter" else 6.2
	if not in_sanctuary() and dist(e.x, e.z, player.x, player.z) < reach:
		e.aggro = true
	if in_sanctuary() and e.aggro and e.type != "arbiter":
		e.aggro = false
		e.x = e.home_x
		e.z = e.home_z
		e.windup = 0.0
		e.mark = {}
		return
	if not e.aggro:
		e.anim = "idle"
		if e.hp < e.max_hp:
			e.hp = min(e.max_hp, e.hp + dt)
		return
	var leash = 16.0 if e.type == "wolf" else 18.0
	if dist(player.x, player.z, e.home_x, e.home_z) > leash or (in_sanctuary() and e.type != "arbiter"):
		e.aggro = false
		e.x = e.home_x
		e.z = e.home_z
		e.windup = 0.0
		e.mark = {}
		return
	combat = max(combat, 1.0)
	if e.windup > 0.0:
		e.anim = "attack_windup"
		e.windup = max(0.0, e.windup - dt)
		if e.windup <= 0.0:
			e.anim = "attack_strike"
			var dodged = not e.mark.is_empty() and not in_danger(e.mark)
			if not e.mark.is_empty() and in_danger(e.mark):
				var atk = 8.0 if e.type == "wolf" else 72.0
				if e.type == "arbiter" and e.hp < e.max_hp * 0.5:
					atk += 10.0
				_hurt(atk)
			elif dodged:
				float_text(player.x, player.z, "Evaded", Color(0.84, 0.95, 1.0))
				grant_skill("stealth", 6)
			e.mark = {}
			var opening = e.type == "arbiter"
			e.recovery = 2.4 if opening else (1.7 if dodged else 0.0)
			e.wait = 2.4 if opening else (1.7 if dodged else 1.25)
		return
	if e.recovery > 0.0:
		e.anim = "idle"
		return
	var speed = 3.15 if e.type == "wolf" else 2.55
	if e.type == "arbiter" and e.hp < e.max_hp * 0.5:
		speed *= 1.3
	var d = dist(e.x, e.z, player.x, player.z)
	var stop = 2.0 if e.type == "wolf" else 3.2
	if d > stop:
		var nx = (player.x - e.x) / max(d, 0.001)
		var nz = (player.z - e.z) / max(d, 0.001)
		try_move(e, nx * speed * dt, nz * speed * dt)
		e.face = atan2(nx, nz)
		e.anim = "run"
	else:
		e.anim = "idle"
		e.face = atan2(player.x - e.x, player.z - e.z)
	if d <= stop + 0.4 and e.wait <= 0.0:
		e.mark = _arbiter_plan(e) if e.type == "arbiter" else _wolf_plan(e)
		e.windup = e.mark.duration
		e.attack_index += 1
		e.anim = "attack_windup"

func combat_readout() -> Dictionary:
	var threat := {}
	for e in enemies:
		if e.dead or not e.aggro:
			continue
		if e.windup > 0.0 or e.recovery > 0.0 or e.type == "arbiter":
			if threat.is_empty() or (e.windup > 0.0 and in_danger(e.mark)):
				threat = e
	if threat.is_empty():
		return {}
	if threat.windup > 0.0 and not threat.mark.is_empty():
		var clear = not in_danger(threat.mark)
		return {
			"tone": "danger",
			"title": threat.mark.get("name", "Incoming strike"),
			"text": "%s · %s · %.1fs" % [
				"Arbiter of the Crossing" if threat.type == "arbiter" else "Ash wolf",
				"You are clear" if clear else threat.mark.get("hint", "Leave the red circle"),
				threat.windup,
			],
			"progress": threat.windup / max(0.01, threat.mark.get("duration", 0.7)),
		}
	if threat.type == "arbiter" and threat.recovery > 0.0:
		# The percent sign must be escaped. Godot treats "% d" in "50% damage" as a format directive.
		return {"tone": "opening", "title": "Opening — strike now", "text": "Arbiter of the Crossing · +50%% damage · %.1fs" % threat.recovery, "progress": threat.recovery / 2.4}
	if threat.type == "arbiter":
		var enraged = threat.hp < threat.max_hp * 0.5
		return {"tone": "guarded", "title": "Enraged · quicker attacks" if enraged else "Guard raised", "text": "Arbiter of the Crossing · Evade, then attack the opening.", "progress": 0.0}
	return {}

func tick(dt: float, input: Dictionary) -> void:
	if mode != "playing" or dialogue != "" or craft_open:
		return
	# Keep real time when a phone hitch drops below 20 fps. A 50 ms cap made
	# movement and combat run in slow motion on those frames.
	dt = min(dt, 0.1)
	time += dt
	for k in cooldowns.keys():
		cooldowns[k] = max(0.0, cooldowns[k] - dt)
	player.evade = max(0.0, player.evade - dt)
	combat = max(0.0, combat - dt)
	player.energy = min(FOCUS_MAX, player.energy + dt * FOCUS_REGEN)
	if combat <= 0.0:
		player.hp = min(player.max_hp, player.hp + dt * 3.0)
	heat = max(0.0, heat - dt * (4.0 if combat > 0.0 else 3.0))
	slash_fx = max(0.0, slash_fx - dt)
	if not arrow_fx.is_empty():
		arrow_fx.life -= dt
		if arrow_fx.life <= 0.0:
			arrow_fx = {}
	if not fire_fx.is_empty():
		fire_fx.life -= dt
		if fire_fx.life <= 0.0:
			fire_fx = {}
	shake = max(0.0, shake - dt)
	for f in floats:
		f.life -= dt
	floats = floats.filter(func(f): return f.life > 0.0)
	notices = notices.filter(func(n): return n.until > time)

	var dx = float(input.get("move_x", 0.0))
	var dz = float(input.get("move_z", 0.0))
	if dx == 0.0 and dz == 0.0:
		dx = (1.0 if input.get("right", false) else 0.0) - (1.0 if input.get("left", false) else 0.0)
		dz = (1.0 if input.get("down", false) else 0.0) - (1.0 if input.get("up", false) else 0.0)
	player.moving = false
	if dx != 0.0 or dz != 0.0:
		player.face = atan2(dx, dz)
		path.clear()
		auto = false
	if player.dash > 0.0:
		try_move(player, sin(player.face) * DASH_SPEED * dt, cos(player.face) * DASH_SPEED * dt)
		player.dash = max(0.0, player.dash - dt)
		player.moving = true
	elif dx != 0.0 or dz != 0.0:
		var n = Vector2(dx, dz).normalized()
		try_move(player, n.x * PLAYER_SPEED * dt, n.y * PLAYER_SPEED * dt)
		player.moving = true
	elif auto:
		var e = enemy_by_id(target_id)
		if not e.is_empty() and not e.dead:
			player.face = atan2(e.x - player.x, e.z - player.z)
			var d = dist(player.x, player.z, e.x, e.z)
			var hold = 8.4 if progress.style == "ranged" else (10.0 if progress.style == "fire" else 2.1)
			if d > hold:
				try_move(player, sin(player.face) * PLAYER_SPEED * dt, cos(player.face) * PLAYER_SPEED * dt)
				player.moving = true
			else:
				cast("slash")
	elif path.size() > 0:
		var nxt: Vector2 = path[0]
		var d = dist(player.x, player.z, nxt.x, nxt.y)
		if d < 0.25:
			path.pop_front()
		else:
			player.face = atan2(nxt.x - player.x, nxt.y - player.z)
			try_move(player, sin(player.face) * PLAYER_SPEED * dt, cos(player.face) * PLAYER_SPEED * dt)
			player.moving = true
	if input.get("attack", false):
		cast("slash")
	for e in enemies:
		_update_enemy(e, dt)
		if mode == "fallen":
			break
	if in_sanctuary() and not enemies.any(func(e): return e.aggro and not e.dead):
		combat = 0.0

func revive() -> void:
	mode = "playing"
	player.x = 0.0
	player.z = 2.4
	player.hp = player.max_hp
	player.energy = FOCUS_MAX
	combat = 0.0
	heat = 0.0
	target_id = ""
	auto = false
	path.clear()
	notices.clear()
	floats.clear()
	slash_fx = 0.0
	fire_fx = {}
	arrow_fx = {}
	shake = 0.0
	dialogue = ""
	craft_open = false
	for e in enemies:
		e.aggro = false
		e.windup = 0.0
		e.mark = {}
		e.recovery = 0.0
		e.anim = "idle"
		if not e.dead:
			e.x = e.home_x
			e.z = e.home_z
			e.hp = e.max_hp
	_refresh_vitals(true)
	notice("Iona pulls you back to the hearth.")
	dirty = true

func save_blob() -> Dictionary:
	var dead := []
	for e in enemies:
		if e.dead:
			dead.append(e.id)
	return {
		"quests": quests.duplicate(true),
		"coins": int(player.coins),
		"potions": int(player.potions),
		"x": player.x,
		"z": player.z,
		"dead": dead,
		"mode": mode,
	}

func load_blob(data: Dictionary) -> void:
	if data.is_empty():
		return
	if not progress.from_dict(data):
		return
	_refresh_vitals(true)
	var saved_quests = data.get("quests", {})
	if typeof(saved_quests) == TYPE_DICTIONARY:
		for key in quests.keys():
			if saved_quests.has(key):
				quests[key] = bool(saved_quests[key])
	player.coins = int(data.get("coins", 0))
	player.potions = int(data.get("potions", 3))
	player.x = float(data.get("x", 0.0))
	player.z = float(data.get("z", 2.4))
	var dead = data.get("dead", [])
	if typeof(dead) == TYPE_ARRAY:
		for e in enemies:
			if dead.has(e.id):
				e.dead = true
				e.hp = 0.0
				e.anim = "death"
	if quests.complete:
		mode = "won"
	dirty = false
