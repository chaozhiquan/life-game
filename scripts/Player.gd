extends Node2D
## 主角：帧动画行走（站/迈左/站/迈右）+ 程序化呼吸/起伏，绝不静图滑行

var _target_h := 172.0
var _bob: Node2D
var _body: AnimatedSprite2D
var _moving: bool = false
var _speed_norm: float = 0.0
var _t: float = 0.0
var _facing: int = 1

func _init() -> void:
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/sprites/shadow.png")
	shadow.scale = Vector2(0.85, 0.85)
	shadow.position = Vector2(0, 4)
	shadow.modulate = Color(1, 1, 1, 0.7)
	add_child(shadow)
	_bob = Node2D.new()
	add_child(_bob)
	_body = AnimatedSprite2D.new()
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bob.add_child(_body)
	use_sprites("player", 172.0)

## 换一整套行走帧（童年 kid / 少年 teen / 成年 player），并按目标身高缩放
func use_sprites(prefix: String, target_h: float) -> void:
	_target_h = target_h
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	# 精灵图带透明边：取 4 帧不透明内容的并集区域统一裁剪，保证动画不抖、比例真实
	var raw: Array = []
	var union := Rect2i()
	var first := true
	for i in 4:
		var t: Texture2D = load("res://assets/sprites/%s_f%d.png" % [prefix, i])
		raw.append(t)
		var r := t.get_image().get_used_rect()
		if first:
			union = r
			first = false
		else:
			union = union.merge(r)
	var texs: Array = []
	for t in raw:
		var at := AtlasTexture.new()
		at.atlas = t
		at.region = Rect2(union)
		texs.append(at)
	frames.add_animation("idle")
	frames.add_frame("idle", texs[0])
	frames.set_animation_loop("idle", true)
	frames.add_animation("walk")
	for t in texs:
		frames.add_frame("walk", t)
	frames.set_animation_loop("walk", true)
	frames.set_animation_speed("walk", 8.0)
	_body.sprite_frames = frames
	var s := _target_h / float(union.size.y)
	_body.scale = Vector2(s, s)
	_body.centered = true
	_body.position = Vector2(0, -_target_h * 0.5)
	_body.play("idle")

func set_moving(moving: bool, speed_norm: float = 0.0) -> void:
	_moving = moving
	_speed_norm = speed_norm
	if _moving:
		if _body.animation != "walk":
			_body.play("walk")
		_body.speed_scale = 0.7 + 0.9 * speed_norm
	else:
		if _body.animation != "idle":
			_body.play("idle")

func set_facing(dir: int) -> void:
	if dir != 0:
		_facing = dir

func _process(delta: float) -> void:
	_t += delta
	if _moving:
		# 行走起伏：脚步节奏的上下颠动 + 轻微前倾
		_bob.position.y = -absf(sin(_t * (7.0 + 5.0 * _speed_norm))) * 4.5
		_bob.rotation = sin(_t * (7.0 + 5.0 * _speed_norm)) * 0.02 * _facing
		_bob.scale = Vector2(_facing, 1.0)
	else:
		# 待机呼吸：身体极轻微缩放起伏
		_bob.position.y = sin(_t * 2.1) * 1.2
		_bob.rotation = 0.0
		_bob.scale = Vector2(_facing, 1.0 + sin(_t * 2.1) * 0.012)
