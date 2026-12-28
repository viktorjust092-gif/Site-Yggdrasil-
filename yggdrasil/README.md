# Cinzas de Yggdrasil

RPG de ação isométrico, sombrio e melancólico, feito em **Godot 4.5.2** (GDScript, renderizador Compatibility). Tudo é gerado por código: malhas, animações, texturas, sons e música.

## O jogo

- **18 classes**, cada uma com 6 habilidades e 4 passivas: Vanguarda, Berserker, Ceifador, Demolidor, Arcanista, Tempestário, Criomante, Necromante, Caçador, Pistoleiro, Sombra, Inquisidor, Druida, Andarilho do Vazio, Elegista, Hemomante, Piromante e Monge.
- **Fusão de duas classes** a partir do nível 10: 153 combinações com nome próprio e uma Fusão Suprema que troca os elementos das duas.
- **21 tipos de arma**: espadas, foices, machados, arcos, pistolas, canhão de mão, bombas, cajados, alaúde, sino fúnebre e outras.
- **Builds**: 12 runas (até 3 por habilidade), 20 poderes lendários, 30 afixos, constelação com 16 estrelas que mudam as regras, atributos livres.
- **Mundo de 44 × 44 km (1.936 km²)**, 12 reinos, milhares de terras com nome, 16 tipos de lugar. É gerado por semente fixa: igual para todos, montado em volta do jogador.
- **Semiaberto**: o Véu sela cada reino até o Guardião anterior cair.
- **Campanha de 12 atos**, dois finais, 24 memórias escondidas.
- **Nível máximo 10.000**. Depois da história: Fendas sem limite, contratos, nêmesis, juramentos.
- **Imagem**: reflexo planar no chão molhado, sombra própria, feixes de luz volumétricos em baixa resolução, brilho, ACES, FXAA e correção de cor por reino. Nenhuma luz do motor é usada: sol, sombra e 5 pontos de luz saem em uma só passada (`shader/comum.gdshaderinc`), então cada material tem uma única versão para o driver compilar.
- **Desempenho**: a qualidade inicial é escolhida pelo chip gráfico (`G._perfil`), a resolução da cena se ajusta sozinha (`Palco.ritmo`) e há limite de 30, 60 ou 120 quadros por segundo.

## Controles

| | Celular | PC |
|---|---|---|
| Mover | lado esquerdo da tela | WASD |
| Atacar | botão grande | clique esquerdo |
| Habilidades | botões (arraste para mirar) | clique direito, 1 a 5 |
| Esquivar / poção / fusão | botões | espaço / Q / R |
| Interagir | botão central | F |
| Menus | ícone abaixo do minimapa | I, C, K, T, M, J, Esc |

## Gerar o APK

```bash
bash tools/build_apk.sh   # build/CinzasDeYggdrasil.apk
```

Precisa de Godot 4.5.2 com export templates, Java e `apksigner`. A chave de assinatura é criada em `~/.cinzas`, fora do repositório. Guarde-a: sem a mesma chave o Android não aceita atualizar o jogo instalado.

## Versão de PC

```bash
bash tools/build_pc.sh    # build/CinzasDeYggdrasil-Windows.zip e -Linux.zip
```

Tela cheia (F11), V-Sync, 30/60/120/livre quadros por segundo, qualidade Ultra e controle: analógicos movem e miram, RT ataca, LT LB RB X Y B usam habilidades, A esquiva, direcional interage e bebe poção, Start abre os menus (o analógico vira cursor). Ver `src/pc.gd`.

## Estrutura

- `src/`: jogo. `jogo.gd` dirige, `combate.gd` resolve lutas, `mundo.gd` e `terra.gd` geram o terreno, `palco.gd` cuida da imagem.
- `data/`: classes, itens, reinos e história.
- `shader/`: materiais, criaturas, ar, água, céu e cor.
- `tools/`: geradores de textura e som, `chk.sh` (sintaxe) e `bot.gd` (joga sozinho e mede; veja as funções no arquivo). Exemplo: `godot --path . --fixed-fps 60 -- historia 2 0 1`.

## Partida segura

No celular, `src/partida.gd` prepara um efeito gráfico por vez e grava em `user://partida.json` em qual está. Se o driver do aparelho derrubar o jogo, a próxima abertura desliga só aquele efeito (`G.sem`) e mostra o nome dele. Em Opções dá para religar tudo. No PC, use `PARTIDA=1` para testar.
