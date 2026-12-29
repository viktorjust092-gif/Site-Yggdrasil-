class_name Field
extends Node3D
## Campo próximo: junta as peças 3D dos quadrantes de chunk em volta da câmera em um único MultiMesh por tipo.
## O custo é fixo (uma chamada de desenho por tipo) e nada é criado ou destruído: só os buffers são reescritos, um tipo por quadro.

const PASSO := 7.0              ## deslocamento da câmera que pede nova coleta (m)
const POR_QUADRO := 4

var kinds: Array[String] = []
var node := {}                  ## tipo -> MultiMeshInstance3D
var at := {}                    ## tipo -> posição da última coleta
var dirty := {}
var _i := 0
var count := {}
var alcance := {}               ## tipo -> metros
var _ant := Vector3.ZERO
var _folga := 0.0               ## margem extra em alta velocidade: a coleta seguinte só vem alguns quadros depois

func _ready() -> void:
	process_priority = 890
	alcance.merge(Kit.ALCANCE)
	alcance.merge(Flora.PERTO)
	for k: String in alcance:
		kinds.append(k)
		var planta := Flora.PERTO.has(k)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Props.mesh[k] if planta else Kit.mesh[k]
		mm.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 3e3, 2e5))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k in Kit.SOMBRA or k in Flora.SOMBRA else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if planta: mi.set_instance_shader_parameter("faixa", Vector2(0.0, alcance[k]))
		else: mi.set_instance_shader_parameter("alcance", alcance[k])
		mi.visible = false
		add_child(mi)
		node[k] = mi
		at[k] = Vector3(1e9, 0, 0)
		dirty[k] = true
	G.world.chunk_ready.connect(func(_c: Chunk) -> void: sujar())
	G.world.chunk_gone.connect(func(_k: Vector2i) -> void: sujar())

func sujar() -> void: for k in kinds: dirty[k] = true

func _process(dt: float) -> void:
	if G.cam == null: return
	var cp := G.cam.global_position
	_folga = clampf(_ant.distance_to(cp) / maxf(dt, 0.001) * 0.3, 0.0, 18.0)
	_ant = cp
	# poucos tipos por quadro; depois de um salto da câmera, todos
	var n := kinds.size() if at[kinds[0]].distance_to(cp) > 60.0 else POR_QUADRO
	for q in kinds.size():
		if n == 0: break
		_i = (_i + 1) % kinds.size()
		var k := kinds[_i]
		if dirty[k] or at[k].distance_squared_to(cp) > PASSO * PASSO:
			_colher(k, cp)
			n -= 1

func _colher(k: String, cp: Vector3) -> void:
	dirty[k] = false
	at[k] = cp
	var mi: MultiMeshInstance3D = node[k]
	var r: float = alcance[k] + PASSO + _folga
	var buf := PackedFloat32Array()
	if G.opt.detail and cp.y < 160.0:
		var c0 := Vector2i(roundi((cp.x - r) / 120.0), roundi((cp.z - r) / 120.0))
		var c1 := Vector2i(roundi((cp.x + r) / 120.0), roundi((cp.z + r) / 120.0))
		for x in range(c0.x, c1.x + 1):
			for z in range(c0.y, c1.y + 1):
				var c: Chunk = G.world.chunks.get(Vector2i(x, z))
				if c == null or c.kits.is_empty(): continue
				for q in 4:
					if not c.kits[q].has(k): continue
					# distância da câmera ao quadrante de 60 m
					var qx := x * 120.0 + (30.0 if q & 1 else -30.0)
					var qz := z * 120.0 + (30.0 if q & 2 else -30.0)
					var dx := maxf(absf(cp.x - qx) - 30.0, 0.0)
					var dz := maxf(absf(cp.z - qz) - 30.0, 0.0)
					if dx * dx + dz * dz < r * r: buf.append_array(c.kits[q][k])
	var n := buf.size() / 16
	count[k] = n
	mi.visible = n > 0
	if n == 0: return
	var mm := mi.multimesh
	if mm.instance_count < n or mm.instance_count > n * 4 + 256: mm.instance_count = nearest_po2(maxi(n, 32))
	buf.resize(mm.instance_count * 16)
	mm.buffer = buf
	mm.visible_instance_count = n
