# Modelos provisórios

Lista do que foi feito "para funcionar" (blocos montados no código, sem Blender) e precisa virar
modelo de verdade. Ao trocar um item por modelo do Blender, marcar aqui (e anotar o script em
`art/`). Levantado em 2026-12-03.

## Feitos só com blocos no código

### Cenas da história

- [x] **Brumavale, a vila do padre** (2026-12-03): peças no Blender (`art/brumavale/village.py`,
  asset FC_Village 123359977426959, importadas por `art/brumavale/import_village.luau` em
  `ServerStorage/VillageProps`): três tipos de casa, igreja com torre, campanário aberto e sino,
  ferraria, celeiro, poço, banquete, barraca, poste, banco com o diário, alçapão do porão,
  a porta da igreja em duas folhas que abrem, lápides, covas, túmulos, alçapão de ferro, muro, cerca, carroça, barril, caixote, feno, lenha,
  varal, árvore seca, placa. Falta: interiores (casas e igreja), o sino tocando, as pegadas ainda
  são blocos finos, e a Lia e o padre seguem com roupas emprestadas.
- [x] **As arenas da história** (2026-12-24; `src/campaign/server/ArenaScenes.luau`): peças em
  `art/scenes`, importadas em `ServerStorage/SceneProps` por `art/scenes/import_scenes.luau`.
- [x] **Khaz-Dorun** (2026-12-24, `art/scenes`; antes: `src/campaign/server/KhazDorun.luau`): trilha e penhascos, o portão de duas
  folhas, as estátuas de anões, o salão (pilares, tochas, mesa do conselho), a Forja Velha (molde
  do sino, livro no púlpito, fornalha).
- [x] **Ninho de Brasa** (2026-12-24, `art/scenes/ninho.py`; falta animar o dragão; antes: `src/campaign/server/Ninho.luau`): o dragão Ignarth (blocos, parado),
  correntes e pilares, cratera, rachaduras de lava, selo de bronze, pedra de oferenda.
- [x] **Elarin** (2026-12-24, `art/scenes`; antes: `src/campaign/server/Elarin.luau`): a árvore-mãe (cilindro com blocos); as
  outras árvores são as do campo de luta aumentadas.
- [x] **A Torre do Sino** (2026-12-24, `art/scenes`; antes: `src/campaign/server/Torre.luau`): a torre (cilindro), o sino, a porta,
  a planície de cinza, as árvores mortas.

### Criaturas

- [x] **O lobo** (2026-12-24): modelo do Blender em `ServerStorage/NpcParts/Lobo`, com juntas
  (`Enemies.BuildBeast`) e movimentos em `client/WolfAnims.luau`.
- [ ] **O dragão**: modelado em 2026-12-24; falta animar.

### Tabuleiro de viagem

- [ ] **O tabuleiro** (`src/campaign/server/TravelBoard.luau`): hexágonos (três caixas cada),
  morros, montanhas, rio e ponte, as casinhas de Pedravelha e Brumavale, o Javali Manco, os totens
  "?", a mesa, a base dourada da peça do grupo.

### Lobby

- [ ] **Cenários de cada raça na criação de personagem** (`src/client/CreatorStage.luau`):
  cercas, feno, troncos, samambaias, rochas, pilares, forja, espinhos de basalto (simples de
  propósito, com névoa; dá para melhorar).

## Do Blender, mas crus

- [ ] **As armas** (`art/combat/weapons.py`): blocos simples, sem detalhe.
- [x] **O capuz dos bandidos** (`art/npc/bandits.py`): refeito em 2026-12-24.

## Personagens com roupa emprestada

- O mercador da estrada já tem peças próprias (gorro, mochila de mascate, bolsa:
  `art/npc/merchant.py`, asset 131806085572849, `ServerStorage/NpcParts/Merchant`).

- O padre (roupa de Peregrino preta), a Lia (figura de jogador menor), a Hilda (Batedora), a
  Aelwen (Caçadora), o guarda e os conselheiros de Khaz-Dorun (roupas dos jogadores).

## Já feitos no Blender (referência)

Taverna e móveis (`art/tavern`), campo de luta (`art/combat/field.py`), cabana do acampamento
(`art/camp`), o Guia (`art/npc/guide.py`), bandidos (`art/npc/bandits.py`), dados (`art/dice`),
roupas, cabelos, orelhas élficas, chifres de dragão.
