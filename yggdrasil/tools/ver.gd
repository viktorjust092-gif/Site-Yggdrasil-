extends SceneTree
func _init() -> void:
	var t0 := Time.get_ticks_msec(); Terra.inicia()
	for t in Cenario.RAIO: var b := Malha.new(); Cenario.faz(b, t, 0); print(t, " ", b.v.size())
	for t in ["esqueleto","arqueiro","cavaleiro","cultista","diabrete","lobo","aranha","espectro","golem","ent","morcego","olho","gosma","serpente"]: var b := Malha.new(); Modelos.criatura(b, t); print(t, " ", b.v.size())
	print("ms ", Time.get_ticks_msec() - t0); quit()
