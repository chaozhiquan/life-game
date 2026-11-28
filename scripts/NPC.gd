extends Node2D
## NPC：像素小人 + 名牌 + 待机呼吸浮动 + 可选剧情标记

var npc_id: String = ""
var display_name: String = ""
var _bob: Node2D
var _marker: Label
var _t: float = 0.0
var _phase: float = 0.0
var _marker_base_y: float = 0.0

func setup(p_id: String, p_name: String, tex_path: String, target_h: float = 172.0, flip: bool = false) -> void:
	npc_id = p_id
	display_name = p_name
	_phase = float(abs(hash(p_id)) % 100) / 100.0 * TAU
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/sprites/shadow.png")
	shadow.scale = Vector2(0.8, 0.8)
	shadow.position = Vector2(0, 4)
	shadow.modulate = Color(1, 1, 1, 0.65)
	add_child(shadow)
	_bob = Node2D.new()
	add_child(_bob)
	var spr := Sprite2D.new()
	var tex: Texture2D = load(tex_path)
	# 立绘带大量透明边：按不透明内容区域裁剪后再缩放，否则人物会明显偏小
	var used := tex.get_image().get_used_rect()
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(used)
	spr.texture = at
	var s := target_h / float(used.size.y)
	spr.scale = Vector2(s * (-1.0 if flip else 1.0), s)
	spr.centered = true
	spr.position = Vector2(0, -target_h * 0.5)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bob.add_child(spr)
	var lb := Label.new()
	lb.text = p_name
	lb.add_theme_font_size_override("font_size", 21)
	lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	lb.add_theme_constant_override("shadow_offset_x", 2)
	lb.add_theme_constant_override("shadow_offset_y", 2)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.position = Vector2(-70, -target_h - 40)
	lb.size = Vector2(140, 30)
	add_child(lb)
	_marker = Label.new()
	_marker.text = "!"
	_marker.add_theme_font_size_override("font_size", 34)
	_marker.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.position = Vector2(-20, -target_h - 86)
	_marker.size = Vector2(40, 40)
	_marker.visible = false
	_marker_base_y = -target_h - 86
	add_child(_marker)

func set_marker(v: bool) -> void:
	_marker.visible = v

func _process(delta: float) -> void:
	_t += delta
	if _bob:
		_bob.position.y = sin(_t * 1.9 + _phase) * 1.6
		_bob.scale.y = 1.0 + sin(_t * 1.9 + _phase) * 0.010
	if _marker and _marker.visible:
		_marker.position.y = _marker_base_y + sin(_t * 3.2) * 5.0
