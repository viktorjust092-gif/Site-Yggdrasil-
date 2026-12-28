extends Node
## Trilha com troca suave e efeitos com limite por som.
var a := AudioStreamPlayer.new(); var b := AudioStreamPlayer.new(); var v := AudioStreamPlayer.new(); var atual := ""; var ps: Array[AudioStreamPlayer] = []; var ip := 0; var ult := {}; var cx := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; for p in [a, b, v]: add_child(p); p.volume_db = -60
	for i in 18: var p := AudioStreamPlayer.new(); add_child(p); ps.append(p)
	v.stream = _s("vento", true); v.play()
func _s(n: String, laco := false) -> AudioStream:
	if not cx.has(n): cx[n] = load("res://assets/snd/%s.ogg" % n); if laco: cx[n].loop = true
	return cx[n]
func musica(n: String) -> void:
	if n == atual: return
	atual = n; var t := a; a = b; b = t; a.stream = _s("mus_" + n, true); a.volume_db = -50; a.play()
func _process(dt: float) -> void:
	var m := linear_to_db(maxf(.0001, G.op.mus * .75)); a.volume_db = move_toward(a.volume_db, m, dt * 28); b.volume_db = move_toward(b.volume_db, -60, dt * 22); if b.volume_db < -55 and b.playing: b.stop()
	v.volume_db = linear_to_db(maxf(.0001, G.op.sfx * .30))
func toca(n: String, vol := 0.0, tom := 1.0) -> void:
	var t := Time.get_ticks_msec(); if t - ult.get(n, -999) < 45 or G.op.sfx < .01: return
	ult[n] = t; var p := ps[ip]; ip = (ip + 1) % ps.size(); p.stream = _s(n); p.volume_db = vol + linear_to_db(G.op.sfx) - 5; p.pitch_scale = tom * randf_range(.93, 1.07); p.play()
