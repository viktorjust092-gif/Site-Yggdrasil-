class_name DayNight
extends Node3D
## WorldEnvironment dinâmico, sol/lua, color grading e qualidade visual.

const K := [ # hora, topo, horizonte, cor do sol, energia, ambiente, energia amb., noite
	[0.0, Color("0a0e24"), Color("2a1a45"), Color("8fa8ff"), 0.42, Color("3a4478"), 0.75, 1.0],
	[4.8, Color("101634"), Color("3a2350"), Color("8fa8ff"), 0.30, Color("3f4678"), 0.75, 1.0],
	[6.0, Color("4a5a9c"), Color("ff9f6b"), Color("ffb070"), 0.75, Color("8a7a94"), 0.56, 0.35],
	[7.6, Color("4a8fd8"), Color("ffdcae"), Color("ffdba6"), 1.45, Color("8fa3bd"), 0.56, 0.0],
	[12.5, Color("2f83dc"), Color("bfe4f5"), Color("fff6e2"), 1.75, Color("93aecb"), 0.56, 0.0],
	[16.0, Color("3a7fce"), Color("ffe2b8"), Color("ffe0a8"), 1.70, Color("97a3b8"), 0.56, 0.0],
	[17.8, Color("4a5fae"), Color("ffa563"), Color("ffb060"), 1.55, Color("93849e"), 0.56, 0.08],
	[18.9, Color("443a86"), Color("ff6a5c"), Color("ff7a42"), 0.95, Color("7a5f8e"), 0.56, 0.45],
	[19.8, Color("1f1a52"), Color("a83a78"), Color("ff6a70"), 0.18, Color("51457f"), 0.78, 0.85],
	[21.0, Color("0c0f2a"), Color("36204f"), Color("8fa8ff"), 0.36, Color("3d4479"), 0.78, 1.0],
	[24.0, Color("0a0e24"), Color("2a1a45"), Color("8fa8ff"), 0.42, Color("3a4478"), 0.75, 1.0],
]

var hour := 17.6
var speed := 1.0
var env := Environment.new()
var we := WorldEnvironment.new()
var sun := DirectionalLight3D.new()
var probe: ReflectionProbe
var night := 0.0
var wet := 0.75
var rays: MultiMeshInstance3D
var _probe_at := Vector3(1e9, 0, 0)
var _probe_hour := -10.0
var _t := 0.0
var _res_t := 0.0
var _dyn := 1.0

func _ready() -> void:
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = Mats.sky_mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY  # radiance só é refeita quando o material muda
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ssr_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.sdfgi_enabled = false
	env.volumetric_fog_enabled = false
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.62
	env.glow_strength = 0.95
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.92
	env.glow_hdr_scale = 1.6
	for l in 7: env.set_glow_level(l, 1.0 if l in [1, 2, 4] else 0.0)
	we.environment = env
	add_child(we)
	sun.light_angular_distance = 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.shadow_opacity = 0.92
	sun.light_specular = 0.5
	add_child(sun)
	probe = ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(150, 60, 150)
	probe.max_distance = 170.0
	probe.enable_shadows = false
	probe.interior = false
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = 0.6
	probe.cull_mask = 1
	add_child(probe)
	_make_rays()
	G.quality_changed.connect(apply_quality)
	apply_quality()
	update_sky()

func apply_quality() -> void:
	var o: Dictionary = G.opt
	var u: bool = G.ultra
	Mats.apply_quality(u, o.reflections)
	RenderingServer.global_shader_parameter_set("g_reflect", 1.0 if o.reflections else 0.0)
	RenderingServer.global_shader_parameter_set("g_wet", wet if o.reflections else 0.0)
	RenderingServer.global_shader_parameter_set("g_beams", 1.0 if o.beams else 0.0)
	env.glow_enabled = o.glow
	sun.shadow_enabled = o.shadows > 0
	RenderingServer.directional_shadow_atlas_set_size(2048 if o.shadows == 2 else 512, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if o.shadows == 2 else RenderingServer.SHADOW_QUALITY_HARD)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if o.shadows == 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 120.0 if o.shadows == 2 else 45.0
	probe.visible = u and o.probe and o.reflections
	_probe_at = Vector3(1e9, 0, 0)
	rays.visible = o.beams
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if o.grade else Environment.TONE_MAPPER_LINEAR
	env.tonemap_white = 6.0
	env.adjustment_enabled = o.grade
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.28
	env.adjustment_brightness = 1.0
	_dyn = 1.0
	_apply_scale()
	env.fog_density = 0.00048 if u else 0.0042
	update_sky()

func _apply_scale() -> void:
	get_viewport().scaling_3d_scale = clampf(G.opt.scale * _dyn, 0.5, 1.0)

func _process(dt: float) -> void:
	if not get_tree().paused:
		hour = fmod(hour + dt * 24.0 / (G.opt.day_minutes * 60.0) * speed, 24.0)
	_t -= dt
	if _t <= 0.0:
		_t = 0.1
		update_sky()
	# sinal de trânsito global: ciclo de 24 s
	RenderingServer.global_shader_parameter_set("g_signal", fmod(G.time / 24.0, 1.0))
	if probe.visible and G.cam:
		var p := G.cam.global_position
		if p.distance_to(_probe_at) > 70.0 or absf(hour - _probe_hour) > 0.6:
			_probe_at = p
			_probe_hour = hour
			probe.global_position = Vector3(p.x, 8.0, p.z) # mover dispara nova captura (1 face por frame)
	if G.cam: _place_rays()
	# escala dinâmica de resolução
	if G.opt.dynamic_res and G.is_play() and not G.testing:
		_res_t += dt
		if _res_t > 1.0:
			_res_t = 0.0
			var f := Engine.get_frames_per_second()
			var old := _dyn
			if f < 40: _dyn = maxf(0.76, _dyn - 0.06)
			elif f > 55: _dyn = minf(1.0, _dyn + 0.02)
			if old != _dyn: _apply_scale()

func update_sky() -> void:
	var a: Array = K[0]
	var b: Array = K[0]
	for i in K.size() - 1:
		if hour >= K[i][0] and hour <= K[i + 1][0]:
			a = K[i]
			b = K[i + 1]
			break
	var t := inverse_lerp(a[0], b[0], hour) if a != b else 0.0
	var top: Color = a[1].lerp(b[1], t)
	var hor: Color = a[2].lerp(b[2], t)
	var sc: Color = a[3].lerp(b[3], t)
	night = lerpf(a[7], b[7], t)
	# sol nasce no interior e se põe no mar (leste da ilha)
	var day := hour > 5.6 and hour < 19.6
	var ang := PI * inverse_lerp(5.6, 19.6, hour) if day else PI * fposmod(hour - 19.6, 24.0) / 10.0
	var d := Vector3(-cos(ang) * 0.95, sin(ang) * (0.85 if day else 0.62) + 0.015, 0.42 * (1.0 if day else -1.0)).normalized()
	sun.look_at_from_position(d * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = sc
	sun.light_energy = lerpf(a[4], b[4], t) * smoothstep(0.0, 0.10, d.y)
	env.ambient_light_color = a[5].lerp(b[5], t)
	env.ambient_light_energy = lerpf(a[6], b[6], t)
	env.fog_light_color = hor.lerp(top, 0.35)
	env.fog_light_energy = 0.85
	env.fog_sun_scatter = 0.18 * (1.0 - night)
	var rs := RenderingServer
	rs.global_shader_parameter_set("g_sun_dir", d)
	rs.global_shader_parameter_set("g_sun_col", sc)
	rs.global_shader_parameter_set("g_sky_top", top)
	rs.global_shader_parameter_set("g_sky_hor", hor)
	rs.global_shader_parameter_set("g_night", night)

## god rays: feixes inclinados na direção do sol, reciclados em grade ao redor da câmera
func _make_rays() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Props.mesh.cone_beam
	mm.instance_count = 16
	mm.custom_aabb = AABB(Vector3(-1e4, -200, -1e4), Vector3(2e4, 600, 2e4))
	rays = MultiMeshInstance3D.new()
	rays.multimesh = mm
	var mt := Mats.m.beam_mm.duplicate() as ShaderMaterial
	mt.set_shader_parameter("far_fade", 170.0)
	mt.set_shader_parameter("near_fade", 26.0)
	mt.set_shader_parameter("length_power", 0.6)
	mt.set_shader_parameter("edge_power", 2.4)
	rays.material_override = mt
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rays)

func _place_rays() -> void:
	if not rays.visible: return
	var d := sun.global_basis.z
	var low := smoothstep(0.02, 0.12, d.y) * smoothstep(0.75, 0.3, d.y)
	var c := sun.light_color
	var cp := G.cam.global_position
	var b := Basis.looking_at(d if absf(d.y) < 0.99 else Vector3.RIGHT)
	var bas := Basis(b.x * 5.0, -b.z * 85.0, b.y * 5.0) # -Y local aponta contra o sol
	for i in 16:
		var gx := (i % 4) - 1.5
		var gz := (i / 4) - 1.5
		var cell := 48.0
		var gp := Vector2(floorf(cp.x / cell) + gx, floorf(cp.z / cell) + gz)
		var h := fposmod(sin(gp.x * 12.9 + gp.y * 78.2) * 43758.5, 1.0)
		var pos := Vector3((gp.x + 0.2 + h * 0.6) * cell, cp.y - 4.0, (gp.y + 0.8 - h * 0.6) * cell) + d * 70.0
		rays.multimesh.set_instance_transform(i, Transform3D(bas.scaled_local(Vector3(0.6 + h, 1, 0.6 + h)), pos))
		rays.multimesh.set_instance_color(i, Color(c.r, c.g, c.b, 0.13 * low * sun.light_energy * (0.35 + 0.65 * h)))

func clock() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]
