#!/usr/bin/env python3
"""Atlas de letreiros (campo de distância), 4 colunas x 16 linhas, célula 256x64. Saída: assets/signs.png
0-31 lojas, 32-47 adesivos de veículos e placas de rua, 48-63 placas de carro. As letras das aeronaves vão em assets/signs_air.png."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt as edt

W = ["HOTEL", "FARMÁCIA", "BAR", "PIZZARIA", "CASSINO", "BOATE", "MOTEL", "PADARIA", "LANCHES", "AÇAÍ", "CINEMA", "KARAOKÊ",
     "TATUAGEM", "SUSHI", "BANCO", "MERCADO", "PETISCOS", "DISCOTECA", "BARBEARIA", "LOTERIA", "ACADEMIA", "SORVETES",
     "CHURRASCO", "ÓTICA", "24 HORAS", "FLIPERAMA", "LIVRARIA", "FLORES", "PASTEL", "CAFÉ", "RÁDIO 88", "SAPATOS",
     "POLÍCIA", "TÁXI", "BOMBEIROS", "ESCOLAR", "SORVETE", "TRANSLOG", "ZAPT!", "CITY BUS", "CENTRO", "PETROMAR",
     "ORELHÃO", "JORNAIS", "PONTO", "PARE", "ALUGA-SE", "PROMOÇÃO",
     "GNG4C17", "RIO7E22", "BRA2F19", "NEO5N88", "PRA1A66", "FLA3M30", "SOL8J41", "MAR6K05", "KRK9R99", "LUA0L12",
     "TUC4B73", "ONC2S58", "CAP1T80", "VIC3Y44", "ZEN7T21", "AXE6W37"]
here = os.path.dirname(os.path.abspath(__file__))
fontf = os.path.join(here, "..", "assets", "barlow6.woff2")
try:
    ImageFont.truetype(fontf, 40)
except OSError:
    fontf = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
AR = ["PP-GTA", "PT-VCE", "PR-RIO", "PU-MSQ", "PP-CAN", "PT-MAR", "PR-ACR", "PT-KNG",
      "PR-JET", "PT-CRG", "PR-GNG", "14-BIS", "GANGSTER AIR", "POLÍCIA", "FAB 4521", "PP-HEL",
      "PR-VIP", "TÁXI AÉREO", "RESGATE", "FAB", "ESCOLA DE VOO", "NEON CARGO", "LINHAS AÉREAS", "ACROBACIA",
      "PT-SOL", "PP-LUA", "PR-MAR", "PT-NEO", "1932", "01", "27", "88"]
K = 4


def atlas(W, nome):  # 4 colunas de 256 px, células de 64 px de altura
    nl = (len(W) + 3) // 4
    at = np.zeros((64 * nl, 1024), np.uint8)
    for i, w in enumerate(W):
        im = Image.new("L", (256 * K, 64 * K), 0)
        d = ImageDraw.Draw(im)
        s = 58 * K
        while True:
            f = ImageFont.truetype(fontf, s)
            b = d.textbbox((0, 0), w, font=f)
            if b[2] - b[0] < 226 * K and b[3] - b[1] < (46 if i < 48 else 54) * K:
                break
            s -= 2
        d.text((128 * K - (b[0] + b[2]) / 2, 32 * K - (b[1] + b[3]) / 2), w, fill=255, font=f)
        a = np.array(im) > 127
        sd = (edt(a) - edt(~a)) / K
        sd = sd.reshape(64, K, 256, K).mean((1, 3))
        v = np.clip(0.5 + sd / 16.0, 0, 1)
        x, y = (i % 4) * 256, (i // 4) * 64
        at[y:y + 64, x:x + 256] = (v * 255).astype(np.uint8)
    Image.fromarray(at).save(os.path.join(here, "..", "assets", nome), optimize=True)


atlas(W, "signs.png")
atlas(AR, "signs_air.png")  # matrículas e companhias aéreas, 4 x 8
print(fontf)
