# Shockwave

Tiro em primeira pessoa com poderes, em Godot 4.5.1. A cidade de Áurion, os personagens, a arte e o som são originais.

- **Campanha:** 16 setores em 3 atos, 12 chefes, missões secundárias, diários e 3 finais. A Nova Volta altera os setores; o terceiro final exige a terceira volta.
- **Modos:** Campanha, Chefes, Sobrevivência, Descida, Corrida.
- **Arsenal:** 10 armas com 3 munições cada (exceto o Gancho), 10 Centelhas, 18 válvulas, lojas e sintonia de máquinas.

## Rodar e gerar o APK
```
godot --path .                 # jogar no computador
bash tools/build_apk.sh        # gera build/Shockwave.apk
```
O script usa a chave `~/.shockwave/shockwave.keystore` (cria uma se não existir). Ela **não** vai para o repositório. Atualizar o jogo no mesmo celular exige a mesma chave.

## Testes
```
godot --headless --path . --fixed-fps 60 -- --bot --volta=1 --from=0 --to=15
godot --headless --path . --fixed-fps 60 -- --bot --mode=chefes --secs=60      # sobrevivencia, descida, corrida
godot --headless --path . --fixed-fps 60 -- --sim --part=inimigos              # chefes, armas, andar
xvfb-run godot --path . --fixed-fps 60 -- --sim --part=toque --touch
xvfb-run godot --path . --fixed-fps 60 -- --shots --ids=palacio,cais --out=/tmp
```
Texturas e áudio são gerados por `tools/make_assets.py`. Fontes: Smythe e Barlow Condensed (OFL).
