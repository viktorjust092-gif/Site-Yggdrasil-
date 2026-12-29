class_name Mats
## Biblioteca única de texturas procedurais (256/512 px) e materiais compartilhados por todo o jogo.

static var tex := {}
static var m := {}
static var sky_mat: ShaderMaterial
static var det_n: TextureLayered ## 20 mapas de normais (tools/bake_detail.py)
static var det_h: TextureLayered ## tom e cavidade das mesmas superfícies
const DETAIL := ["facade", "foliage", "car", "air", "ground", "road", "prop", "far", "human", "kit"]
static var _ready := false

static func _noise(size: int, freq: float, type: FastNoiseLite.NoiseType, oct: int, normal := false, strength := 4.0, ramp: Gradient = null) -> NoiseTexture2D:
	var f := FastNoiseLite.new()
	f.noise_type = type
	f.frequency = freq
	f.fractal_octaves = oct
	f.seed = 77 + tex.size()
	if type == FastNoiseLite.TYPE_CELLULAR:
		f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.seamless_blend_skirt = 0.25
	t.generate_mipmaps = true
	t.as_normal_map = normal
	t.bump_strength = strength
	t.color_ramp = ramp
	t.noise = f
	return t

static func init() -> void:
	if _ready: return
	_ready = true
	var S := FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tex.macro = _noise(512, 0.012, S, 4)
	tex.water_n = _noise(512, 0.012, S, 3, true, 14.0)
	det_n = load("res://assets/detail_n.png")
	det_h = load("res://assets/detail_h.png")
	tex.cloud = _noise(512, 0.007, S, 5)

	m.road = _sh("road", {noise_tex = tex.macro})
	m.ground = _sh("ground", {noise_tex = tex.macro})
	m.far = _sh("far_ground", {noise_tex = tex.macro})
	m.far_road = _sh("far_road", {})
	m.city = _sh("far_city", {})
	m.city_far = _sh("far_city", {longe = true})
	var folhas: TextureLayered = load("res://assets/leaves.png")
	m.arvore = _sh("far_tree", {leaf_tex = folhas, mascara = true})
	m.arvore_perto = _sh("far_tree", {leaf_tex = folhas, r_b = 520.0})
	m.luzes = _sh("luzes", {})
	m.luzes.render_priority = 4
	_shore()
	m.water = _sh("water", {wave_n = tex.water_n, noise_tex = tex.macro, shore_tex = tex.shore})
	m.facade = _sh("facade", {noise_tex = tex.macro, sign_tex = load("res://assets/signs.png")})
	m.prop = _sh("prop", {})
	m.kit = _sh("kit", {})
	m.animal = _sh("animal", {})
	m.bird = _sh("bird", {})
	m.relva = _sh("relva", {leaf_tex = folhas, noise_tex = tex.macro})
	m.foliage = _sh("foliage", {leaf_tex = folhas})
	m.car = _sh("car", {noise_tex = tex.macro, sign_tex = load("res://assets/signs.png")})
	m.air = _sh("air", {noise_tex = tex.macro, sign_tex = load("res://assets/signs_air.png")})
	m.car_glass = _sh("car_glass", {})
	m.disco = _sh("helice", {})
	m.disco.render_priority = 6
	m.chama = _sh("chama", {})
	m.chama.render_priority = 4
	m.car_glass.render_priority = 5
	m.human = _sh("human", {})
	var nt := {noise_tex = tex.macro}
	m.beam = _sh("light_beam", nt.merged({near_fade = 0.2, dust = 0.3}))
	m.beam_car = _sh("light_beam", nt.merged({kind = 1, near_fade = 1.5, far_fade = 130.0, length_power = 1.7, dust_scale = 0.16}))
	m.beam_mm = _sh("light_beam", nt.merged({use_mm_color = true, mm_night = true, near_fade = 1.6, far_fade = 240.0}))
	m.beam_far = _sh("light_beam", nt.merged({far_fade = 2600.0, near_fade = 6.0, length_power = 0.9, dust_scale = 0.02}))
	m.marker = _sh("light_beam", nt.merged({far_fade = 1800.0, near_fade = 0.8, length_power = 1.1, edge_power = 0.7, pulse = 0.7, dust = 0.35}))
	for k: String in ["beam", "beam_car", "beam_mm", "beam_far", "marker"]: m[k].render_priority = 2
	m.pool = _sh("glow_quad", {mode = 0, use_mm_color = true, swap_near = true})
	m.pool.render_priority = 1
	m.pool_car = _sh("glow_quad", {mode = 0})
	m.pool_car.render_priority = 1
	m.halo = _sh("glow_quad", {mode = 1, use_mm_color = true, far_fade = 420.0})
	m.halo.render_priority = 3
	m.halo_any = _sh("glow_quad", {mode = 1, night_only = false, far_fade = 500.0})
	m.halo_any.render_priority = 3
	m.pool_any = _sh("glow_quad", {mode = 0, night_only = false, far_fade = 200.0})
	m.pool_any.render_priority = 1
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("cloud_tex", tex.cloud)

## quem consulta a máscara de chunks montados
const MASCARA := ["far", "far_road", "city", "city_far", "arvore", "luzes"]

static func _shore() -> ImageTexture:
	tex.shore = ImageTexture.create_from_image(Terra.shore_image())
	return tex.shore

static func _sh(file: String, params: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/%s.gdshader" % file)
	for k: String in params: s.set_shader_parameter(k, params[k])
	s.set_shader_parameter("det_n", det_n)
	s.set_shader_parameter("det_h", det_h)
	return s

## troca variantes de shader conforme o modo visual
static func apply_quality(ultra: bool, wet: bool) -> void:
	m.road.shader = load("res://shaders/road.gdshader" if ultra and wet else "res://shaders/road_lite.gdshader")
	m.water.shader = load("res://shaders/water.gdshader" if ultra else "res://shaders/water_lite.gdshader")
	for k: String in DETAIL: m[k].set_shader_parameter("detailed", ultra)
	var medio := Flora.MEDIO if ultra else Flora.MEDIO_LEVE
	m.foliage.set_shader_parameter("r_m", medio)
	for k: String in ["arvore", "arvore_perto"]: m[k].set_shader_parameter("r_m", medio)
	sky_mat.set_shader_parameter("detailed", ultra)

static func emissive(c: Color, e := 1.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.emission_enabled = true
	s.emission = c
	s.emission_energy_multiplier = e
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if e > 1.5 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return s

static func bytes_estimate() -> int:
	var t := 0
	for k: String in tex:
		if not tex[k] is NoiseTexture2D: continue
		var x: NoiseTexture2D = tex[k]
		t += int(x.width * x.height * (4 if x.as_normal_map else 1) * 1.33)
	return t
