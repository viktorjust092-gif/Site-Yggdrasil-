// cores de florada na ordem de Flora.FLORADAS: ipê-amarelo, ipê-roxo, flamboyant, jacarandá, ipê-branco
vec3 florada(int k) {
	return k == 1 ? vec3(0.78, 0.50, 0.035) : (k == 2 ? vec3(0.50, 0.150, 0.34) : (k == 3 ? vec3(0.50, 0.090, 0.030) : (k == 4 ? vec3(0.32, 0.23, 0.54) : vec3(0.70, 0.66, 0.64))));
}
