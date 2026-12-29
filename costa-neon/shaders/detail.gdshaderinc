// Biblioteca de superfícies: assets/detail_n.png (normais) e detail_h.png (tom), geradas por tools/bake_detail.py
#define D_REBOCO 0.0
#define D_TIJOLO 1.0
#define D_CONCRETO 2.0
#define D_PASTILHA 3.0
#define D_PEDRA 4.0
#define D_CORRUGADO 5.0
#define D_TELHA 6.0
#define D_PORTUGUESA 7.0
#define D_PLACAS 8.0
#define D_GRAMA 9.0
#define D_AREIA 10.0
#define D_ROCHA 11.0
#define D_ASFALTO 12.0
#define D_TECIDO 13.0
#define D_CASCA 14.0
#define D_FOLHAGEM 15.0
#define D_MADEIRA 16.0
#define D_CHAPA 17.0
#define D_COBOGO 18.0
#define D_TERRA 19.0
uniform sampler2DArray det_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray det_h : repeat_enable, filter_linear_mipmap_anisotropic;

// tinta escolhida em sRGB -> albedo: metade do caminho até o linear, para a cor não desbotar ao sol (far_city.gdshader usa a mesma conta)
vec3 pint(vec3 c) { return c * (c * 0.62 + 0.38); }

// inclinação da superfície; x ao longo de T, y ao longo de B (B aponta para o topo da imagem)
vec2 det_xy(vec2 uv, float layer) { return texture(det_n, vec3(uv, layer)).rg * 2.0 - 1.0; }
// multiplicador de cor, 1 = neutro
float det_tone(vec2 uv, float layer) { return texture(det_h, vec3(uv, layer)).r * 2.0; }
vec3 det_bend(vec3 n, vec3 t, vec3 b, vec2 d, float s) { return normalize(n + (t * d.x + b * d.y) * s); }
// eixo dominante: escolhe o plano de projeção e devolve a base
void det_axis(vec3 p, vec3 n, out vec2 uv, out vec3 t, out vec3 b) {
	vec3 a = abs(n);
	if (a.y > max(a.x, a.z) * 1.05) { uv = p.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, -1.0); }
	else if (a.x > a.z) { uv = vec2(p.z, -p.y); t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	else { uv = vec2(p.x, -p.y); t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
}
// repetições por metro de cada camada quando o material vem do vértice (COLOR.a, ver MB.mat)
const float DET_S[20] = { 0.42, 0.5, 0.33, 0.8, 0.45, 0.72, 0.45, 0.33, 0.33, 0.33, 0.33, 0.33, 0.4, 1.8, 0.7, 0.5, 1.0, 0.5, 1.0, 0.33 };
const float DET_B[20] = { 0.6, 0.95, 0.9, 0.6, 0.9, 1.2, 1.3, 0.9, 0.8, 1.0, 0.8, 1.1, 0.7, 0.8, 1.2, 1.0, 1.0, 0.8, 1.4, 0.8 };
// COLOR.a guarda o material: 1 = liso; 1 - (camada + 1) * 0.02 = camada
int det_id(float a) { return int((1.0 - a) * 50.0 + 0.5) - 1; }
