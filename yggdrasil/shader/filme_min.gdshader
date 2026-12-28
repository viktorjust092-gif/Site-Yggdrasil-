// Modo compativel: so mostra a cena.
shader_type canvas_item;
uniform sampler2D tela : repeat_disable, filter_linear; uniform float preto = 0.0; uniform float barra = 0.0;
void fragment() { COLOR = vec4(texture(tela, UV).rgb * (1.0 - preto) * step(barra * 0.11, min(UV.y, 1.0 - UV.y)), 1.0); }
