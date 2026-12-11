extends RefCounted

enum Step { OPENING, FITTING, REQUEST, DELIVER, REPORT, CRAFT, GATE, GUARDIAN, RETURN, COMPLETE }
enum Zone { VILLAGE, WOODS, SLUICE }

const MAX_HP := 40
const MAX_TP := 12
const HOME := Vector2(293, 279)
const APPRENTICE := "apprentice"
const SWORD := "sword"
const RIVER := "river"
const OUTFIT_NAMES := {APPRENTICE: "学徒服", SWORD: "剑士装", RIVER: "巡路服"}
const OBJECTIVES := [
	"去裁缝铺找兰姨",
	"到裁缝铺东边找齐叔，取旧护手",
	"去药铺找白芷，接下送药委托",
	"过东桥，把药箱交给林道工棚的岑叔",
	"回药铺，把收条交给白芷",
	"带着粗布和旧绳扣，在裁缝铺制作巡路服",
	"换上巡路服，到林道东头放下吊桥",
	"到旧闸桥头，赶走堵在那里的泥壳蟹",
	"回镇找白芷，报上旧路重新通行的消息",
	"第一幕完成 · 东路重新通行",
]
const RECIPES := {
	SWORD: {"detail": "旧护手", "use": "旧护手能把护卫练过的剑招织进新衣。"},
	RIVER: {"detail": "旧绳扣", "use": "巡路人的绳扣记着收缆的手法。"},
}
const WEAPONS := ["练习剑", "修好的河刀", "潮纹剑"]
const BONUSES := [0, 2, 4]

var opening_seen := false
var guardian_met := false
var step: Step = Step.OPENING
var zone: Zone = Zone.VILLAGE
var hp := MAX_HP
var tp := MAX_TP
var experience := 0
var coins := 0
var herbs := 0
var tonic := 0
var cloth := 0
var buckle := 0
var guard_hilt := 0
var outfit := APPRENTICE
var outfits: Array[String] = []
var unlocked_weapon := 0
var weapon := 0
var leaf_clasp := false
var clasp_equipped := false
var gathered: Dictionary = {}
var defeated: Dictionary = {}
var known_weaknesses: Dictionary = {}


func recipe_detail_count(id: String) -> int:
	return guard_hilt if id == SWORD else buckle


func can_make_outfit(id: String) -> bool:
	var eligible := (id == SWORD and step == Step.FITTING) or (id == RIVER and step == Step.CRAFT)
	return eligible and id not in outfits and cloth >= 1 and recipe_detail_count(id) >= 1


func make_outfit(id: String) -> bool:
	if not can_make_outfit(id):
		return false
	cloth -= 1
	if id == SWORD:
		guard_hilt -= 1
	else:
		buckle -= 1
	outfits.append(id)
	return true


func restore_vitals() -> void:
	hp = MAX_HP
	tp = MAX_TP


func load_file(path: String) -> Vector2:
	if not FileAccess.file_exists(path):
		return HOME
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return HOME
	var value: Variant = JSON.parse_string(file.get_as_text())
	if not value is Dictionary or value.get("version") != 2:
		return HOME
	var saved: Dictionary = value
	opening_seen = saved.get("opening_seen", false) == true
	guardian_met = saved.get("guardian_met", false) == true
	step = clampi(int(saved.get("step", 0)), 0, Step.COMPLETE) as Step
	zone = clampi(int(saved.get("zone", 0)), 0, Zone.SLUICE) as Zone
	hp = clampi(int(saved.get("hp", MAX_HP)), 1, MAX_HP)
	tp = clampi(int(saved.get("tp", MAX_TP)), 0, MAX_TP)
	experience = maxi(0, int(saved.get("experience", 0)))
	coins = maxi(0, int(saved.get("coins", 0)))
	herbs = maxi(0, int(saved.get("herbs", 0)))
	tonic = maxi(0, int(saved.get("tonic", 0)))
	cloth = maxi(0, int(saved.get("cloth", 0)))
	buckle = maxi(0, int(saved.get("buckle", 0)))
	guard_hilt = maxi(0, int(saved.get("guard_hilt", 0)))
	var stored_outfits: Variant = saved.get("outfits", [])
	if stored_outfits is Array:
		for item in stored_outfits:
			if item in [SWORD, RIVER] and item not in outfits:
				outfits.append(item)
	var wearing := str(saved.get("outfit", APPRENTICE))
	if wearing in outfits:
		outfit = wearing
	elif step >= Step.REQUEST and SWORD in outfits:
		outfit = SWORD
	unlocked_weapon = clampi(int(saved.get("unlocked_weapon", 0)), 0, 2)
	weapon = clampi(int(saved.get("weapon", 0)), 0, unlocked_weapon)
	leaf_clasp = saved.get("leaf_clasp", false) == true
	clasp_equipped = leaf_clasp and saved.get("clasp_equipped", false) == true
	gathered = _dictionary(saved.get("gathered"))
	defeated = _dictionary(saved.get("defeated"))
	known_weaknesses = _dictionary(saved.get("known_weaknesses"))
	if (zone == Zone.SLUICE and step < Step.GUARDIAN) or not saved.has("x") or not saved.has("y"):
		zone = Zone.VILLAGE
		return HOME
	return Vector2(clampf(float(saved.x), 30.0, 864.0), clampf(float(saved.y), 50.0, 550.0))


func save_file(path: String, at: Vector2) -> bool:
	var temporary := "%s.%d.tmp" % [path, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({
		"version": 2, "step": step, "zone": zone, "x": at.x, "y": at.y,
		"opening_seen": opening_seen, "guardian_met": guardian_met,
		"hp": hp, "tp": tp, "experience": experience, "coins": coins,
		"herbs": herbs, "tonic": tonic, "cloth": cloth, "buckle": buckle, "guard_hilt": guard_hilt,
		"outfit": outfit, "outfits": outfits, "weapon": weapon, "unlocked_weapon": unlocked_weapon,
		"leaf_clasp": leaf_clasp, "clasp_equipped": clasp_equipped,
		"gathered": gathered, "defeated": defeated, "known_weaknesses": known_weaknesses,
	}))
	file.close()
	if DirAccess.rename_absolute(temporary, path) == OK:
		return true
	DirAccess.remove_absolute(temporary)
	return false


func _dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
