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
- **Símbolos acesos não cobrem os vizinhos** (2026-12-02): o halo de um símbolo nunca passa por
  cima dos outros.
- **Tudo é interativo** (2026-12-02): todo botão reage ao mouse — ao passar por cima clareia e
  cresce um pouco, ao clicar afunda e volta com mola. Elementos importantes (ex.: símbolos de
  raça) têm efeito mais rico (halo de luz, onda dourada ao escolher).

## Estrutura do jogo

- **Cenários, não mundo aberto** (2026-12-02): o jogo é feito de escolhas e lutas em cenários.
  Ao entrar num cenário, cada jogador fica numa posição e age por **ações**.
- **Uma ação de cada vez, como numa mesa de D&D** (2026-12-02): só um jogador "fala com o
  mestre" por vez. Se alguém usou *Percepção*, ninguém usa outra ação (ex.: *Detectar
  armadilhas*) até o dado ser rolado e resolvido. Se der certo, o jogador recebe a informação
  (achou um objeto, viu uma armadilha) e ainda pode agir sobre ela antes de liberar a vez. Os
  jogadores podem conversar entre si o tempo todo.
- **Dois modos** (2026-12-02):
  - **Livre** (conversa com NPC, quebra-cabeça, exploração): qualquer um pode agir, sem ordem,
    mas uma ação de cada vez.
  - **Em ordem** (combate): cada jogador age na sua vez, numa ordem definida (por velocidade,
    por exemplo).
- ~~Dado com chance visível (% de sucesso ao lado do dado)~~ → substituído (2026-12-02) pela
  interface de ações abaixo: sem %, o jogador vê o dado e o valor mínimo.
- **Rolagem na sorte, somando atributo** (2026-12-02): o resultado vem do dado de verdade, com
  animação. O atributo **soma no número**, como no D&D. Se a soma não chega ao **mínimo** da
  ação, ela falha; se passa, quanto mais alto, **mais eficaz** (num ataque, mais dano). Assim um
  ataque deixa de ser só "acertou ou errou" e passa a ser "foi eficaz ou não". O dado muda com a
  ação: adaga d4, espada d8, machado d12; magias têm dados próprios. **Uma rolagem só** por ação
  (nada de rolar acerto e depois dano), para ninguém ficar esperando.
- **Atributos pesam mais com o tempo** (2026-12-02): é aceitável que, perto do fim do jogo, os
  atributos influenciem mais que a sorte. No começo, o dado manda.
- **Interface de ações** (2026-12-02): as ações ficam embaixo na tela, cada uma com o ícone do seu
  dado ao lado (d4, d12…). Ao escolher uma ação, o dado aparece grande no centro da tela com o
  valor mínimo embaixo (ex.: "valor mínimo: 8"). No futuro, skins de dados (só depois do jogo
  100%).
- **Quem não está agindo assiste** (2026-12-02): todos veem na própria tela a rolagem do dado e a
  animação da ação/conjuração de quem age, com um indicador de quem está agindo (a câmera vai
  para o personagem dele).
- **Pedido de vez** (2026-12-02): nos momentos de um por vez, o jogador pede para agir ("Eduardo
  quer agir!"), para ninguém sair fazendo qualquer coisa. Nos momentos livres, cada um age por
  si; ex.: eu uso Percepção e descubro que o NPC está nos enganando enquanto o time decide se
  aceita as maçãs.
- **Log de ações** (2026-12-02): no canto direito, um registro do que cada um fez ("Eduardo usou
  Percepção"), como o feed de jogos de tiro ou do LoL. O jogo é pensado para jogar em call: mesmo
  que só eu veja o resultado da minha ação, as decisões são do time.
- **Tempo limite** (2026-12-02): cada decisão tem um tempo limite, para os jogadores não fazerem
  tudo sem custo.
- **Sem ação de "Ajudar"** (2026-12-02): cada um tem a sua ação.

## Multijogador e progresso

- **Host** (2026-12-02): quem cria a lobby é o host e fica com o **progresso da história** e do
  próprio personagem. Os outros jogadores guardam só o **personagem** e entram na lobby do host
  para continuar com ele. O grupo pode continuar de onde parou mesmo com um jogador a menos.
- **Vagas de personagem**: no futuro, 2 ou 3 personagens salvos por jogador.

## Atributos, classes e habilidades

- **Seis atributos** (2026-12-02): **Força, Agilidade, Vigor, Intelecto, Percepção e Carisma**.
- **O atributo soma direto no dado** (2026-12-02): cada ponto é +1 no resultado (Força 4 = "+4").
- **Progressão lenta** (2026-12-02, corrigida): por nível, as raças ganham **+3** (1 livre + 1 em
  cada um dos dois atributos de afinidade); o **Humano ganha +2** livres, mas **começa com 2
  pontos a mais já alocados**. A lentidão combina com o ritmo de um RPG de mesa.
- **Valores iniciais por raça** (2026-12-02): sem distribuição inicial; **cada raça começa com
  valores próprios**, e **ninguém começa com atributo em 0** (ou quase ninguém).
- **Valores iniciais** (2026-12-02, aprovados): Humano 2/2/3/2/2/3 (14 pontos); Elfo 1/3/1/4/2/1;
  Anão 3/1/4/2/1/1; Draconato 4/1/2/1/1/3; Celestial 1/1/1/2/3/4 (12 pontos cada), na ordem
  Força/Agilidade/Vigor/Intelecto/Percepção/Carisma.
- **Nível máximo**: 10 por enquanto (2026-12-03); será balanceado durante a criação.
- **Armas fortes rolam mais dados ou dados maiores** (2026-12-02): o poder vem da arma. Mesmo
  tirando sempre acima de 10 num d12, uma arma fraca dá pouco dano. É isso que segura o
  atributo de pesar mais que a sorte cedo demais.
- **Armas quebram** (2026-12-02): se o resultado passa muito do que a arma aguenta, ela pode
  quebrar; um ferreiro conserta, ou a arma se perde.
- **Sem redistribuir pontos** por enquanto (2026-12-02).
- **Cinco classes do D&D** (2026-12-02): Guerreiro, Ladino, Patrulheiro, Mago e Clérigo.
- **A classe é definida pela arma** (2026-12-02, corrigida): as habilidades de classe são as
  **habilidades da arma**, e cada uma exige um **atributo mínimo**. **Dá sempre para trocar de
  arma**, e com ela de classe.
- **Três árvores de habilidades por RAÇA** (2026-12-02, corrigida), liberadas com o nível, cada
  uma com mecânicas próprias da raça:
  - **Humanos:** tenacidade, espírito de viver, "até a morte"; estilo voltado a aumentar o dano
    do grupo.
  - **Elfos:** invocações de seres mágicos e interações com eles.
  - **Anões:** forja, metalurgia, criar e fortalecer equipamentos; efeitos como visão noturna.
  - **Draconatos:** transformação gradual em dragão, controle avançado de fogo, resistências.
  - **Celestiais:** magias de luz fortes, grandes curas, voo aprimorado.
  - Nomes e exemplos das árvores: os da proposta (Tenacidade/Espírito de viver/Comando; Invocação/
    Vínculo/Feérico; Forja/Metalurgia/Profundezas; Transformação/Chama/Escamas; Luz/Graça/Asas),
    aprovados como direção (2026-12-02).
  - **As habilidades liberam só pelo nível** (2026-12-02), sem pontos de habilidade.
- **Habilidades no centro do jogo** (2026-12-02): muitas habilidades, bem trabalhadas, bem
  modeladas e dinâmicas, com muitas cores e bem fantasiosas.

## Personagem

- **Corpo** (2026-11-28): todos R6, corpo de blocos clássico. O avatar Roblox do jogador é ignorado.
- **Tipo de corpo**: masculino/feminino (começa masculino). Mesmo corpo de blocos; o feminino usa
  o torso "Roblox Girl" (ampulheta). Gênero aparece pelo rosto, cabelo e roupa.
- **Altura**: 5 níveis discretos (o do meio é o padrão).
- **Assets próprios**: cabelo, roupas e rostos feitos no Blender a partir de referências do usuário.
  Itens do catálogo são só placeholders. Rostos mais realistas, expressões sérias.
- **Personalização**: tipos com setas + cores clicáveis. Acontece numa cena clara que combina com
  a raça (vila para humanos, bosque com névoa para elfos…).
  - (2026-12-02) Arrastar o mouse **gira o personagem**, não a câmera. Cada raça tem seu cenário
    de personalização, simples, mas que cobre a tela toda e combina com a raça. **Feito**: a
    profundidade vem da **névoa** (poucas peças simples perto, mais delas sumindo na névoa e o céu
    todo na cor da névoa), em vez de modelos grandes.
    - Humano: campo aberto com cercas de madeira, fardos de feno e uma estrada de terra, névoa
      quente de fim de tarde.
    - Elfo: bosque de troncos altos com samambaias e névoa verde-prateada.
    - Anão: salão na rocha com pilares e uma forja acesa ao lado.
    - Draconato: campo de basalto com picos, rachaduras de lava e névoa vermelha.
    - Celestial: terraço de pedra clara com colunas, sobre um mar de nuvens, céu azul-pálido.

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
    draconato brasa, celestial branco dourado).
  - **Feito** (2026-12-01): o personagem fica numa sala escura 3D de verdade, iluminada por um
    holofote da cor da raça. A cada escolha alterna entre a figura masculina e a feminina, e dá
    para girar arrastando. Símbolos: espada com louros (Humano), lua com folha (Elfo), martelo
    sobre montanhas (Anão), olho de dragão (Draconato), asas com auréola (Celestial).
  - Ajustes (2026-12-01): sem caixas em volta dos símbolos nem do nome/lore (direto sobre a cena
    escura); símbolos mais à esquerda; as características ficam **em negrito dentro do texto**,
    sem marcadores.
  - **Textos provisórios** (2026-12-01): a lore e as características que aparecem na tela são
    placeholders. Nenhuma característica de raça foi aprovada ou aplicada no jogo ainda.
  - Ajustes (2026-12-02): personagem um pouco menor; nome e lore um pouco acima do centro; texto
    mais longo. **O negrito marca os atributos que a raça favorece** (nomes de atributos do D&D
    até o nosso sistema de atributos ser decidido).
  - Fluxo: raças → Confirmar → criador. A seta de voltar do criador reabre as raças; escolher de
    novo a mesma raça mantém o visual que o jogador já tinha montado.
- **5 raças por enquanto** (2026-11-30):
  1. **Humano**: personalização pronta.
  2. **Elfo**
  3. **Anão**
  4. **Draconato**
  5. **Celestial** (2026-11-30, renomeada de "Aasimar" em 2026-12-02): a raça mágica, de sangue celestial.
- **Raça não prende classe** (2026-12-02): qualquer raça joga com qualquer classe. A raça
  favorece certas classes pelos atributos. Ex.: um elfo, com afinidade com magia, pode ser
  guerreiro e usar magia de fortalecimento.
- **Rostos por raça** (2026-12-02): cada raça terá rostos próprios, como no mundo real povos de
  continentes diferentes têm traços faciais diferentes. **Base:** os rostos humanos;
  nos Celestiais, Draconatos e Elfos, mudar algumas coisas e acrescentar detalhes.
  **Por enquanto não** (2026-12-02): todas as raças usam os rostos humanos; só os Celestiais
  têm diferença (olhos e marcas brilhantes, já feitos).
- **Cabelos e barbas do catálogo** (2026-12-02): mais opções de placeholder, escolhidas para não
  destoar do estilo medieval (sem óculos, laços, neon ou cabelo espetado de anime). Barbas 3D
  (cheia, trançada, ancestral, costeletas, cavanhaque pontudo) ao lado das barbas desenhadas.
- **Roupa com braços à mostra** (2026-12-02): uma roupa masculina e uma feminina que mostram
  mais os braços, para dar para ver as peles das raças. **Feito**: Lenhador (M5, antebraços de fora)
  e Caçadora (F5, braços de fora, braçadeira de arqueira só no antebraço esquerdo).
- **Barbas 3D por cima da roupa** (2026-12-02): as barbas do catálogo ficavam metade dentro da
  roupa. Agora elas ficam mais volumosas (mais grossas de frente para trás) e inclinadas para
  frente a partir do queixo, apoiadas sobre a roupa, sem nenhuma parte visível dentro dela em
  nenhuma roupa masculina.
- **Adornos de cabelo** (laços, presilhas, grampos): ideia **pausada** (2026-12-02), não vamos
  investir nisso agora. Rascunho em `art/hair/decor/`.
- Cores incomuns de cabelo/olhos (ex.: para elfos e a raça mágica) entram como opções restritas à raça.
- **Ordem de produção** (2026-11-30): Elfo primeiro, depois as outras.

### O que muda em cada raça

| Raça | Corpo | Cabeça / traços | Cores próprias |
|---|---|---|---|
| Humano | Padrão | Rostos, cabelos e barbas atuais | 6 tons de pele naturais |
| Elfo | Padrão | Orelhas pontudas (2026-12-01): folha pontuda saindo para fora, para cima e para trás, com borda e concha; na cor da pele. **Feito.** | Pele do porcelana ao "noturno" (tons drow); cabelo prata, platina e luar; olhos verdes, violeta, dourados e gelo. Pele (2026-12-02): os tons humanos, mais pálidos. **Feito.** |
| Anão | **Só escala menor** (2026-11-30): o humano reduzido inteiro (80%), sem mudar proporções. **Feito.** | Barbas em destaque: as barbas 3D foram ajustadas e as ruins retiradas (2026-12-02). **Feito.** | Pele (2026-12-02): os mesmos tons dos humanos. **Feito.** |
| Draconato | Padrão | **Cabeça de bloco** (2026-11-30): rosto com olhos reptilianos, escamas pintadas, chifres como acessório; sem cabelo (chifres **feitos** em 2026-12-02: par principal subindo e varrendo para trás + par pequeno atrás das têmporas, cor de chifre própria; rosto reptiliano e escamas **adiados** em 2026-12-02: o visual atual basta por enquanto) | Escamas (2026-12-02): vermelho (a cor natural) escurecendo com a pigmentação até um marrom avermelhado, 6 tons; **não chega ao preto**, para as linhas pretas do rosto continuarem visíveis. **Feito.** Tem cabelo (2026-12-02). |
| Celestial | Padrão | Olhos brilhantes; asas de luz só ao usar o poder (fica para a fase de habilidades) | Pele (2026-12-02): de azul claro a branco, pela mana na pele, 6 tons; cabelo radiante e pérola; olhos dourados e prateados. **Feito.** Diferença física (2026-12-02): **olhos que brilham**, **marcas de mana luminosas no rosto** (estrela na testa e arcos nas maçãs do rosto) e uma **aura** de partículas de luz com um brilho azul suave. **Feito.** |

## Roupas e equipamento

- **Um único slot de roupa** (2026-11-29): como heróis de história, o personagem usa as mesmas
  roupas a jornada toda. A progressão vem de armas e acessórios. Roupas achadas depois são quase
  sempre cosméticas; só roupas míticas raras têm atributos.
- Roupas casuais de gente comum (trabalhadores, veteranos, andarilhos), não de nobres.
  Cada roupa tem personalidade própria e cerca de 3 cores próximas e apagadas.
- Mobilidade: sem saias/vestidos longos e sem painéis na frente/atrás abaixo da cintura
  (o R6 balança o quadril até 74°). Ombros sempre cobertos. Sem capas/capuzes por enquanto.
- Regras técnicas: `art/clothes/OUTFIT_RULES.md`.

## Taverna (lobby) (2026-12-02)

- Ao confirmar o personagem, a tela escurece e o jogador aparece **sentado num banco do balcão de
  uma taverna, de costas para a câmera (travada)**, bem começo de RPG. Quem já tem personagem
  entra direto ali. Essa taverna também é o **primeiro cenário**: em outro place o jogo começa dela.
- **Menu do grupo no canto direito**: Grupo (até **4**, um banco para cada), Convidar (jogadores
  do servidor que estão na taverna) e Convites (os recebidos, com aceitar/recusar). Quem aceita
  passa a sentar no banco ao lado. Dá para sair do grupo.
- **Feito** (2026-12-02): balcão com 4 bancos, prateleiras com garrafas, lampiões, barris e um
  quadro de avisos na parede. Cada grupo tem a sua cópia da taverna (grupos não se misturam).
  Convites testados só com um jogador até agora; falta testar com 2+ jogadores.
- **Nome do personagem** (2026-12-02): depois de confirmar o personagem, aparece uma caixa para
  digitar o nome dele (2 a 20 letras, com acentos, espaço, apóstrofo e hífen; passa pelo filtro de
  texto do Roblox). Fica salvo com o personagem e é o nome que aparece no grupo e nos convites.
  Personagens salvos antes disso pedem o nome ao entrar.
- Interface (2026-12-02): título **"Grupo"** acima dos nomes; os **nomes do grupo ficam à esquerda**, cada um numa faixa preta que
  some da esquerda para a direita; **Convidar e Convites num painel à direita**, no tamanho da
  tela grande.
- **Cenários bem feitos** (2026-12-02): o jogo funciona em cenários e eles precisam ser caprichados.
  A taverna virou um salão grande com **móveis modelados no Blender** (`art/tavern/props.py`):
  mesas com bancos e cadeiras, lareira de pedra com fogo, lustres de velas, porta, janelas,
  escada, barris, barris de chope, caixotes, sacos, tapetes, canecas, pratos e garrafas.
  **NPCs** montados com as mesmas roupas/cabelos/rostos dos jogadores: fregueses sentados nas
  mesas (de várias raças) e um **taverneiro** atrás do balcão, num estrado.
- **Começo do jogo (outro place, a fazer)**: uma cutscene de um **guia entrando pela porta** da
  taverna e falando com os jogadores (pergunta se são um grupo etc.), com diálogo em caixa e a
  futura interface do jogador já implementada.
- **Som** (2026-12-02): música de fundo de taverna (duas faixas instrumentais em sequência) e um
  clique de madeira em todos os botões.

## Tela de início, menu e slots (2026-12-02)

- **Tela de início**: fundo escuro com brasas subindo, o brasão e o nome "Campanha de Fantasia" em
  letra gótica dourada, e uma **barra de carregamento** que enche enquanto o jogo carrega (o
  place, os modelos e as figuras da tela de raças). Substitui a tela de carregamento do Roblox.
- **Menu**: "Começar" sob o logo (brilha forte ao passar o mouse); ao clicar, o logo sobe e
  aparecem os **slots de personagem**: 3, só 1 aberto por enquanto (os outros com cadeado).
  Slot com personagem mostra o **retrato** dele, nome e raça; slot vazio mostra "+" (cria um novo).
  O × de um slot pede **confirmação** (Excluir / Cancelar).
- **Nome**: pedido ao confirmar o personagem, numa caixa **no centro**, com **Cancelar** (volta
  ao criador). Nada de "..." nos botões.
- **Perfis**: cada jogador tem um perfil salvo com os slots (DataStore `Profile_v1`). Os dados
  são do jogo inteiro, então o place da campanha lê e grava o mesmo perfil. Personagens antigos
  foram migrados para o slot 1.
- **Taverna**: seta de **voltar ao menu** no canto; títulos (Grupo, Convidar, Convites) maiores e
  mais fortes que os nomes; sem o nome do Roblox sobre a cabeça; **câmera menos inclinada**, por
  trás dos bancos, mostrando os 4 do grupo lado a lado; os personagens do grupo **respiram** e
  olham em volta; NPCs bebem, conversam e gesticulam, o taverneiro limpa o balcão e uma garçonete
  anda entre as mesas; **burburinho de bar** (vozes e risadas) por cima da música.
- **Iniciar a campanha**: o líder do grupo terá um botão "Iniciar" que leva o grupo inteiro para
  o place da campanha (servidor privado), levando quem está no grupo e o slot de cada um. Falta
  criar o place da campanha no jogo; o botão só aparece quando o id dele for configurado
  (`src/shared/GameConfig.luau`).

## Tipos de cena (2026-12-02)

A liberdade de D&D aqui é **liberdade de abordagem** (resolver do seu jeito), mais que de mapa.
Toda cena do jogo é de um destes 5 tipos (a ser refinado implementando):

1. **Cinemática**: só se assiste, sem agir. Para eventos incríveis ou trágicos. Sem HUD, faixas pretas.
2. **Diálogo vivo**: uma cutscene de conversa com **escolhas com tempo limite** (votadas) e, enquanto
   o NPC fala, **ações discretas em paralelo** (observar, intuir, mexer no ambiente, interromper).
   O que um jogador descobre só ele vê; pode contar ou esconder do grupo.
3. **Cena aberta com objetivo único**: andar e interagir livremente, estilo exploração do Genshin,
   mas só num cenário pequeno e fechado e com **um só objetivo**. Toda descoberta importante junta o
   grupo numa cena; ninguém avança a história sozinho.
4. **Divisão planejada**: o roteiro divide o grupo em **no máximo 2 linhas** paralelas (ex.: quem
   tem mais Carisma fala com o padre enquanto o resto acha uma garota), em passos sincronizados; a
   câmera alterna entre elas para ninguém ficar parado, e elas **convergem** num ponto fixo (a
   revelação: o padre é do mal!). Nunca espontânea.
5. **Combate em tabuleiro**: por turnos, numa grade no próprio cenário.

## HUD de combate (2026-12-02)

- **Em cima**: a fila da ordem de ação (quem age agora em destaque). **Feito (2026-12-03)**: cada
  lugar mostra o **retrato** do rosto de quem vai agir (a própria figura do tabuleiro, em 3D),
  jogadores, inimigos e o lobo; nomes compridos são cortados com "…".
- **Alvo, vida e dado** (2026-12-24, `CombatView`): cada inimigo tem a vida sobre a cabeça; o alvo
  responde ao clique no corpo ou na casa, com contorno e cursor; o dado cai numa casa livre com o
  resultado flutuando grande; a câmera mostra o tabuleiro inteiro.
- **Ícones e animações novas** (2026-12-24, provisórios até o veredito depois do próximo playtest):
  - *Ícones 2D*: `art/icons/v2/draw.py` desenha cada um em SVG, `pack.py` junta tudo em
    `ActionIcons2D.png` e na versão cinza (`_off`); `src/shared/ActionIcons.luau` recorta.
  - *Movimentos*: a fonte é `docs/proposals/animacoes_combate/anims.js`; `node to_luau.js` gera
    `src/shared/CombatMotionData.luau` (não editar à mão). `CombatMotions` escolhe o movimento e dá
    os tempos ao servidor, `CombatAnims` posa o corpo e `CombatStage` faz a câmera, os efeitos e a
    reação do alvo. A arma gira no pulso e os pés sempre tocam o chão.
  - *Falhas*: por 1 ou 2, o outro apara ou esquiva; por mais, acontece um imprevisto próprio da arma;
    1 natural dá o pior deles. Só aparência, sem mudar regra.
  - *Câmera*: de lado, com os dois na tela; escolhe o ângulo com menos árvores e gente na frente.
  - O lobo continua sem movimento próprio; curas e proteções seguem com os movimentos antigos.
- **Animações do combate** (versão de 2026-12-03; os ataques foram trocados em 2026-12-24, ver acima; `src/campaign/client/CombatAnims.luau`): feitas girando as
  juntas R6 no código (sem assets de animação). Cada arma tem uma **guarda** que respira (espada
  erguida, machado com as duas mãos, adaga agachada e saltitando, arco baixo, cajado em pé à
  frente, maça pesada); os inimigos sem arma também (o Tomado de braços estendidos e balançando, o
  padre e o Arauto de mãos juntas). Cada **ação** tem o seu movimento em três tempos: o preparo,
  segurado (tremendo) enquanto o dado rola; o golpe, quando o dado para; e a volta à guarda. Ex.:
  Golpe de cima para baixo com um passo; Estocada recuando e avançando o corpo todo; Machadada com
  as duas mãos; Racha-Escudo varrendo de lado; Até a Morte em três golpes; Punhalada em dois;
  Tiro Certeiro ajoelhado; Martelo da Forja com um salto; Prece de mãos juntas e depois braços
  abertos; Pele de Pedra agachado, de braços cruzados. Quem é atingido é jogado para trás. Os arcos
  foram girados na mão para ficarem em pé com o braço estendido (`Enemies.Wear`, GRIP_TURN).
- **Ícones das ações** (2026-12-03, trocados pelos 2D em 2026-12-24): cada ação tem um ícone renderizado no Blender
  (`art/icons/actions.py`): a arma do jogo na diagonal com o efeito da ação (corte de luz, linhas de
  velocidade, faíscas, fogo, orbe, alvo, cruz, rasgos...); as ações sem arma (Fôlego, Bálsamo, as
  da raça) são só o efeito. Os 26 ficam numa imagem só (atlas 8 x 4, `art/icons/export/
  ActionIcons.png`, asset FC_ActionIcons) recortada por `src/shared/ActionIcons.luau`. Uma ação
  sem ícone mostra o símbolo de texto.
- **No cenário**: o tabuleiro (grade no chão), visto de trás do seu personagem.
- **Embaixo, no centro**: as habilidades (8 por vez, com setas de página); **cada uma mostra o seu
  dado** no canto. Escolher uma mostra o dado grande no centro com o valor mínimo.
- **Embaixo, à esquerda** (2026-12-02): a vida do grupo, cada um com o nome em cima de uma barra
  verde arredondada; a sua barra é a maior, embaixo de todas.
- **Tela de Equipamento + Status** (2026-12-02): uma tela só, à direita: atributos à esquerda, os
  espaços de equipamento ao lado deles, o personagem em 3D à direita e a grade da bolsa embaixo.
- **Tempo de turno** (2026-12-02): **20 segundos**, num relógio redondo no **canto superior
  esquerdo** (o centro de cima é da fila de turnos; o lado direito é da tela de equipamentos); fica vermelho nos últimos 5. **Uma ação encerra
  o turno** (ou o botão Encerrar turno, ou o tempo acabar).
- **Sem atalhos de poção** (2026-12-02). Embaixo, à direita: só encerrar o turno (e abrir a bolsa).
- **Dados 3D** (2026-12-02): inspirados em dados reais (d4, d6, d8, d10, d12, d20, bordas
  arredondadas, faces opostas somando o mesmo), rolados de verdade no tabuleiro, quicando e
  girando até parar com o resultado para cima. **Protótipo feito** (2026-12-02): resina vinho
  escura com números dourados (6 e 9 sublinhados), 1,8× o tamanho real, com som de dado rolando; o
  resultado é decidido antes e o dado para com ele para cima (o d4 se lê pela ponta de cima).
  Modelos em `art/dice/dice.py` (asset 110904811379394), importados em ReplicatedStorage/Dice do
  place da Campanha.

## Trilha sonora e sons (2026-12-03)

- **Uma música para cada lugar** (`src/campaign/client/Soundtrack.luau`): a taverna (a lista de
  antes), o tabuleiro de viagem (a sua própria, diferente das outras), o acampamento, Brumavale, a
  cripta, Khaz-Dorun, o Ninho, Elarin e a torre; e as lutas: a do campo, a da cripta, a da mina e
  forja, a do Ninho e a da torre (a luta final). O lugar sai da tela aberta (luta, tabuleiro) ou da
  cena mais perto da câmera; ao mudar, uma música some e a outra entra devagar.
- **O barulho do bar e a música da taverna só tocam na taverna** (antes tocavam o tempo todo).
- **Sons das armas** (`src/campaign/client/CombatSounds.luau`), no tempo da animação: o golpe no
  ar (mais pesado para machado e maça), o que acerta (lâmina, pancada, perfuração), o arco, a faca
  arremessada, magia e fogo (a Bola de Fogo explode), o brilho de cura e bênção, o escudo das
  guardas, o vento de quem erra, e o sangrar/queimar no começo da vez.
- Todo o áudio é gratuito da Creator Store (APM, DistroKid, Pro Sound Effects e alguns criadores).
- **Voz nas falas** (2026-12-06): enquanto a fala aparece, um bip curto a cada duas letras (as
  pausas e a pontuação ficam em silêncio), com um tom para cada personagem (a Lia mais aguda, o
  dragão e o Arauto graves, os outros pelo nome). O bip é nosso (`art/sfx/voice_blip.py`). O
  narrador não tem voz.
- **O fundo abaixa quando alguém fala** (2026-12-06): a música e o burburinho da taverna tocam no
  grupo de som `Background`, que cai para 35% enquanto um personagem fala e volta depois.
- **A música do tabuleiro** foi trocada (2026-12-06): Chominciamento (dança italiana de 1400) e
  Willow's Grove.

## História e cutscenes (2026-12-02)

- Resumo da campanha (rascunho para aprovação): `docs/HISTORIA.md`, "A Cinza de Valdoren".
- **Cutscenes**: o servidor roda o roteiro e todos veem o mesmo (`src/campaign/server/Cutscene.luau`
  + roteiros em `src/campaign/server/Story/`). Faixas pretas de cinema em cima e embaixo; caixa de
  diálogo com o nome em dourado e o texto aparecendo; escolhas com tempo (20 s), **voto de cada
  jogador visível com o nome**, maioria vence (empate: sorte), e a escolha vira flag salva.
- **Câmera**: planos fixos com nome, testados com 4 no balcão. **Todo jogador vê os mesmos planos**
  (os bancos são fixos, então cada plano enquadra as mesmas pessoas para todos); nenhum jogador fica
  sempre na frente: planos do grupo inteiro (por trás do balcão), close de quem fala por cima do
  ombro de quem está mais perto, e planos gerais.
- Primeira cena feita: a abertura do Prólogo (Corvin entra pela porta, fala com o grupo e faz a
  oferta; aceitar, pedir mais ouro ou recusar).

- **O rosto de quem fala** (2026-12-06): à esquerda da fala, numa moldura dourada, o retrato de
  quem fala (cabeça e ombros), com a mesma aparência das cenas (`server/Portraits.luau`, que monta
  todos no começo; as aparências dos NPCs ficam em `server/Looks.luau`). O narrador não tem
  retrato. O dragão usa o próprio modelo da cena.
- **O mercador da estrada** ganhou corpo (2026-12-06, `art/npc/merchant.py`): um velho careca de
  barba grisalha, em vinho e couro, de gorro de feltro caído para o lado, com uma armação de
  mascate nas costas (trouxa de lona amarrada, cobertor enrolado, panela, frigideira, lanterna) e
  uma bolsa de moedas no quadril.

## Viagem em tabuleiro (2026-12-02)

- Entre o Prólogo e a invasão de Brumavale existe **a estrada**, para a história não correr.
  Referência visual: o tabuleiro de For the King (só o tabuleiro, não a interface).
- Um **tabuleiro de hexágonos** sobre uma mesa, com nuvens nas bordas: rio com ponte, estrada,
  bosque, colinas e montanhas (intransitáveis); cinza perto de Brumavale.
  As cidades são peças com nome: **Pedravelha** (saída) e **Brumavale** (destino).
- **O grupo é uma peça só**: uma base redonda com as miniaturas de todos mais o Corvin.
- Cada turno, **o líder rola um d6** (o dado 3D, igual para todos), os hexágonos ao alcance acendem,
  o caminho aparece numerado ao passar o mouse, e um clique move a peça, que pula casa por casa.
  Por agora só o líder move; dá para rever isso depois (voto, ou um de cada vez).
- **Moedas de evento** ("?") no caminho: a peça **para** nelas e toca a cena do evento, com voto de
  todos. Eventos: o mercador da carroça tombada, as pegadas da caravana e a emboscada dos capuzes
  cinzentos. Algumas escolhas custam turnos e dão flags (bálsamo, pista da cinza, pano do sino).
  O combate da emboscada ainda é narrado; ele vira luta de tabuleiro depois.
- **Tempo**: cada turno é uma parte do dia (Manhã, Tarde, Noite, com luz diferente), mostrado em
  cima como "Dia N · Período".
- Chegar a Brumavale toca a cena de chegada e muda a cena salva para "Brumavale".
  Posição, turno e eventos já vistos ficam salvos (flag `viagem`).
- Código: `src/shared/HexGrid.luau`, `src/campaign/server/TravelBoard.luau`
  (o tabuleiro), `TravelService.luau` (regras), `Story/Travel.luau` (textos),
  `src/campaign/client/TravelView.luau` (câmera, dado, hexágonos e cliques).

## Combate em tabuleiro (2026-12-02, versão bruta)

- **Campo de batalha**: uma clareira aberta cercada por árvores de outono (anéis que somem na
  névoa), uma estrada de terra no meio com o **tronco caído** da emboscada, pedras, um arbusto e
  um toco. Modelado no Blender (`art/combat/field.py`), tabuleiro de **9×7 hexágonos (63 casas)**
  desenhado sobre a grama; o tronco, as pedras, o arbusto e o toco bloqueiam casas.
- **Inimigos**: os capuzes cinzentos, dois modelos genéricos pela arma (`art/npc/bandits.py`):
  **Bandido** (espada curta, corpo a corpo) e **Arqueiro** (arco e aljava, à distância). Todos com
  o capuz cinza com o sino bordado e o manto; rosto e pele variam. Quantidade pelo tamanho do
  grupo (2 a 4).
- **Regras**: ordem por Agilidade + d6 escondido. Na sua vez: andar uma vez (até 3 casas, 4 com
  Agilidade 3+) e **uma ação, que encerra o turno** (ou Encerrar turno, ou os 20 s acabam). Uma
  rolagem por ação: dado + atributo; o mínimo de um ataque é a defesa do alvo (5 + Agilidade/2);
  o total é o dano (ou a cura). Vida = 12 + 3×Vigor. Com 0 de vida o personagem cai.
- **Ações iniciais de todos** (até existir equipamento): Golpe (d8 + Força, corpo a corpo),
  Arremessar faca (d6 + Percepção, 4 casas), Fôlego (d6 + Vigor, cura a si, mínimo 5) e, se o
  grupo ajudou o mercador, **Bálsamo** (d8 + Intelecto, cura um aliado ao lado, 1 uso por luta).
- **Close-ups**: toda ação corta a câmera para quem age (por cima do ombro, olhando o alvo), o
  dado 3D é jogado ao lado dele, ele golpeia (faca ou flecha voando), corta para o alvo com o
  número em cima (dano vermelho, cura verde, "falhou" cinza) e volta ao tabuleiro. Todos veem o
  mesmo. Registro de ações à direita.
- **Na história**: "Lutar" na emboscada da estrada abre a luta; vencer dá o pano do sino; perder
  faz o Corvin espantar os bandidos (custa um turno). Fica salvo como `combate_emboscada`.
- Os aliados sem jogador (os dublês do Studio) e os inimigos jogam sozinhos (escolhem o maior dano
  esperado). No Studio, **F6** começa uma luta de treino.
- Código: `src/shared/CombatRules.luau`, `src/campaign/server/CombatArena.luau`,
  `Enemies.luau`, `CombatService.luau`; `src/campaign/client/CombatView.luau` e `CombatHud.luau`.

## Ações das classes (2026-12-03, versão bruta)

Cada arma (classe) tem **quatro ações**, liberadas pelo atributo mínimo; cada classe tem um papel.
Uma rolagem por ação (dado + atributo); com área, o mesmo total vale contra o mínimo de cada um.
Os efeitos são **estados** que ficam no lutador e contam as vezes dele (um some no começo de cada
vez sua); aparecem como símbolos sobre a cabeça e no registro.

- **Estados**: 🩸 Sangrando e 🔥 Queimando (perde vida no começo da vez), 💫 Atordoado (perde a
  vez), ⛓ Preso (não anda na vez), 🎯 Marcado (os ataques contra ele precisam de menos),
  💔 Exposto (defesa menor), 🛡 Protegido (defesa maior), ✨ Inspirado (+ no próximo dado),
  🌑 Furtivo (os inimigos não o escolhem; meio transparente; + no próximo ataque) e
  💢 Provocado (tem que atacar quem provocou).
- **Guerreiro, espada** (segura a linha): Golpe (d8 + For); Guarda Alta (Vig 2: d6 + Vig, mín. 4;
  ele e os aliados ao lado ficam Protegidos +2); Estocada (For 3: d10 + For, fura 2 de defesa);
  Desafio (Car 3: d8 + Car, mín. 5, até 2 casas: o inimigo fica Provocado).
- **Guerreiro, machado** (quebra a linha): Machadada (For 2: d12 + For); Derrubar (For 3:
  d8 + For, empurra 1 casa; se bater em algo, fica Atordoado); Racha-Escudo (Vig 3: d12 + Vig,
  Exposto −2 por 2 vezes); Giro (For 4: d10 + For em todos os inimigos ao lado).
- **Ladino, adaga** (enfraquece e some): Punhalada (d4 + Agi, +3 se um aliado está ao lado do
  alvo); Corte Fundo (Agi 2: d6 + Agi, Sangrando 2 por 3 vezes); Golpe Baixo (Agi 3: d6 + Agi,
  Preso); Sombras (Agi 4: d8 + Agi, mín. 6: Furtivo, +4 no próximo ataque).
- **Patrulheiro, arco** (de longe, segura no lugar): Flechada (d8 + Per, 5 casas); Flecha Presa
  (Agi 2: d6 + Per, Preso); Tiro Certeiro (Per 3: d10 + Per, 6 casas, Marcado −2 por 2 vezes);
  Chuva de Flechas (Per 4: d6 + Per no alvo e em quem está ao lado dele).
- **Mago, cajado** (magia passa a armadura): Míssil Arcano (Int 2: d8 + Int, mínimo fixo 4);
  Escudo Arcano (Int 3: d6 + Int, mín. 4: um aliado Protegido +3); Chama (Int 4: d10 + Int,
  Queimando 2 por 2 vezes); Bola de Fogo (Int 5: d8 + Int, mínimo fixo 5, no alvo e ao lado).
- **Clérigo, maça** (cura e ergue os outros): Pancada (d6 + For; passando 4 do mínimo, Atordoa);
  Bênção (Car 2: d6 + Car, mín. 3: um aliado Inspirado +2); Prece de Cura (Car 3: d8 + Car);
  Santuário (Car 4: d6 + Car, mín. 4: cura ele e todos os aliados a até 2 casas).
- **Guerreiro, Lâmina Rúnica**: Lâmina Rúnica (d10 + For); Estocada; Runa de Pedra (Vig 3: d6 +
  Vig, mín. 4: Protegido +4); Runa de Fogo (For 4: d8 + For, Queimando).
- Inimigos: o Agarrar dos Tomados deixa Preso. A IA dos inimigos ataca quem a provocou, ignora
  quem está Furtivo (enquanto houver outro alvo) e prefere as ações que pegam mais gente.
- **Na tela**: primeiro **o dado rola no tabuleiro, visto de cima** (a câmera da luta, o dado
  maior) e o resultado aparece: sucesso ou falha se sabe antes de alguém se mexer (2026-12-03).
  Só então vem o **close-up de quem age** (por cima do ombro, ou de frente quando é em si mesmo),
  com a câmera se aproximando e a animação própria da ação (`CombatAnims`); depois corta para quem foi atingido: de frente para um aliado ajudado, mais
  aberto quando pega vários. Cada um recebe o número e o símbolo do estado. Sangrar, queimar e
  perder a vez têm um corte curto no começo da vez de quem sofre.
- Ícones: as 14 novas ações têm ícone no atlas (`art/icons/actions.py` + `art/icons/pack.py`,
  asset FC_ActionIcons2). No Studio, a luta de treino aceita `strong` (atributos 5, tudo liberado).

## Capítulo 1: Brumavale (2026-12-02, versão bruta)

- Depois da emboscada a viagem segue até Brumavale; chegando, começa o capítulo 1.
- **Cena aberta**: o grupo levanta da taverna e anda pela vila com os próprios personagens
  (câmera livre). Três pistas para clicar (a mesa posta, o diário, as pegadas até a igreja); cada
  uma toca uma cena curta para todos. Depois das três, um soluço sob um alçapão: a **Lia**.
- Daí em diante, cenas em sequência: o sino toca sozinho, o **Padre Anselmo** sai da igreja e
  convida (voto); quem tem mais Carisma vai com ele (voto: observar as mãos ou perguntar da missa);
  os outros vão com a Lia ao cemitério (covas vazias, um alçapão); as duas linhas se encontram na
  **cripta**: os moradores dormindo na névoa, presos a um sino; **luta** contra o padre e os
  moradores tomados; depois, **voto do sino**: tocar ao contrário (salva os moradores, mas algo
  responde) ou destruir (os moradores viram pó). O Corvin reconhece o sino: Ordem do Sino,
  forjado em **Khaz-Dorun**, o próximo destino. "Nível 2" (só a flag, ainda sem sistema).
- Fica salvo: pistas achadas, cada escolha, `combate_brumavale`, `brumavale_salva`, `nivel`, e a
  cena `KhazDorun` ao terminar (o grupo volta para a taverna, o capítulo 2 ainda não existe).
- Tudo de blocos por enquanto; o que está bruto e o que falta decidir: `docs/PENDENCIAS.md`.
- Código: `src/campaign/server/Brumavale.luau` (a vila), `BrumavaleService.luau` (o capítulo),
  `Story/Brumavale.luau` (textos e câmeras), `src/campaign/client/ExploreView.luau`; a cripta é
  a arena `cripta` do `CombatArena`.

- **A vila modelada** (2026-12-03, `art/brumavale/village.py`): a praça de pedra com o poço no
  meio, duas barracas, postes, barris e caixotes; cinco casas em volta (três tipos), mais casas
  sumindo na névoa; a ferraria a noroeste, o celeiro a sudeste; a igreja ao norte com torre e
  campanário aberto; o cemitério murado a leste da igreja; a estrada ao sul entre cercas, com a
  carroça largada, a placa e árvores secas. **As pistas ficam onde fazem sentido**: o banquete na
  praça, o diário no banco da varanda de uma casa (ao lado da porta), as pegadas da praça até a
  porta da igreja e o alçapão do porão da Lia encostado na parede sul da casa dela.
- **A câmera na exploração** fica entre 4 e 24 studs do personagem (antes não tinha limite).
- **A porta da igreja abre** quando o padre sai: duas folhas (peça `PortaIgreja`, com a origem na
  dobradiça) giram 95° para dentro, ele sai, e elas fecham atrás dele (passo `door` da cutscene,
  que gira qualquer modelo com o atributo `Swing`).
- **Quem anda numa cutscene mexe as pernas** (e os braços, menos o Guia, que segura o cajado):
  o passo `walk` marca a figura (`Strider` + `Walking`) e cada cliente balança as juntas
  (`src/campaign/client/Strides.luau`).
- **Nada se atravessa na cutscene da taverna** (2026-12-06): a porta abre 76° (não bate no banco),
  o Guia entra, dá dois passos de lado e vai pelo corredor junto à parede do fundo até o balcão
  (não passa mais por cima da mesa), segura o cajado na ponta do punho, e a garçonete para quando
  alguém está no caminho dela.
- **Porta aberta mostra luz**: atrás da folha há um plano de luz (taverna: `Door/Light`; igreja:
  `DoorLight`) que acende quando a porta abre e apaga quando fecha, para o vão não dar na parede.
- **Tabuleiro**: cada hexágono são três blocos com o topo escalonado em 0.04 (topos no mesmo plano
  com texturas giradas piscavam); o chão de nuvem fica mais abaixo da placa; as nuvens da borda
  têm o tamanho das nuvens do mapa (8–12), em seis fileiras.
- **Nome de lugar só depois de descoberto**: o rótulo fica escondido até o hexágono do lugar ser
  revelado (o mesmo `Reveal`/`Clear` que tira a névoa, então vale para o que já foi visto no save).
- **Retrato da fala sem moldura**: só a figura, sem fundo, sem contorno dourado.
- **Bugs do playtest 2** (2026-12-19):
  - Chão de Brumavale em camadas com alturas próprias (estrada e caminhos 0.1, praça 0.2, cada
    mancha de cinza num degrau entre 0.3 e 0.5, pegadas 0.55): peças planas quase no mesmo plano
    com textura girada piscavam.
  - A câmera do alçapão (`porao`) fica entre as casas, não dentro da CasaC.
  - O nome de um lugar no tabuleiro flutua acima do que está nele (Torre do Sino 10.5,
    Khaz-Dorun 9, Elarin 8.5, os outros 7).
  - As pontes do tabuleiro têm um braço para cada vizinho onde a estrada continua (antes eram
    sempre leste–oeste e algumas davam em floresta).
  - Os dias contam na campanha inteira (flag `viagem_turno`): cada estrada nova começa na manhã
    seguinte ao fim da anterior.
  - Fim de capítulo → estrada: a câmera não volta para a taverna no meio (`OpenScene.leave(true)`,
    `keepCamera`), e a tela de nível espera 2,5 s sem cena nem luta e sai se uma cena começar.
  - As salas de pedra têm teto (`Ceiling`, sem sombra), escondido só durante a luta.
- **Leitura** (2026-12-24):
  - Os números do caminho no tabuleiro ficam em pé, virados para a câmera (4.8 studs; 6.4 na casa sob
    o mouse, em dourado).
  - Na luta, nenhum texto abaixo de 18 (na tela de 720 de altura); a vida do jogador em 24. Nomes de
    ação ocupam até duas linhas.
  - A fala fica no centro da tela com ou sem foto: o mesmo espaço sobra dos dois lados.
  - **Marcadores de evento** (provisório, até o próximo playtest): um totem de madeira e ouro com o
    desenho do tipo de evento (bolsa, pegadas, família, pata, barraca, névoa), para o grupo decidir
    entre ir e contornar; a emboscada usa uma estrela-guia, que não estraga a surpresa. Modelos em
    `art/board/event_symbols.py`, no jogo em `ServerStorage/BoardProps/EventMarkers`.
- **Música mais baixa**: na campanha todo volume de música é multiplicado por 0.6 (`MIX` em
  Soundtrack); no lobby a música foi de 0.32 para 0.2.
- **A cripta sem pilares no meio** (2026-12-03): o pilar central saiu; os outros quatro viraram
  tocos quebrados baixos (ainda são obstáculos no tabuleiro, mas a câmera vê por cima), e as
  colunas altas foram para as paredes laterais, fora do tabuleiro. Vale para todas as salas de
  pedra (cripta, mina, forja, ninho, torre).

## Estrada 2 e Capítulo 2: Khaz-Dorun (2026-12-02, versão bruta)

- **Rotas no tabuleiro**: o mesmo mapa serve várias viagens; cada rota tem início, destino,
  estrada, totens de evento e textos próprios (`TravelBoard.ROUTES`). A segunda vai de Brumavale
  às montanhas, cruzando a ponte: refugiados (voto) e lobos (luta no campo). Khaz-Dorun aparece no
  mapa como uma porta na rocha.
- **Testes de atributo nas cenas** (novo passo `check`): quem do grupo tem mais do atributo rola
  dado + atributo contra um mínimo, e todos veem os números (ainda só em texto, sem o dado 3D).
- **Capítulo 2**: a porta (convencer, falar do sino ou ir pelas minas: as escolhas e os testes
  decidem por onde se entra), as minas (luta), o salão da forja (cena aberta com 3 pistas), o
  conselho (Thrain tomado; a emboscada depende da confiança do Corvin), a luta na forja, a Lâmina
  Rúnica (nova ação de luta), nível 3 e o voto do capítulo 3. Termina com a cena `Capitulo3`
  (ainda não existe) e o grupo de volta à taverna.
- **Inimigos novos**: lobo (feito de blocos, sem o código de personagem), anão tomado e o
  Conselheiro Thrain. Salas de luta novas, do mesmo tipo da cripta: a mina e a forja.
- **Luta com emboscada**: uma luta pode começar com os inimigos agindo primeiro.
- Código: `src/campaign/server/OpenScene.luau` (o que toda cena aberta tem em comum),
  `KhazDorun.luau`, `KhazDorunService.luau`, `Story/KhazDorun.luau`, `Story/Travel2.luau`.

## Capítulo 3: Ninho de Brasa e Elarin (2026-12-02, versão bruta)

- Duas paradas na ordem votada no fim do capítulo 2, com estradas no tabuleiro entre elas (quatro
  rotas novas no mesmo mapa; o Ninho e Elarin aparecem nele). A parada feita por segundo é pior.
- **Ninho de Brasa**: cena aberta com 3 pistas, o dragão Ignarth (de blocos), luta na sala de
  basalto e o voto do dragão. **Elarin**: cena de diálogo com o julgamento (três testes de
  atributo); falhando, luta no campo contra elfos tomados.
- No fim, a confissão do Corvin e o voto de seguir com ele; nível 4; cena `Capitulo4`.
- Ao chegar ao fim de uma estrada, o tabuleiro solta a câmera (antes ele ficava na tela depois
  do último capítulo).
- Código: `src/campaign/server/Chapter3Service.luau`, `Ninho.luau`, `Elarin.luau`,
  `Story/Ninho.luau`, `Story/Elarin.luau`, `Story/Chapter3.luau`, `Story/Travel3.luau`.

## Capítulo 4: A Torre do Sino (2026-12-03, versão bruta)

- A campanha inteira existe de ponta a ponta: prólogo, quatro estradas no tabuleiro e quatro
  capítulos, cada um terminando no seguinte; ao fim, a cena salva é `Fim` e o grupo volta à
  taverna.
- O capítulo final junta as escolhas: as falas do Arauto mudam com elas, os aliados que vêm
  dependem delas e diminuem a luta final, e o fim tem três desfechos (magia de volta, sem magia,
  Cinza contida), com epílogo de cada lugar.
- Inimigo novo: o Arauto Cinzento (capuz e manto dos bandidos, 42 de vida, Eco do Sino d10+3).
  Sala de luta nova: a base da torre, com o grande sino.
- Código: `src/campaign/server/Chapter4Service.luau`, `Torre.luau`, `Story/Torre.luau`,
  `Story/Travel4.luau`.

## Cenários e arte do grupo D (2026-12-24, versão provisória)

Espera o feedback do usuário; nada aqui é definitivo.

- **Regra dos cenários**: poucas peças simples, névoa para dar profundidade e uma cor por lugar. As
  peças são do Blender (`art/scenes`), e o código só as coloca no lugar (`SceneKit.luau`).
- **Cada luta da história tem a sua arena** (`ArenaScenes.luau`, luz e névoa em
  `client/ArenaLooks.luau`): `cripta`, `neve`, `mina`, `forja`, `ninho`, `elarin`, `cinzas`, `torre`.
- **Khaz-Dorun é uma cidade**: portão entre dois reis de pedra, avenida com casas e oficinas,
  moradores, a mesa do conselho e a fornalha com rosto. Ela está apagada (a magia sumiu) e acende no
  fim do capítulo.
- **Um sino só**: o mesmo modelo e o mesmo símbolo na igreja, na cripta, na torre, nos selos e no mapa.
- **O lobo** tem juntas e movimentos próprios; a mordida usa a câmera de lado.
- **O acampamento**: cada um num canto, com pose e um movimento pequeno; o Corvin fica de guarda.
- **Testar uma cena no Studio sem mexer no save**: durante o Play, no servidor, mudar o atributo
  `DevCena` do Workspace para "Cena/passo/flag/flag=a+b" (ex.: `KhazDorun/kd_dentro`, `Ninho/inicio`,
  `Elarin/inicio`, `Capitulo4/inicio`). Nada é salvo até o próximo Play.

## Nível (2026-12-03)

- **O nível sobe pelos marcos da campanha** (o fim de cada capítulo: 2, 3, 4), nunca desce, e fica
  **no personagem** (no slot do perfil, junto da aparência): quem entra numa campanha mais adiantada
  sobe até o nível dela.
- **A cada nível**: os dois **atributos de afinidade** da raça ganham +1 sozinhos e o jogador gasta
  os **pontos livres** (1 por nível; o Humano ganha 2 e não tem afinidade). Afinidades: Elfo
  Agilidade e Intelecto; Anão Vigor e Força; Draconato Força e Carisma; Celestial Carisma e
  Percepção. A vida cresce 2 por nível. Nível máximo, por enquanto, 10.
- **Ações da raça por nível**: no nível 2 e no 4, cada raça ganha uma ação própria (Humano: Espírito
  de Viver, Até a Morte; Elfo: Faísca Feérica, Vínculo; Anão: Martelo da Forja, Pele de Pedra;
  Draconato: Sopro de Fogo, Garras; Celestial: Luz Curadora, Raio de Luz). São o começo das árvores
  de raça.
- **Tela de nível** (refeita em 2026-12-24, provisória até o próximo playtest): ao subir, assim que
  nenhuma cena ou luta ocupa a tela, ela toma a tela toda: o personagem na frente do símbolo da raça,
  três atributos de cada lado, a vida, e embaixo a trilha dos níveis com as ações da raça (a nova em
  destaque). Cada ponto é uma joia: clicar num atributo a coloca ali, clicar de novo tira, clicar em
  outro muda. Ao lado do atributo, a próxima ação que ele abre na arma em uso, que acende ao ser
  alcançada. Nada é gasto até o Confirmar, que só aparece com todas as joias colocadas.
- **Testar no Studio**: o atributo `DevNivel` (número) no Workspace, durante o Play, põe a campanha e
  os personagens exatamente nesse nível, sem pontos gastos (voltar a 1 desfaz).
- Código: `src/shared/Progression.luau`, `src/campaign/server/LevelService.luau`,
  `src/campaign/client/LevelUp.luau`, `CharacterService.SetProgress`.

## Tabuleiro: névoa de guerra (2026-12-03)

- O mapa começa **coberto de nuvens**; as casas a até 3 de distância da peça se abrem enquanto ela
  anda, e o que já foi visto fica aberto em todas as viagens (flag `mapa_visto`). Os nomes dos
  lugares aparecem por cima das nuvens.
- As nuvens da borda ficam fora do tabuleiro (antes cobriam Brumavale).
- **O dado à vista**: quando ele para, o que está por cima dele (árvores, casas, nuvens) fica quase
  transparente até ele sumir (também nas lutas; personagens não).

## Tabuleiro: ilha, d4 e acampamento (2026-12-03)

- **d4** em vez de d6: passos curtos, viagem mais lenta. A névoa abre 4 casas em volta da peça (um
  d4 inteiro), então tudo que se alcança fica à vista.
- **Uma ilha**: o mapa ganhou uma costa irregular (baías e cabos em volta do miolo antigo) e um
  anel de **mar** em volta, que não se pode atravessar: é a borda do mundo.
- **A floresta não se atravessa** (como montanha, rio e mar); as estradas passam por ela.
- **Destino ao alcance em laranja**: das casas alcançáveis, as que são um lugar (cidade, evento,
  destino) brilham laranja; as outras, amarelo-claro.
- **A noite é acampamento**: quando o turno cai na noite, ninguém rola. O grupo acampa numa
  clareira na floresta, ao lado de uma cabana de toras abandonada (modelos em `art/camp/camp.py`:
  cabana, fogueira, toras de sentar, lenha, barraca, lampião), todos sentados em volta do fogo com
  o Corvin; uma cena curta com falas sorteadas, e amanhece. No futuro, algo pode acontecer durante
  o acampamento.
- **Testar no Studio**: mudar o atributo `DevAcampamento` no Workspace durante o Play toca uma noite
  no acampamento.
- **O acampamento fica só como cena por enquanto** (2026-12-03): melhorar e pôr eventos pequenos
  nele depois, com prioridade baixa.
- **Contornar um evento é escolha do jogador, e precisa ter consequência** (2026-12-03): faz parte
  da liberdade de contornar; entra junto com a implementação dos novos eventos grandes.
- **Tudo alcançável** (2026-12-03): conferido nas 8 rotas que destino, lugares e eventos se
  alcançam; ao montar o tabuleiro, qualquer casa pisável isolada (atrás de mata ou água, ou numa
  ilhota) vira mata, para nada parecer alcançável sem ser.
- Código: `src/campaign/server/Camp.luau`; `TravelBoard.luau` (ilha, mar), `TravelService.luau`
  (d4, noite), `client/TravelView.luau` (laranja).

- **Olhar o mapa sem andar** (2026-12-06): qualquer jogador arrasta o mapa com o mouse (qualquer
  botão; um toque curto ainda é clique) ou usa WASD/setas; a vista volta para a peça quando ela
  anda.
- **Nuvens em volta de tudo** (2026-12-06): depois do mar, quatro fileiras de nuvens (maiores e
  mais altas quanto mais longe) fecham a vista em todos os lados, sobre um chão de nuvem. Não tem
  mais a mesa aparecendo atrás de Pedravelha. São fixas: não somem.
- **O d4 mais legível** (2026-12-06): números maiores nas pontas, e quando ele para o resultado
  aparece grande, em dourado, flutuando sobre o dado.
- **O acampamento com espaço** (2026-12-06): os troncos foram para mais longe do fogo e cada um
  senta duas pessoas nas pontas, sem ficarem espremidas.

## Equipamento e classes (2026-12-03, versão bruta)

- **A arma é a classe**: espada e machado (Guerreiro), adaga (Ladino), arco (Patrulheiro), cajado
  (Mago), maça (Clérigo); a Lâmina Rúnica é uma espada de Guerreiro. Cada arma tem as suas ações, e
  algumas pedem um **mínimo de atributo**:

  | Arma | Ações (mínimo) |
  |---|---|
  | Espada | Golpe d8+For; Estocada d10+For (Força 3) |
  | Machado | Machadada d12+For (Força 2); Racha-Escudo d12+Vig (Vigor 3) |
  | Adaga | Punhalada d4+Agi; Golpe Baixo d6+Agi (Agilidade 3) |
  | Arco | Flechada d8+Per, 5 casas; Tiro Certeiro d10+Per, 6 casas (Percepção 3) |
  | Cajado | Míssil Arcano d8+Int, 4 casas (Intelecto 2); Chama d10+Int, 3 casas (Intelecto 4) |
  | Maça | Pancada d6+For; Prece de Cura d8+Car, cura um aliado a 3 casas (Carisma 3) |
  | Lâmina Rúnica | Lâmina Rúnica d10+For; Estocada (Força 3) |

- Além das ações da arma, todos têm as facas de arremesso e o Fôlego, as ações da raça (pelo nível)
  e o Bálsamo (se ganharam do mercador).
- As ações travadas aparecem na barra, apagadas, com o que pedem ("Intelecto 4").
- **Falhar**: como sempre, dado + atributo abaixo do mínimo falha. O que acontece de diferente ao
  falhar (você tenta andar e tira pouco, tropeça, a perna fica presa...) entra nos **eventos
  pequenos**, depois.
- **Trocar de arma**: na ficha (o botão da bolsa), na sua vez, clicar numa arma da bolsa. É livre
  (não gasta a ação). A arma escolhida fica salva no personagem.
- Por enquanto todos têm as seis armas comuns; a Lâmina Rúnica entra depois do capítulo 2.
- Código: `src/shared/Equipment.luau` (armas, classes, ações e mínimos), `CombatRules` (as ações),
  `CombatService` (ação "equip"), `CombatHud` (ficha e bolsa), `CharacterService.SetWeapon`.

## Armas do grupo (2026-12-03)

- Modelos no Blender (`art/combat/weapons.py`): a **espada** de todos, a **Lâmina Rúnica** (runas
  laranja que brilham) que a substitui depois do capítulo 2, e as **facas de arremesso** (duas na
  cintura; a faca jogada na ação Arremessar é o mesmo modelo). Nas lutas, cada membro do grupo segura
  a espada e leva as facas.
- Projéteis de magia (cinza, fogo, luz) são esferas que brilham.
- **Todas as armas do jogo modeladas** (2026-12-03, `art/combat/weapons.py`): além da espada, da
  Lâmina Rúnica e das facas, as armas das cinco classes (adaga do Ladino, machado do Guerreiro, arco
  recurvo do Patrulheiro, cajado com cristal do Mago, maça do Clérigo) e o martelo de guerra dos
  anões. Os capuzes cinzentos têm a espada curta e o arco deles (`art/npc/bandits.py`).
- **Inimigos armados**: os anões tomados e o Conselheiro Thrain com o martelo; os elfos tomados com
  o arco e a aljava. O padre, o Arauto e os moradores tomados lutam sem arma (magia ou mãos), e o
  lobo morde.
- As armas das classes ficam prontas em `ServerStorage/NpcParts/Weapons` para quando houver
  equipamento e classes por arma (hoje o grupo todo usa a espada).
- **Testar no Studio**: a luta de treino (F6, ou o remote `CombatTest`) aceita uma lista de tipos de
  inimigo, por exemplo `{ "thrain", "anao_tomado", "elfo_tomado" }`.

## O Guia (2026-12-02)

- **Corvin**: NPC **único** que conduz o grupo pela jornada (é ele quem entra pela porta da taverna na cutscene
  de abertura). Para se diferenciar dos jogadores, só ele tem **chapéu de aba larga com uma pena
  vermelha** e um **cajado de andarilho** (modelados no Blender, `art/npc/guide.py`).
- Personalidade (para a escrita): andarilho humano já passado da idade, barba e cabelo grisalhos,
  que percorreu todas as estradas do reino e conhece as tavernas pelo nome. Paciente, de humor
  seco, nunca tem pressa; a pena no chapéu é a única coisa colorida que ele tem.
- Veste a roupa de Peregrino em **cinza-terra e couro escuro**, discreto como um guia deve ser
  (o verde chamava atenção demais). Espera de pé perto da porta da taverna, **segurando o cajado**
  (braço à frente, o cajado em pé no punho, a ponta no chão): respira, o outro braço balança de
  leve, olha em volta e de tempos em tempos ergue o cajado e o bate no chão.

## Place da campanha (2026-12-02)

- O jogo em si roda num segundo place do mesmo jogo, **"Campanha"** (id 127591997166067). O lobby
  leva o grupo para lá pelo botão "Iniciar" do líder, num servidor privado.
- **O jogo começa na mesma taverna do lobby**, com o grupo sentado no balcão, de costas para a
  câmera fixa (ponto de partida da futura cutscene do guia entrando pela porta).
- **Progresso salvo**: cada campanha pertence ao personagem do líder (DataStore `Campaign_v1`,
  chave líder + slot): cena atual, passo da história, escolhas (flags), membros e número de
  sessões. Os outros jogadores mantêm só o próprio personagem, como decidido.
- Código: `src/campaign/` (sincronizado por um segundo Rojo, `campaign.project.json`, porta
  34873), reaproveitando o código de personagem, perfis, taverna e interface do lobby.
  Móveis, roupas, peças de raça e decalques brilhantes ficam dentro de cada place (ServerStorage),
  copiados do lobby: ao mudar algum deles no lobby, copiar de novo para a Campanha.
- **Recomeçar a campanha no Studio** (2026-12-03): pôr o atributo `ResetCampaign = true` no
  Workspace, dar Play uma vez (a campanha começa do zero e é salva assim) e tirar o atributo.

## Roteiro (2026-12-02)

1. **Personalização das outras raças** (feito)
2. **Tela de início / lobby na taverna** ← estamos aqui (2026-12-02: o place principal é o lobby;
   a tela de início com logo pode vir depois)
3. Lobby em formato de taverna
4. Na lobby: convidar, iniciar sozinho ou voltar ao menu inicial (no menu talvez escolher outro
   slot ou apagar um personagem)
5. Teleporte para outro place (o jogo em si)
6. Início do jogo: escolhas feitas e seguidas por **voto da maioria** (empate: o grupo se divide
   ou vai na sorte)
7. Duas telas, o **ambiente** e o **mapa**: o minimapa é um tabuleiro; ao abrir o tabuleiro, ele
   fica grande e o jogo vira o minimapa, como alternar entre duas telas (detalhes a explicar).
   Mais as ações e o resto da interface de jogo.
8. Animações e habilidades
9. Implementação da história
10. Polimento
11. Playtest com amigos

Outras features já citadas: equipamento inicial (depois da criação de personagem).

## Em aberto

- ~~Estilo de combate (turnos x tempo real)~~ → em turnos, por ordem (2026-12-02). Em aberto: PvE x chefes/NPCs.
- O conteúdo exato das habilidades de cada árvore e de cada arma.
- Rosto reptiliano e escamas dos Draconatos (adiado).
