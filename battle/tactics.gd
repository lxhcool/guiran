extends RefCounted

const PLAYER := -1
const START_BP := 1
const MAX_BP := 5
const MAX_BOOST := 3
const ATTACK := {"name": "普攻", "tp": 0, "kind": "strike", "type": "剑", "hits": [9], "note": "剑属性。每级增幅增加一击。"}
const SWORD_SKILLS := [
	{"name": "回锋斩", "tp": 4, "kind": "double", "type": "剑", "hits": [6, 10], "note": "连续挥剑两次，可削两层剑弱点护盾。"},
	{"name": "重斩", "tp": 5, "kind": "cleave", "type": "剑", "hits": [19], "note": "一记重劈。适合在敌人破防后增幅施展。"},
	{"name": "横扫", "tp": 4, "kind": "sweep", "type": "剑", "hits": [9], "all": true, "note": "横扫所有敌人，逐个结算剑弱点。"},
	{"name": "压刃", "tp": 3, "kind": "bind", "type": "剑", "hits": [8], "weaken": true, "note": "命中后降低目标接下来两轮的伤害。"},
	{"name": "架剑", "tp": 3, "kind": "ward", "note": "架起剑势，减轻本轮及下一轮受到的伤害。"},
]
const RIVER_SKILLS := [
	{"name": "听潮斩", "tp": 3, "kind": "river", "type": "水", "hits": [16], "note": "单体水属性斩击，破防后可增幅输出。"},
	{"name": "漫堤", "tp": 4, "kind": "flood", "type": "水", "hits": [8], "all": true, "note": "水势漫过全场，同时击中所有敌人。"},
	{"name": "收缆", "tp": 2, "kind": "rope", "type": "剑", "hits": [5], "delay": true, "note": "打乱对手节奏，推迟尚未进行的行动与下轮行动。"},
	{"name": "回流", "tp": 4, "kind": "heal", "note": "恢复 13 HP。每级增幅额外恢复 5 HP。"},
	{"name": "清淤", "tp": 2, "kind": "cleanse", "note": "清除浸湿，并恢复少量 HP。"},
]

class Foe:
	var key: String
	var title: String
	var hp: int
	var max_hp: int
	var shield: int
	var max_shield: int
	var damage: int
	var speed: int
	var weaknesses: Array
	var wake_round := 0
	var delay_through := 0
	var weakened_through := 0

	func _init(data: Dictionary) -> void:
		key = data.key
		title = data.title
		hp = data.hp
		max_hp = hp
		shield = data.shield
		max_shield = shield
		damage = data.damage
		speed = data.speed
		weaknesses = data.weaknesses


var hero_hp := 40
var tp := 12
var bp := START_BP
var tonic := 0
var bonus := 0
var round := 1
var used_boost := false
var guarded := false
var priority_round := 0
var ward_through := 0
var wet_through := 0
var known: Dictionary
var foes: Array[Foe] = []
var order: Array[int] = []


static func encounter(health: int, damage: int, title: String, guard: bool, mixed: bool) -> Array:
	if guard:
		return [{"key": "crab", "title": title, "hp": health, "shield": 4, "damage": damage,
			"speed": 51, "weaknesses": ["剑", "水"]}]
	if mixed:
		return [{"key": "mossback", "title": title, "hp": 27, "shield": 2, "damage": 5,
			"speed": 33, "weaknesses": ["剑", "水"]}, river_skater()]
	return [{"key": "mossback", "title": title, "hp": health, "shield": 2, "damage": damage,
		"speed": 33, "weaknesses": ["剑", "水"]}]


static func river_skater() -> Dictionary:
	return {"key": "skater", "title": "溪跃蛙", "hp": 19, "shield": 1, "damage": 4,
		"speed": 61, "weaknesses": ["水"]}


func begin(data: Array) -> void:
	for entry in data:
		foes.append(Foe.new(entry))
	order = forecast(round)


func add_foe(data: Dictionary) -> void:
	foes.append(Foe.new(data))


func forecast(which_round: int, delay_preview := -2) -> Array[int]:
	var preview: Array[int] = []
	if hero_hp > 0:
		preview.append(PLAYER)
	for i in foes.size():
		var foe := foes[i]
		if foe.hp > 0 and (foe.shield > 0 or which_round >= foe.wake_round):
			preview.append(i)
	preview.sort_custom(func(a: int, b: int) -> bool:
		return _speed(a, which_round, delay_preview) > _speed(b, which_round, delay_preview)
	)
	return preview


func heavy_action(id: int, which_round: int) -> bool:
	return id >= 0 and foes[id].key == "crab" and which_round % 2 == 0


func _speed(id: int, which_round: int, delay_preview: int) -> int:
	if id == PLAYER:
		return 1000 if which_round == priority_round else 55
	var foe := foes[id]
	var initiative := 18 if heavy_action(id, which_round) else 0
	var delayed := id == delay_preview or which_round <= foe.delay_through
	return foe.speed + initiative - (45 if delayed else 0)


func current() -> int:
	return -2 if order.is_empty() else order[0]


func advance() -> void:
	order.pop_front()
	for i in range(order.size() - 1, -1, -1):
		var id := order[i]
		if id >= 0 and (foes[id].hp == 0 or foes[id].shield == 0):
			order.remove_at(i)
	if not order.is_empty() or hero_hp == 0 or all_defeated():
		return
	round += 1
	for foe in foes:
		if foe.shield == 0 and round >= foe.wake_round:
			foe.shield = foe.max_shield
	if not used_boost:
		bp = mini(MAX_BP, bp + 1)
	used_boost = false
	order = forecast(round)


func all_defeated() -> bool:
	return foes.all(func(foe: Foe) -> bool: return foe.hp <= 0)


func defend() -> void:
	guarded = true
	priority_round = round + 1


func spend(cost: int, boost: int) -> void:
	tp -= cost
	bp -= boost
	used_boost = boost > 0


func hit_list(action: Dictionary, boost: int) -> Array[int]:
	var hits: Array[int] = []
	for base in action.hits:
		var power: int = maxi(1, int(base) + bonus - (2 if wet_through >= round else 0))
		hits.append(roundi(power * (1.0 + boost * 0.38)) if action != ATTACK else power)
	if action == ATTACK:
		for i in boost:
			hits.append(hits[0])
	return hits


func hit_foe(index: int, raw: int, element: String, action: Dictionary) -> Dictionary:
	var foe := foes[index]
	if foe.hp <= 0:
		return {}
	var weak := element in foe.weaknesses
	var already_broken := foe.shield == 0
	if weak:
		var seen: Array = known.get(foe.key, [])
		if not element in seen:
			seen.append(element)
			known[foe.key] = seen
		if not already_broken:
			foe.shield -= 1
			if foe.shield == 0:
				foe.wake_round = round + 2
	var damage := mini(foe.hp, roundi(raw * (1.65 if already_broken else 1.0)))
	foe.hp -= damage
	if foe.hp == 0 or foe.shield == 0:
		order.erase(index)
	if action.get("weaken"):
		foe.weakened_through = round + 1
	if action.get("delay"):
		foe.delay_through = round + 1
		var at := order.find(index)
		if at > 0:
			order.remove_at(at)
			order.append(index)
	return {"damage": damage, "weak": weak, "broke": not already_broken and foe.shield == 0}


func foe_attack(index: int, heavy: bool) -> int:
	var foe := foes[index]
	var raw := foe.damage + (5 if heavy else 0)
	if foe.weakened_through >= round:
		raw = maxi(1, raw - 3)
	if guarded or ward_through >= round:
		raw = ceili(raw * 0.55)
	if foe.key == "skater" and round % 2 == 0:
		wet_through = round + 1
	var damage := mini(hero_hp, raw)
	hero_hp -= damage
	return damage
