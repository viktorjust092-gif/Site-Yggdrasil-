extends Node
var pool: Array = []
var pool3: Array = []
var mus: AudioStreamPlayer
var mus2: AudioStreamPlayer
var cur := ""
var cache := {}
var last := {}
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 14: var p := AudioStreamPlayer3D.new(); p.unit_size = 7; p.max_distance = 55; p.attenuation_filter_cutoff_hz = 9000; add_child(p); pool3.append(p)
	mus = AudioStreamPlayer.new(); mus2 = AudioStreamPlayer.new(); add_child(mus); add_child(mus2)
func st(n: String) -> AudioStream:
	if not cache.has(n): cache[n] = load("res://assets/snd/%s.ogg" % n)
	return cache[n]
func _ok(n: String) -> bool:
	var t := Time.get_ticks_msec()
	if t - int(last.get(n, -999)) < 35: return false
	last[n] = t; return true
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if not _ok(n): return
	var p: AudioStreamPlayer = pool.pop_front(); pool.append(p)
	p.stream = st(n); p.volume_db = vol + linear_to_db(maxf(.001, G.opt.sfx)); p.pitch_scale = pitch * randf_range(.96, 1.04); p.play()
func at(n: String, pos: Vector3, vol := 0.0, pitch := 1.0) -> void:
	if not _ok(n): return
	var p: AudioStreamPlayer3D = pool3.pop_front(); pool3.append(p)
	p.stream = st(n); p.global_position = pos; p.volume_db = vol + linear_to_db(maxf(.001, G.opt.sfx)); p.pitch_scale = pitch * randf_range(.94, 1.06); p.play()
func music(n: String) -> void:
	if n == cur: return
	cur = n
	var a := mus; mus = mus2; mus2 = a
	var s: AudioStreamOggVorbis = st("mus_" + n); s.loop = true; mus.stream = s; mus.volume_db = -50; mus.play()
	var t := create_tween().set_parallel(); t.tween_property(mus, "volume_db", linear_to_db(maxf(.0001, G.opt.mus)) - 5, 1.6); t.tween_property(mus2, "volume_db", -60.0, 1.8); t.chain().tween_callback(mus2.stop)
func refresh() -> void: mus.volume_db = linear_to_db(maxf(.0001, G.opt.mus)) - 5
