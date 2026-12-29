extends Node
## Autoload Sfx: todo o áudio é sintetizado por código em thread e tocado via AudioStreamGenerator.
## Os buffers são gerados uma vez e empurrados em bloco (push_buffer), custo de CPU quase nulo por frame.

const R := 22050
const MR := 11025

class Loop:
	var player: Node            # AudioStreamPlayer ou AudioStreamPlayer3D
	var buf: String
	var pos := 0
	var gain := 0.0             # alvo linear 0..1
	var cur := 0.0
	var base_db := 0.0

var bufs := {}
var mutex := Mutex.new()
var task := -1
var pool3: Array[AudioStreamPlayer3D] = []
var pool2: Array[AudioStreamPlayer] = []
var ends := {}
var loops := {}
var station := 0
var _rnd := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rnd.seed = 5
	for i in 12:
		var p := AudioStreamPlayer3D.new()
		p.stream = _gen(R, 1.7)
		p.unit_size = 14.0
		p.max_distance = 260.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		pool3.append(p)
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.stream = _gen(R, 1.7)
		add_child(p)
		pool2.append(p)
	for d: Array in [["engine", "engine", false], ["skid", "skid", false], ["sea", "sea", false], ["wind", "wind", false],
			["siren", "siren", true], ["ufo", "ufo", true], ["traffic", "engine", true], ["rotor", "rotor", false], ["helice", "helice", false], ["turbina", "turbina", false], ["alarme", "alarme", false], ["music", "music0", false]]:
		_add_loop(d[0], d[1], d[2])
	task = WorkerThreadPool.add_task(_synth_all, false, "sfx")

func _exit_tree() -> void:
	for id: String in loops: loops[id].player.stop()
	for p: Node in pool3 + pool2: p.stop()
	if task >= 0: WorkerThreadPool.wait_for_task_completion(task)

func _gen(rate: int, length: float) -> AudioStreamGenerator:
	var g := AudioStreamGenerator.new()
	g.mix_rate = rate
	g.buffer_length = length
	return g

func _add_loop(id: String, buf: String, spatial: bool) -> void:
	var l := Loop.new()
	if spatial:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 16.0
		p.max_distance = 320.0
		p.stream = _gen(R, 0.3)
		l.player = p
	else:
		var p := AudioStreamPlayer.new()
		p.stream = _gen(MR if id == "music" else R, 0.5 if id == "music" else 0.3)
		l.player = p
	l.buf = buf
	add_child(l.player)
	loops[id] = l

# ---------------------------------------------------------------- reprodução
func play(id: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not bufs.has(id): return
	var cam: Camera3D = G.cam
	if cam and cam.global_position.distance_squared_to(pos) > 62500.0: return
	var best: AudioStreamPlayer3D = null
	var e := INF
	for p in pool3:
		var t: float = ends.get(p, 0.0)
		if t < e:
			e = t
			best = p
	best.stop()
	best.global_position = pos
	best.volume_db = db + _vol()
	best.pitch_scale = pitch
	best.play()
	_fill(best, id, pitch)

func ui(id: String, db := -4.0, pitch := 1.0) -> void:
	if not bufs.has(id): return
	var best := pool2[0]
	for p in pool2:
		if ends.get(p, 0.0) < ends.get(best, 0.0): best = p
	best.stop()
	best.volume_db = db + _vol()
	best.pitch_scale = pitch
	best.play()
	_fill(best, id, pitch)

func _fill(p: Node, id: String, pitch: float) -> void:
	var pb: AudioStreamGeneratorPlayback = p.get_stream_playback()
	if pb == null: return
	var b: PackedVector2Array = bufs[id]
	if pb.can_push_buffer(b.size()): pb.push_buffer(b)
	ends[p] = Time.get_ticks_msec() * 0.001 + float(b.size()) / R / pitch + 0.1

func _vol() -> float: return linear_to_db(maxf(G.opt.volume, 0.0001))

## define alvo de um laço contínuo. pitch aplicado diretamente
func loop(id: String, gain: float, pitch := 1.0, pos := Vector3.ZERO) -> void:
	var l: Loop = loops[id]
	l.gain = gain
	l.player.pitch_scale = clampf(pitch, 0.1, 4.0)
	if l.player is AudioStreamPlayer3D: l.player.global_position = pos

func next_station() -> String:
	station = (station + 1) % 3
	loops.music.buf = "music%d" % mini(station, 1)
	loops.music.pos = 0
	return ["Rádio Maresia FM", "Rádio Néon 88", "Rádio desligado"][station]

func _process(dt: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for p: Node in ends.keys():
		if now > ends[p]:
			p.stop()
			ends.erase(p)
	for id: String in loops:
		var l: Loop = loops[id]
		l.cur = move_toward(l.cur, l.gain, dt * 3.0)
		if l.cur < 0.004 or not bufs.has(l.buf):
			if l.player.playing: l.player.stop()
			continue
		if not l.player.playing: l.player.play()
		var m: float = G.opt.music if id == "music" else 1.0
		l.player.volume_db = linear_to_db(maxf(l.cur * m, 0.0001)) + _vol()
		var pb: AudioStreamGeneratorPlayback = l.player.get_stream_playback()
		if pb == null: continue
		var b: PackedVector2Array = bufs[l.buf]
		var n := pb.get_frames_available()
		while n > 0:
			var k := mini(n, b.size() - l.pos)
			if k <= 0:
				l.pos = 0
				continue
			if not pb.push_buffer(b.slice(l.pos, l.pos + k)): break
			l.pos = (l.pos + k) % b.size()
			n -= k

# ---------------------------------------------------------------- síntese
func _store(id: String, a: PackedFloat32Array, peak := 0.8, fade := true) -> void:
	var m := 0.0001
	for x in a: m = maxf(m, absf(x))
	var g := peak / m
	var o := PackedVector2Array()
	var n := a.size()
	o.resize(n)
	for i in n:
		var s := a[i] * g
		if fade and n - i < 200: s *= (n - i) / 200.0
		o[i] = Vector2(s, s)
	mutex.lock()
	bufs[id] = o
	mutex.unlock()

func _shot(dur: float, thump: float, bright: float, dec: float) -> PackedFloat32Array:
	var n := int(dur * R)
	var a := PackedFloat32Array(); a.resize(n)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / R
		var w := _rnd.randf() * 2.0 - 1.0
		var k := lerpf(bright, 0.05, minf(t * 9.0, 1.0))
		lp += (w - lp) * k
		ph += TAU * (45.0 + thump * exp(-t * 28.0)) / R
		a[i] = tanh((lp * 2.6 * exp(-t * dec) + w * exp(-t * 90.0) * 0.8 + sin(ph) * exp(-t * dec * 0.8) * 0.9) * 1.6)
	return a

func _noise_loop(dur: float, k: float, lfo: float, depth: float, hp := 0.0) -> PackedFloat32Array:
	var n := int(dur * R)
	var x := int(0.4 * R)
	var a := PackedFloat32Array(); a.resize(n + x)
	var lp := 0.0
	var lo := 0.0
	for i in n + x:
		lp += (_rnd.randf() * 2.0 - 1.0 - lp) * k
		lo += (lp - lo) * hp
		a[i] = (lp - (lo if hp > 0.0 else 0.0)) * (1.0 - depth + depth * (0.5 - 0.5 * cos(TAU * lfo * i / R)))
	for i in x: a[i] = a[i] * (float(i) / x) + a[n + i] * (1.0 - float(i) / x)
	a.resize(n)
	return a

func _tone(notes: Array, dur: float, dec: float, gap: float, kind := 0) -> PackedFloat32Array:
	var n := int((gap * (notes.size() - 1) + dur) * R)
	var a := PackedFloat32Array(); a.resize(n)
	for q in notes.size():
		var s := int(q * gap * R)
		var f: float = notes[q]
		for i in int(dur * R):
			if s + i >= n: break
			var t := float(i) / R
			var p := TAU * f * t
			var v := sin(p) + 0.35 * sin(p * 2.0) + 0.15 * sin(p * 3.0)
			if kind == 1: v = signf(sin(p)) * 0.5 + sin(p * 0.5) * 0.5
			a[s + i] += v * exp(-t * dec) * minf(t * 300.0, 1.0)
	return a

func _synth_all() -> void:
	_store("click", _tone([1250.0], 0.05, 70.0, 0.0), 0.35)
	_store("pistol", _shot(0.42, 170.0, 0.75, 13.0), 0.85)
	_store("smg", _shot(0.24, 130.0, 0.85, 22.0), 0.7)
	_store("shotgun", _shot(0.75, 120.0, 0.6, 7.5), 0.95)
	_store("boom", _shot(1.6, 60.0, 0.28, 2.8), 0.98)
	_store("crash", _shot(0.5, 40.0, 0.5, 9.0), 0.8)
	_store("punch", _shot(0.16, 90.0, 0.18, 26.0), 0.7)
	_store("step", _shot(0.08, 30.0, 0.2, 60.0), 0.28)
	_store("splash", _noise_shape(0.7, 0.35, 5.0), 0.6)
	_store("empty", _tone([2100.0, 900.0], 0.03, 120.0, 0.03), 0.4)
	_store("reload", _tone([820.0, 1400.0, 640.0], 0.05, 80.0, 0.16, 1), 0.4)
	_store("cash", _tone([1318.5, 1760.0], 0.35, 9.0, 0.07), 0.45)
	_store("pickup", _tone([660.0, 990.0], 0.18, 14.0, 0.06), 0.45)
	_store("check", _tone([784.0, 1174.7], 0.25, 9.0, 0.08), 0.5)
	_store("star", _tone([440.0, 415.3], 0.25, 8.0, 0.12, 1), 0.4)
	_store("win", _tone([523.3, 659.3, 784.0, 1046.5, 1318.5], 0.6, 4.0, 0.12), 0.6)
	_store("fail", _tone([392.0, 349.2, 311.1, 261.6], 0.55, 4.0, 0.18, 1), 0.5)
	_store("secret", _tone([415.3, 523.3, 622.3, 830.6, 1244.5], 0.7, 3.5, 0.09), 0.55)
	_store("horn", _horn(), 0.5)
	_store("ray", _ray(), 0.75)
	_store("laser", _sweep(0.20, 2600.0, 420.0, 13.0), 0.55)
	_store("sabre", _sabre(), 0.6)
	_store("grunt", _scream(150.0), 0.55)
	_store("rotor", _rotor(), 0.7, false)
	_store("helice", _helice(), 0.7, false)
	_store("turbina", _turbina(), 0.7, false)
	_store("alarme", _alarme(), 0.4, false)
	_store("pneu", _noise_shape(0.42, 0.75, 9.0), 0.6)
	_store("scream0", _scream(620.0), 0.5)
	_store("scream1", _scream(390.0), 0.5)
	_store("engine", _engine(), 0.7, false)
	_store("skid", _noise_loop(0.8, 0.8, 0.0, 0.0, 0.35), 0.45, false)
	_store("sea", _noise_loop(6.0, 0.10, 1.0 / 6.0, 0.75), 0.6, false)
	_store("wind", _noise_loop(5.0, 0.035, 0.2, 0.5), 0.55, false)
	_store("siren", _siren(), 0.55, false)
	_store("ufo", _ufo(), 0.6, false)
	_store("roar", _roar(), 0.95)
	_music(0)
	_music(1)

func _noise_shape(dur: float, k: float, dec: float) -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(dur * R))
	var lp := 0.0
	for i in a.size():
		var t := float(i) / R
		lp += (_rnd.randf() * 2.0 - 1.0 - lp) * k
		a[i] = lp * exp(-t * dec) * minf(t * 60.0, 1.0)
	return a

func _horn() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(0.45 * R))
	for i in a.size():
		var t := float(i) / R
		a[i] = (fmod(t * 392.0, 1.0) - 0.5 + fmod(t * 494.0, 1.0) - 0.5) * minf(t * 60.0, 1.0)
	return a

func _ray() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(0.6 * R))
	var p := 0.0
	for i in a.size():
		var t := float(i) / R
		p += TAU * (180.0 + 1700.0 * exp(-t * 9.0)) / R
		a[i] = sin(p + 4.0 * sin(p * 0.51)) * exp(-t * 5.0)
	return a

func _sweep(dur: float, f0: float, f1: float, k: float) -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(dur * R))
	var p := 0.0
	for i in a.size():
		var t := float(i) / R
		p += TAU * (f1 + (f0 - f1) * exp(-t * k)) / R
		a[i] = (sin(p) + 0.4 * signf(sin(p * 0.5))) * exp(-t * 14.0)
	return a

## zumbido grave com varredura Doppler do golpe
func _sabre() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(0.42 * R))
	var p := 0.0
	for i in a.size():
		var t := float(i) / R
		var e := sin(minf(t / 0.42, 1.0) * PI)
		p += (88.0 + 75.0 * e) / R
		a[i] = (fmod(p, 1.0) - 0.5 + 0.6 * sin(TAU * p * 2.01) + 0.25 * sin(TAU * p * 5.0)) * (0.35 + 0.65 * e) * minf((0.42 - t) * 20.0, 1.0)
	return a

func _rotor() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(R / 2)
	var lp := 0.0
	for i in a.size():
		var t := float(i) / R
		var b := pow(0.5 + 0.5 * cos(TAU * 12.0 * t), 5.0)
		lp += (_rnd.randf() * 2.0 - 1.0 - lp) * 0.22
		a[i] = lp * (0.25 + b * 1.7) + sin(TAU * 72.0 * t) * 0.22 * (0.4 + b)
	return a

## motor a pistão com hélice: explosões em 6 cilindros, batida das pás e chiado do ar
func _helice() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(R)
	var lp := 0.0
	var l2 := 0.0
	for i in a.size():
		var t := float(i) / R
		var v := 0.0
		for h: Array in [[60, 0.9], [120, 0.8], [180, 0.55], [90, 0.5], [30, 0.45], [240, 0.3], [360, 0.18]]: v += sin(TAU * h[0] * t + float(h[0]) * 1.7) * float(h[1])
		v = tanh(v * 0.9 + (fmod(t * 60.0, 1.0) - 0.5) * 1.1)
		var w := _rnd.randf() * 2.0 - 1.0
		l2 += (w - l2) * 0.30
		v += l2 * 0.55 * (0.45 + 0.55 * pow(0.5 + 0.5 * cos(TAU * 60.0 * t), 3.0))
		lp += (v - lp) * 0.42
		a[i] = lp * (0.88 + 0.12 * sin(TAU * 6.0 * t))
	return a

## turbina: sopro largo com assobio fino do compressor
func _turbina() -> PackedFloat32Array:
	var n := 2 * R
	var x := int(0.4 * R)
	var a := PackedFloat32Array(); a.resize(n + x)
	var lp := 0.0
	var l2 := 0.0
	for i in n + x:
		var t := float(i) / R
		var w := _rnd.randf() * 2.0 - 1.0
		lp += (w - lp) * 0.16
		l2 += (lp - l2) * 0.02
		a[i] = (lp - l2) * 1.9 + l2 * 2.4 + sin(TAU * 1460.0 * t + 0.6 * sin(TAU * 5.0 * t)) * 0.055 + sin(TAU * 2190.0 * t) * 0.030 + sin(TAU * 730.0 * t) * 0.05
	for i in x: a[i] = a[i] * (float(i) / x) + a[n + i] * (1.0 - float(i) / x)
	a.resize(n)
	return a

func _alarme() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(0.4 * R))
	for i in a.size():
		var t := float(i) / R
		a[i] = (sin(TAU * 880.0 * t) + 0.4 * sin(TAU * 1760.0 * t)) * (1.0 if t < 0.2 else 0.0) * minf(minf(t, absf(0.2 - t)) * 300.0, 1.0)
	return a

func _scream(f: float) -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(0.6 * R))
	var p := 0.0
	var b0 := 0.0
	var b1 := 0.0
	for i in a.size():
		var t := float(i) / R
		p += (f * (1.0 + 0.35 * sin(t * 5.5)) + 14.0 * sin(t * 44.0)) / R
		var s := fmod(p, 1.0) - 0.5
		# ressonador ~1100 Hz (vogal "a")
		var y := s + 1.80 * b0 - 0.90 * b1
		b1 = b0
		b0 = y
		a[i] = y * sin(minf(t / 0.6, 1.0) * PI)
	return a

func _engine() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(R / 2)
	var lp := 0.0
	for i in a.size():
		var t := float(i) / R
		var v := 0.0
		for h: Array in [[48, 1.0], [96, 0.7], [72, 0.45], [144, 0.32], [24, 0.6], [192, 0.18]]:
			v += sin(TAU * h[0] * t + float(h[0])) * float(h[1])
		v += (fmod(t * 48.0, 1.0) - 0.5) * 0.9
		lp += (tanh(v * 1.4) - lp) * 0.35
		a[i] = lp * (0.85 + 0.15 * sin(TAU * 24.0 * t))
	return a

func _siren() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(2.4 * R))
	var p := 0.0
	for i in a.size():
		var t := float(i) / R
		var f := 640.0 + 420.0 * (0.5 - 0.5 * cos(TAU * t / 2.4))
		if t > 1.2: f = 850.0 + (260.0 if fmod(t, 0.3) < 0.15 else -120.0)
		p += f / R
		a[i] = sin(TAU * p) * 0.7 + (fmod(p, 1.0) - 0.5) * 0.5
	return a

func _ufo() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(2 * R)
	for i in a.size():
		var t := float(i) / R
		a[i] = sin(TAU * 90.0 * t + 3.0 * sin(TAU * 3.0 * t)) * 0.7 + sin(TAU * 271.0 * t + 2.0 * sin(TAU * 5.5 * t)) * 0.35 * (0.6 + 0.4 * sin(TAU * 2.0 * t))
	return a

## rugido do Leviatã: ruído grave + dente de serra com vibrato, formante descendente
func _roar() -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(1.65 * R))
	var p := 0.0
	var lp := 0.0
	var b0 := 0.0
	var b1 := 0.0
	for i in a.size():
		var t := float(i) / R
		var e := sin(minf(t / 1.65, 1.0) * PI)
		p += (62.0 - 22.0 * t + 9.0 * sin(t * 37.0)) / R
		lp += (_rnd.randf() * 2.0 - 1.0 - lp) * 0.12
		var s := (fmod(p, 1.0) - 0.5) + lp * 1.4
		var w := TAU * (420.0 - 190.0 * t) / R
		var y := s + 2.0 * 0.97 * cos(w) * b0 - 0.94 * b1
		b1 = b0
		b0 = y
		a[i] = tanh(y * 0.35) * e
	return a

func _add(mix: PackedFloat32Array, src: PackedFloat32Array, at: int, g: float) -> void:
	var n := mix.size()
	for i in src.size():
		mix[(at + i) % n] += src[i] * g

## synthwave: bateria, baixo em colcheias, pad e arpejo; 8 compassos em laço
func _music(which: int) -> void:
	var bpm := 104.0 if which == 0 else 118.0
	var beat := int(60.0 / bpm * MR)
	var mix := PackedFloat32Array(); mix.resize(beat * 32)
	var chords: Array = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]] if which == 0 else [[50, 53, 57], [46, 50, 53], [53, 57, 60], [48, 52, 55]]
	var kick := PackedFloat32Array(); kick.resize(MR / 4)
	var sn := PackedFloat32Array(); sn.resize(MR / 4)
	var hat := PackedFloat32Array(); hat.resize(MR / 16)
	var p := 0.0
	for i in kick.size():
		var t := float(i) / MR
		p += TAU * (46.0 + 120.0 * exp(-t * 32.0)) / MR
		kick[i] = sin(p) * exp(-t * 11.0)
		sn[i] = (_rnd.randf() * 2.0 - 1.0) * exp(-t * 15.0) + sin(TAU * 190.0 * t) * exp(-t * 22.0) * 0.5
	for i in hat.size(): hat[i] = (_rnd.randf() * 2.0 - 1.0) * exp(-float(i) / MR * 70.0)
	for b in 32:
		_add(mix, kick, b * beat, 0.95 if which == 1 or b % 2 == 0 else 0.0)
		if b % 2 == 1: _add(mix, sn, b * beat, 0.42)
		_add(mix, hat, b * beat + beat / 2, 0.2)
		if which == 1: _add(mix, hat, b * beat + beat / 4, 0.1)
	for c in 4:
		var ch: Array = chords[c]
		# baixo
		var f := 440.0 * pow(2.0, (ch[0] - 24 - 69) / 12.0)
		var bn := PackedFloat32Array(); bn.resize(beat / 2)
		var lp := 0.0
		for i in bn.size():
			var t := float(i) / MR
			lp += ((fmod(t * f, 1.0) - 0.5) + (fmod(t * f * 1.006, 1.0) - 0.5) - lp) * (0.12 + 0.4 * exp(-t * 16.0))
			bn[i] = lp * exp(-t * 4.5)
		for q in 16: _add(mix, bn, (c * 8) * beat + q * beat / 2, 0.75)
		# pad com ataque lento
		var pad := PackedFloat32Array(); pad.resize(beat * 8)
		lp = 0.0
		for i in pad.size():
			var t := float(i) / MR
			var v := 0.0
			for nt: int in ch:
				var pf := 440.0 * pow(2.0, (nt - 69) / 12.0)
				v += fmod(t * pf, 1.0) + fmod(t * pf * 1.007, 1.0) - 1.0
			lp += (v - lp) * 0.10
			pad[i] = lp * minf(t * 1.2, 1.0) * minf((pad.size() - i) / 2500.0, 1.0)
		_add(mix, pad, c * 8 * beat, 0.17)
		# arpejo
		for q in 32:
			var nt: int = ch[[0, 1, 2, 1][q % 4]] + (12 if (q / 4) % 2 == 0 else 24)
			if which == 0 and q % 8 in [3, 6]: continue
			var pf := 440.0 * pow(2.0, (nt - 69) / 12.0)
			var s := c * 8 * beat + q * beat / 4
			for i in beat / 3:
				var t := float(i) / MR
				mix[(s + i) % mix.size()] += (signf(sin(TAU * pf * t)) * 0.5 + sin(TAU * pf * t)) * exp(-t * 11.0) * 0.12
	for i in mix.size(): mix[i] = tanh(mix[i] * 1.1)
	_store("music%d" % which, mix, 0.7, false)

func bytes() -> int:
	var t := 0
	for k: String in bufs: t += bufs[k].size() * 8
	return t
