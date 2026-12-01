# FantasyCampaign — Decisões de design

Registro vivo das escolhas de features do jogo. Cada decisão tem data; quando uma
decisão muda, a antiga é riscada ou substituída aqui (não apagada sem nota).

## Visão

- Levar uma campanha de mesa estilo D&D para um jogo visível e épico. Fantasia medieval/sombria.
- Campanha single ou multiplayer.
- Tema dos personagens: mercenários que se reúnem numa taverna para uma campanha.

## Regras gerais

- **Sem texto explicativo na UI** (2026-11-28): nada de "Clique para…", "Girar" etc.
  Interações intuitivas (arrastar com o mouse, ícones). Nomes de categorias e itens podem.
- Paleta de UI: marrom + dourado. Fontes medievais.
- Input isolado para adaptar a console/gamepad depois.

## Personagem

- **Corpo** (2026-11-28): todos R6, corpo de blocos clássico. O avatar Roblox do jogador é ignorado.
- **Tipo de corpo**: masculino/feminino (começa masculino). Mesmo corpo de blocos; o feminino usa
  o torso "Roblox Girl" (ampulheta). Gênero aparece pelo rosto, cabelo e roupa.
- **Altura**: 5 níveis discretos (o do meio é o padrão).
- **Assets próprios**: cabelo, roupas e rostos feitos no Blender a partir de referências do usuário.
  Itens do catálogo são só placeholders. Rostos mais realistas, expressões sérias.
- **Personalização**: tipos com setas + cores clicáveis. Acontece numa cena clara que combina com
  a raça (vila para humanos, bosque com névoa para elfos…).

## Raças

- **Escolha da raça** (2026-11-28): não é uma opção de menu. Tela preta com os símbolos das raças;
  clicar mostra a lore e por que a raça é boa, antes da personalização.
- **Tela de raças** (2026-12-01): vem antes da personalização. O jogador clica no símbolo de
  uma raça; o símbolo acende, aparece alguém daquela raça e um texto curto sobre ela. A escolha é
  confirmada num botão no centro, embaixo.
  - Layout (2026-12-01): mesmo esqueleto do criador. Símbolos numa coluna vertical à esquerda
    (estandarte/pilar com medalhões), personagem 3D no centro sob uma luz de cima, painel de lore
    à direita (nome, 2–3 frases, 2–3 virtudes com ícone), botão Confirmar no centro embaixo,
    visível só depois de escolher.
  - Fundo escuro (2026-12-01): quase preto com névoa leve e brasas douradas; a luz sobre o
    personagem tinge a cena com a cor da raça (humano quente, elfo prata esverdeado, anão forja,
    draconato brasa, aasimar branco dourado).
  - **Feito** (2026-12-01): o personagem fica numa sala escura 3D de verdade, iluminada por um
    holofote da cor da raça. A cada escolha alterna entre a figura masculina e a feminina, e dá
    para girar arrastando. Símbolos: espada com louros (Humano), lua com folha (Elfo), martelo
    sobre montanhas (Anão), olho de dragão (Draconato), asas com auréola (Aasimar).
  - Ajustes (2026-12-01): sem caixas em volta dos símbolos nem do nome/lore (direto sobre a cena
    escura); símbolos mais à esquerda; as características ficam **em negrito dentro do texto**,
    sem marcadores.
  - **Textos provisórios** (2026-12-01): a lore e as características que aparecem na tela são
    placeholders. Nenhuma característica de raça foi aprovada ou aplicada no jogo ainda.
  - Fluxo: raças → Confirmar → criador. A seta de voltar do criador reabre as raças; escolher de
    novo a mesma raça mantém o visual que o jogador já tinha montado.
- **5 raças por enquanto** (2026-11-30):
  1. **Humano**: personalização pronta.
  2. **Elfo**
  3. **Anão**
  4. **Draconato**
  5. **Aasimar** (2026-11-30): a raça mágica, de sangue celestial.
- Cores incomuns de cabelo/olhos (ex.: para elfos e a raça mágica) entram como opções restritas à raça.
- **Ordem de produção** (2026-11-30): Elfo primeiro, depois as outras.

### O que muda em cada raça

| Raça | Corpo | Cabeça / traços | Cores próprias |
|---|---|---|---|
| Humano | Padrão | Rostos, cabelos e barbas atuais | 6 tons de pele naturais |
| Elfo | Padrão | Orelhas pontudas (2026-12-01): folha pontuda saindo para fora, para cima e para trás, com borda e concha; na cor da pele. **Feito.** | Pele do porcelana ao "noturno" (tons drow); cabelo prata, platina e luar; olhos verdes, violeta, dourados e gelo. **Feito no código.** |
| Anão | **Só escala menor** (2026-11-30): o humano reduzido inteiro (80%), sem mudar proporções. **Feito.** | Barbas em destaque (*a fazer*) | 6 tons de pele mais corados. **Feito.** |
| Draconato | Padrão | **Cabeça de bloco** (2026-11-30): rosto com olhos reptilianos, escamas pintadas, chifres como acessório; sem cabelo (*a fazer*; hoje usa rosto humano, careca) | 8 cores de escama pela linhagem. **Feito.** |
| Aasimar | Padrão | Olhos brilhantes; asas de luz só ao usar o poder (*a fazer*) | 5 tons de pele; cabelo radiante e pérola; olhos dourados e prateados. **Feito.** |

## Roupas e equipamento

- **Um único slot de roupa** (2026-11-29): como heróis de história, o personagem usa as mesmas
  roupas a jornada toda. A progressão vem de armas e acessórios. Roupas achadas depois são quase
  sempre cosméticas; só roupas míticas raras têm atributos.
- Roupas casuais de gente comum (trabalhadores, veteranos, andarilhos), não de nobres.
  Cada roupa tem personalidade própria e cerca de 3 cores próximas e apagadas.
- Mobilidade: sem saias/vestidos longos e sem painéis na frente/atrás abaixo da cintura
  (o R6 balança o quadril até 74°). Ombros sempre cobertos. Sem capas/capuzes por enquanto.
- Regras técnicas: `art/clothes/OUTFIT_RULES.md`.

## Próximas features

- Equipamento inicial (depois da criação de personagem).

## Em aberto

- Estilo de combate (turnos x tempo real; PvE x chefes/NPCs).
- Tela de escolha de raça (símbolos + lore) ainda não existe; hoje o criador abre direto no Humano.
