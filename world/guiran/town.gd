extends Node2D

const Point = preload("res://world/field_point.gd")
const ROOMS := {
	&"outside": preload("res://world/guiran/streets.tscn"),
	&"home": preload("res://world/guiran/home.tscn"),
	&"clothes": preload("res://world/guiran/clothes.tscn"),
	&"forge": preload("res://world/guiran/forge.tscn"),
	&"goods": preload("res://world/guiran/goods.tscn"),
	&"diner": preload("res://world/guiran/diner.tscn"),
	&"chief": preload("res://world/guiran/chief.tscn"),
	&"neighbor": preload("res://world/guiran/neighbor.tscn"),
	&"shed": preload("res://world/guiran/shed.tscn"),
	&"forest": preload("res://world/guiran/forest_edge.tscn"),
}
const TITLES := {
	&"outside": "归岚村", &"home": "兄妹家", &"clothes": "服装店",
	&"forge": "铁匠铺", &"goods": "杂货铺", &"diner": "小饭馆",
	&"chief": "村长家", &"forest": "初始之森 · 林口",
	&"neighbor": "阿榆家", &"shed": "果园工棚",
}
const SAVE := "user://guiran-town-playtest.cfg"
const FRESH_STOCK := {"coins": 30, "cloth": 2, "ore": 0, "tools": 0, "antidote": 0, "tag": 0}
const TEXT := {
	&"family": ["妹妹", "钥匙放回窗台了。出门往东，上石阶后看见晾布就往里走，服装店在那个小院里。"],
	&"letter": ["门边的留言", "把换下来的湿靴留在门口。昨晚晾起来的那双已经干了。"],
	&"tailor": ["服装店店主", "看中哪套就先买它的图纸。布料和图纸备齐后，把它们带到右边的裁衣台。"],
	&"smith": ["铁叔", "出村要挖东西就带把铁铲。架上的矿石都是普通货，深处出来的石头可就要自己去找了。"],
	&"grocer": ["杂货铺店主", "解毒药在柜台左边。回村要是赶时间，另一边的回城符也能带上。"],
	&"host": ["阿梅", "今早的炖菜一直温着。去林子回来饿了，坐靠窗那张桌，我给你们盛两碗。"],
	&"record": ["村务簿", "林边标杆新漆了白边。若发现标杆歪斜，可来村长家报一声。"],
	&"market": ["果摊摊主", "果子刚从坡下挑上来。想挑甜的，就看看右边那筐。"],
	&"lane_sign": ["住家巷", "上石阶往井边和服装店。沿低处的巷子往东，经过果园也能到饭馆。"],
	&"mending": ["阿榆", "我把上次借的篮子放你们家门边了。提手换了根新藤，往后装重些也没事。"],
	&"neighbor_quilt": ["拼布被", "被角缝着一小块褪色的花布，和院里晾着的围裙是同一种布。"],
	&"neighbor_mending": ["阿榆", "明早来拿补好的围裙吧。左边口袋的线也快断了，我顺手缝一缝。"],
	&"shed_tools": ["工具架", "剪枝钳用油布裹着。短柄锄下挂着一张字条，谁借走了就记个名字。"],
	&"orchard_packing": ["分拣台", "红果和青果分开放着。已经装满的筐垫好了干草，等着送去东街。"],
	&"well": ["街角的井", "井沿磨得很光。木桶是新的，挂在侧面那支短钩上。"],
	&"guide": ["守门人", "出了村口跟着有白漆的木桩走。早晨路滑，林子里的松针容易盖住石阶。"],
	&"notice": ["公告板", "村务委托：查看林口的白漆标杆，回村长家报告。"],
}

@export var initial_arrival := &"start"

@onready var player = $Player
@onready var camera: Camera2D = $Player/Camera
@onready var follower: CharacterBody2D = $Sibling
@onready var field = $Interface/FieldPanel
@onready var title: Label = $Interface/Title
@onready var status: Label = $Interface/Status
@onready var prompt: PanelContainer = $Interface/Prompt
@onready var action: Label = $Interface/Prompt/Content/Action
@onready var mask: ColorRect = $Transition/Mask

var save_path := SAVE
var current := &"home"
var space: Node2D
var nearest: Point
var points: Array[Point] = []
var switching := false
var stock := FRESH_STOCK.duplicate()
var learned := false
var crafted := false
var wearing := false
var forest_checked := false
var reward_collected := false
var meal_ordered := false
var return_anchor := &"home"


func _ready() -> void:
	field.closed.connect(_unlock)
	_load()
	get_window().title = "归岚村"
	player.wear_outfit("river" if wearing else "apprentice")
	_place(&"outside", initial_arrival)


func _process(_delta: float) -> void:
	if switching or field.has_modal():
		return
	nearest = _closest()
	if nearest:
		if action.text != nearest.caption:
			action.text = nearest.caption
			prompt.reset_size()
		var sprite: Sprite2D = nearest.visual
		var rect := sprite.get_rect()
		var anchor := sprite.get_global_transform_with_canvas() * Vector2(rect.get_center().x, rect.position.y)
		prompt.position = (anchor - Vector2(prompt.size.x / 2.0, prompt.size.y + 7.0)).round()
		prompt.show()
	else:
		prompt.hide()


func _closest() -> Point:
	var result: Point
	var minimum := INF
	for point in points:
		var distance: float = player.position.distance_to(point.position)
		if distance < minf(point.reach, minimum) and _has_clear_path_to(point):
			minimum = distance
			result = point
	return result


func _has_clear_path_to(point: Point) -> bool:
	var start: Vector2 = player.global_position + Vector2(0, -3)
	var finish := point.global_position + Vector2(0, -3)
	if start.is_equal_approx(finish):
		return true
	var trace := PhysicsRayQueryParameters2D.create(start, finish, 1, [player.get_rid(), point.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(trace).is_empty()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or switching:
		return
	var key: Key = event.physical_keycode
	if field.dialogue.visible:
		if key == KEY_ESCAPE:
			field.after_dialogue = Callable()
			field.finish_dialogue()
		elif key == KEY_E or key == KEY_SPACE:
			field.advance()
		else:
			return
	elif key == KEY_E or key == KEY_SPACE:
		var point := _closest()
		if not point:
			return
		_use(point.interaction_id)
	else:
		return
	get_viewport().set_input_as_handled()


func _use(id: StringName) -> void:
	if ROOMS.has(id) and current == &"outside":
		return_anchor = id
		_travel(id, &"arrival")
		return
	if id == &"leave":
		_travel(&"outside", return_anchor)
		return
	if TEXT.has(id):
		_tell(TEXT[id][0], TEXT[id][1])
		return
	match id:
		&"bed":
			_tell("兄妹家", "两人在家吃了点东西，休息过后可以重新出门。", func():
				meal_ordered = false
				_save(), "休息")
		&"wardrobe":
			if not crafted:
				_tell("衣柜", "柜子里挂着兄妹的日常外套。做好的职业服会收在这里。")
			else:
				var new_outfit := "日常服" if wearing else "巡路服"
				_tell("衣柜", "要换上%s吗？" % new_outfit, func():
					wearing = not wearing
					player.wear_outfit("river" if wearing else "apprentice")
					_save(), "换上%s" % new_outfit)
		&"blueprint":
			if learned:
				_tell("图纸架", "巡路服图纸已收进图纸夹。")
			else:
				_buy("巡路服图纸", 12, func(): learned = true)
		&"sew":
			if crafted:
				_tell("裁衣台", "做好的巡路服已经送回家。在衣柜前可以换上。")
			elif not learned or stock.cloth < 2:
				_tell("裁衣台", "制作巡路服需要对应图纸与两卷布。")
			else:
				_tell("裁衣台", "用两卷布做一套巡路服？", func():
					stock.cloth -= 2
					crafted = true
					_save(), "制作巡路服")
		&"pickaxe":
			if stock.tools:
				_tell("工具架", "你们已有一把采集用的铁铲。")
			else:
				_buy("铁铲", 8, func(): stock.tools += 1)
		&"ore":
			_buy("基础矿石", 4, func(): stock.ore += 1)
		&"antidote":
			_buy("解毒药", 4, func(): stock.antidote += 1)
		&"return_tag":
			_buy("回城符", 6, func(): stock.tag += 1)
		&"food":
			if meal_ordered:
				_tell("饭桌", "炖菜还冒着热气。等吃完这碗再添。")
			else:
				_buy("两碗炖菜", 5, func(): meal_ordered = true)
		&"trail":
			if not forest_checked:
				forest_checked = true
				_save()
			_tell("林口标杆", "标杆歪了，底下的土也松了。可以回村长家报信。")
		&"mayor":
			if reward_collected:
				_tell("村长", "我叫人去把松动的标杆埋紧了。你们从林里回来，就不用在岔口猜方向。")
			elif forest_checked:
				_tell("村长", "歪得那么厉害？幸好你们看见了。我让人带把铲过去。辛苦了，这是委托的八个铜币。", func():
					stock.coins += 8
					reward_collected = true
					_save(), "领取报酬")
			else:
				_tell("村长", "去看看林口那根白漆标杆。我从果园回来时见它有些歪，你们俩回来跟我说一声。")


func _buy(item: String, price: int, receive: Callable) -> void:
	if stock.coins < price:
		_tell("铜币不足", "%s需要%d铜币。手头还有%d铜币。" % [item, price, stock.coins])
		return
	_tell(item, "价格 %d 铜币，手头有 %d 铜币。" % [price, stock.coins], func():
		stock.coins -= price
		receive.call()
		_save()
		field.notify("已购入%s" % item), "支付 %d 铜币" % price)


func _tell(who: String, line: String, on_confirm := Callable(), confirm := "完成") -> void:
	player.set_walking_enabled(false)
	prompt.hide()
	# Escape closes a purchase without invoking the confirmation callback.
	field.tell(who, [line], on_confirm, false, confirm)


func _unlock() -> void:
	if not switching:
		player.set_walking_enabled(true)


func _travel(target: StringName, marker: StringName) -> void:
	switching = true
	prompt.hide()
	player.set_walking_enabled(false)
	await create_tween().tween_property(mask, "color:a", 1.0, 0.14).finished
	_place(target, marker)
	await create_tween().tween_property(mask, "color:a", 0.0, 0.18).finished
	switching = false
	_unlock()


func _place(target: StringName, marker: StringName) -> void:
	if space:
		remove_child(space)
		space.queue_free()
	current = target
	space = _room_scene(target).instantiate()
	add_child(space)
	move_child(space, 0)
	points.clear()
	nearest = null
	for node in space.get_node("Points").get_children():
		points.append(node)
	var arrivals := space.get_node("Arrivals")
	var spawn := arrivals.get_node(NodePath(String(marker))) as Marker2D
	player.position = spawn.position
	follower.reset_following(spawn.position, target != &"home")
	var outdoor := target == &"outside"
	camera.position = Vector2(0, -26) if outdoor else Vector2.ZERO
	var bounds := Vector2(640, 360)
	if outdoor:
		var ground := space.get_node("Ground") as Sprite2D
		bounds = ground.get_rect().size * ground.scale.abs()
	camera.limit_right = int(bounds.x)
	camera.limit_bottom = int(bounds.y)
	camera.reset_smoothing()
	camera.force_update_scroll()
	title.text = TITLES[target]
	_update_status()


func _room_scene(target: StringName) -> PackedScene:
	return ROOMS[target]


func _update_status() -> void:
	status.text = "%d 铜币" % stock.coins


func _save() -> void:
	var file := ConfigFile.new()
	for key in stock:
		file.set_value("supplies", key, stock[key])
	file.set_value("wardrobe", "learned", learned)
	file.set_value("wardrobe", "crafted", crafted)
	file.set_value("wardrobe", "wearing", wearing)
	file.set_value("exploration", "marker", forest_checked)
	file.set_value("exploration", "rewarded", reward_collected)
	file.set_value("exploration", "meal", meal_ordered)
	var error := file.save(save_path)
	if error != OK:
		field.notify("无法写入归岚村存档")
	_update_status()


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(save_path) != OK:
		return
	for key in stock:
		stock[key] = maxi(0, int(file.get_value("supplies", key, stock[key])))
	learned = file.get_value("wardrobe", "learned", false) == true
	crafted = file.get_value("wardrobe", "crafted", false) == true
	wearing = crafted and file.get_value("wardrobe", "wearing", false) == true
	forest_checked = file.get_value("exploration", "marker", false) == true
	reward_collected = file.get_value("exploration", "rewarded", false) == true
	meal_ordered = file.get_value("exploration", "meal", false) == true
