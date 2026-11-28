extends Node
## AM autoload: 背景音乐 + 音效（读 GS.settings 生效）

var _music: AudioStreamPlayer
var _sfx_pool: Array = []
var _sfx_idx: int = 0
var _streams: Dictionary = {}

func _ready() -> void:
	_music = AudioStreamPlayer.new()
	_music.bus = "Master"
	add_child(_music)
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	for n in ["bgm", "click", "pop", "coin", "sleep", "door", "success", "step", "heartbeat", "cry"]:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	if _streams.has("bgm"):
		_music.stream = _streams["bgm"]
		_music.finished.connect(_on_music_finished)

func _on_music_finished() -> void:
	if bool(GS.settings.get("music", true)):
		_music.play()

func apply_music() -> void:
	if bool(GS.settings.get("music", true)):
		if not _music.playing:
			_music.play()
	else:
		_music.stop()

func sfx(name: String, vol_db: float = 0.0) -> void:
	if not bool(GS.settings.get("sfx", true)):
		return
	if not _streams.has(name):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _streams[name]
	p.volume_db = vol_db
	p.play()

func vibrate(ms: int = 30) -> void:
	if bool(GS.settings.get("vibrate", true)):
		Input.vibrate_handheld(ms)
