extends Node2D
## 街道背景行人：沿街往返走动 + 步伐颠动，让街道有活人

var _dir: int = 1
var _speed: float = 40.0
var _x0: float = 100.0
var _x1: float = 2200.0
var _t: float = 0.0
var _bob: Node2D
var _spr: Sprite2D

func setup(tex_path: String, target_h: float, x0: float, x1: float, speed: float, start_dir: int) -> void:
	_x0 = x0
	_x1 = x1
	_speed = speed
	_dir = start_dir
	_t = randf() * 10.0
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/sprites/shadow.png")
	shadow.scale = Vector2(0.7, 0.7)
	shadow.position = Vector2(0, 4)
	shadow.modulate = Color(1, 1, 1, 0.5)
	add_child(shadow)
	_bob = Node2D.new()
	add_child(_bob)
	_spr = Sprite2D.new()
	var tex: Texture2D = load(tex_path)
	var used := tex.get_image().get_used_rect()
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(used)
	_spr.texture = at
	var s := target_h / float(used.size.y)
	_spr.scale = Vector2(s * float(_dir), s)
	_spr.centered = true
	_spr.position = Vector2(0, -target_h * 0.5)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bob.add_child(_spr)

func _process(delta: float) -> void:
	_t += delta
	position.x += float(_dir) * _speed * delta
	if position.x > _x1:
		_dir = -1
	elif position.x < _x0:
		_dir = 1
	if _spr:
		var s := absf(_spr.scale.x)
		_spr.scale.x = s * float(_dir)
	_bob.position.y = -absf(sin(_t * 6.4)) * 3.2
