class_name Coin
extends Area2D
## Optional collectible "crumb". Bobs gently in place; persists after being collected
## (also across deaths).

signal collected(coin: Coin)

@export var bob_height := 3.0
@export var bob_speed := 2.8

var taken := false
var _t := 0.0
var _base_x := 0.0
var _base_y := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	monitorable = false
	add_to_group("coins")
	_base_x = position.x
	_base_y = position.y
	_t = _base_x * 0.05
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if taken:
		return
	var owner_node := area.get_parent()
	if owner_node is Player and (owner_node as Player).alive:
		collect()


func collect() -> void:
	if taken:
		return
	taken = true
	set_deferred("monitoring", false)
	visible = false
	collected.emit(self)


func _process(delta: float) -> void:
	if taken:
		return
	_t += delta * bob_speed
	position.y = _base_y + sin(_t) * bob_height
	# subtle "shimmer": alternate scale to fake a coin spin glint
	var s := 1.0 + 0.06 * sin(_t * 2.3)
	sprite.scale = Vector2(s, 1.0 / s)
