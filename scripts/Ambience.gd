extends Node2D
## 环境生命感：光束尘埃漂移 / 蒸汽升腾 / 灯光呼吸闪烁——让静态场景图动起来，不再像一张照片

var _t: float = 0.0
var _motes: Array = [] # {spr, rect, speed, phase, size}
var _steams: Array = [] # {spr, rect, speed, phase}
var _glows: Array = [] # {spr, base_a, amp, speed, phase}
var _tex: Texture2D

func _init() -> void:
	_tex = load("res://assets/sprites/glow.png")

func _mk_sprite(tint: Color, px: float) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = _tex
	var w := float(_tex.get_width())
	spr.scale = Vector2(px / w, px / w)
	spr.modulate = tint
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(spr)
	return spr

## 一片区域里缓慢漂移的微粒（阳光里的灰尘、街上的浮尘）
func add_motes(rect: Rect2, count: int, tint: Color, px_min: float = 4.0, px_max: float = 10.0) -> void:
	for i in count:
		var px := randf_range(px_min, px_max)
		var spr := _mk_sprite(tint, px)
		var p := Vector2(randf_range(rect.position.x, rect.end.x), randf_range(rect.position.y, rect.end.y))
		spr.position = p
		_motes.append({"spr": spr, "rect": rect, "speed": randf_range(4.0, 11.0),
			"phase": randf() * TAU, "wob": randf_range(6.0, 16.0), "base": p,
			"a": tint.a * randf_range(0.5, 1.0)})

## 缓缓上升、淡入淡出的蒸汽（餐馆灶台、热水杯）
func add_steam(rect: Rect2, count: int, tint: Color) -> void:
	for i in count:
		var spr := _mk_sprite(tint, randf_range(16.0, 30.0))
		_steams.append({"spr": spr, "rect": rect, "speed": randf_range(14.0, 26.0),
			"phase": randf(), "x": randf_range(rect.position.x, rect.end.x)})

## 呼吸/闪烁的光晕（招牌灯、窗户光、站台灯）
func add_glow(pos: Vector2, px: float, tint: Color, base_a: float, amp: float, speed: float) -> void:
	var spr := _mk_sprite(Color(tint.r, tint.g, tint.b, base_a), px)
	spr.position = pos
	_glows.append({"spr": spr, "base_a": base_a, "amp": amp, "speed": speed, "phase": randf() * TAU})

func _process(delta: float) -> void:
	_t += delta
	for m in _motes:
		var spr: Sprite2D = m["spr"]
		var base: Vector2 = m["base"]
		base.x += float(m["speed"]) * delta
		var rect: Rect2 = m["rect"]
		if base.x > rect.end.x:
			base.x = rect.position.x
			base.y = randf_range(rect.position.y, rect.end.y)
		m["base"] = base
		var ph: float = m["phase"]
		spr.position = base + Vector2(sin(_t * 0.6 + ph) * float(m["wob"]), cos(_t * 0.45 + ph * 1.7) * float(m["wob"]) * 0.6)
		var tw := 0.75 + 0.25 * sin(_t * 1.3 + ph * 2.3)
		spr.modulate.a = float(m["a"]) * tw
	for s in _steams:
		var spr2: Sprite2D = s["spr"]
		var rect2: Rect2 = s["rect"]
		var life: float = fmod(_t * float(s["speed"]) / rect2.size.y + float(s["phase"]), 1.0)
		spr2.position = Vector2(float(s["x"]) + sin(_t * 1.1 + float(s["phase"]) * 9.0) * 10.0,
			rect2.end.y - life * rect2.size.y)
		spr2.modulate.a = sin(life * PI) * 0.30
		var grow := 0.8 + life * 0.9
		var w := float(_tex.get_width())
		var base_px := 22.0
		spr2.scale = Vector2(base_px * grow / w, base_px * grow / w)
	for g in _glows:
		var spr3: Sprite2D = g["spr"]
		spr3.modulate.a = float(g["base_a"]) + sin(_t * float(g["speed"]) + float(g["phase"])) * float(g["amp"])
