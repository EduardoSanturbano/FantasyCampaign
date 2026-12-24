# Pendências e coisas brutas

Lista viva do que existe só "para funcionar" e do que falta decidir. Quando algo for resolvido,
**não apagar**: riscar o item no lugar dele, com a data e o que foi feito, e pôr uma linha no
[histórico](#histórico-do-que-foi-resolvido), no fim do documento. Se virar decisão de design,
registrar também no `docs/DESIGN.md`.

## Playtest 2 (2026-12-19)

### A. Bugs (todos corrigidos em 2026-12-19)
- ~~Algo piscando em Brumavale.~~ **Corrigido em 2026-12-19:** estrada, caminhos, praça, cinza e
  pegadas estavam quase no mesmo plano; cada camada ganhou a sua altura. *Falta confirmar jogando.*
- ~~Uma ponte do tabuleiro dá em árvores.~~ **Corrigido em 2026-12-19:** as pontes eram sempre
  leste–oeste; agora têm um braço para cada vizinho onde a estrada continua.
- ~~A cena do alçapão vem de dentro de uma casa.~~ **Corrigido em 2026-12-19:** a câmera estava
  dentro da CasaC; foi para o vão entre as casas. *Falta confirmar jogando.*
- ~~O nome "Torre do Sino" aparece dentro da torre.~~ **Corrigido em 2026-12-19:** o nome flutua
  acima da torre; Khaz-Dorun e Elarin também subiram. *Falta confirmar jogando.*
- ~~Os dias resetam depois de libertar o dragão.~~ **Corrigido em 2026-12-19:** toda estrada nova
  recomeçava no dia 1; agora o dia conta na campanha inteira. *Falta confirmar jogando.*
- ~~Depois do capítulo 3, o nível extra, a taverna e a história aparecem piscando um depois do
  outro.~~ **Corrigido em 2026-12-19:** a câmera não volta para a taverna entre o capítulo e a
  estrada, e a tela de nível espera um momento sem cena nem luta. *Feito pela leitura do código, sem
  reproduzir o bug: falta confirmar jogando.*
- ~~O subsolo do cemitério fica sem teto: ter teto e só tirar na hora da luta.~~ **Corrigido em
  2026-12-19:** as salas de pedra têm teto, que some só durante a luta. *Falta confirmar jogando.*

### B. Leitura e interface
- ~~Os números das casas do tabuleiro estão pequenos.~~ **Feito em 2026-12-24:** ficam em pé, virados
  para a câmera, bem maiores e com contorno; o da casa sob o mouse é o maior.
- ~~Letras miúdas em vários lugares (como na barra de vida do jogador).~~ **Feito em 2026-12-24:** na
  luta, nada abaixo de 18 (era 13 em vários lugares): vida, nomes, ações, dados, registro e bolsa; os
  nomes nos votos e a fala também cresceram. O relógio do turno saiu de baixo dos botões do Roblox.
- ~~A fala fica descentralizada quando tem foto (provável causa: o texto deslocado 80 px para o
  retrato).~~ **Feito em 2026-12-24:** nome e fala ficam sempre no meio da tela, com ou sem foto.
  *Falta confirmar jogando, com a foto aparecendo.*
- ~~O símbolo de missão no mapa (moeda com "?") é feio.~~ **Trocado em 2026-12-24, versão
  provisória:** um totem com um desenho para cada tipo de evento, e uma estrela-guia na emboscada, que
  não conta o que é (`docs/proposals/simbolo_missao/final.png`). *Avaliar no próximo playtest.*
- ~~O menu de subir de nível precisa ser refeito.~~ **Refeito em 2026-12-24, versão provisória:** tela
  cheia com o personagem, os pontos como joias e um Confirmar no fim (maquete em
  `docs/proposals/menu_nivel/menu_nivel.html`). *O veredito do usuário sai depois do próximo playtest.*

### C. Combate
- ~~Não dá para atacar sem andar antes.~~ **Corrigido em 2026-12-24:** quando a vez começava com a
  câmera ainda no golpe anterior, as ações não voltavam para a tela até o jogador andar; agora voltam
  sozinhas, e "Sua vez" só aparece com o tabuleiro à vista.
- ~~Não dá para ver a vida dos inimigos: falta a barra de vida deles.~~ **Feito em 2026-12-24:** barra
  com número sobre cada inimigo; o que ele perde fica claro um instante antes de sumir. *Falta
  confirmar o visual jogando.*
- ~~Difícil clicar no alvo e saber quando o mouse está em cima dele.~~ **Feito em 2026-12-24:** o clique
  vale no corpo inteiro (com folga) ou na casa; os alvos ganham contorno, e o que está sob o mouse
  acende, a barra dele cresce e o cursor vira a mão. O dado de rolar abre ao lado do alvo.
- ~~O dado cai sempre no mesmo canto, em cima dos personagens, e esconde o número.~~ **Feito em
  2026-12-24:** cai numa casa livre, longe de todos e cada vez em outro lugar, com o resultado grande
  em cima dele. A câmera recuou para o tabuleiro inteiro caber entre a ordem de turnos e as ações.
- ~~Ajeitar os ícones da batalha.~~ **Trocados em 2026-12-24, versão provisória:** os 40 redesenhados
  em 2D por código, na barra da luta e no menu de nível; a ação que não dá para usar fica cinza.
  *Veredito do usuário depois do próximo playtest.*
- ~~Melhorar as animações de combate, os ataques e as falhas.~~ **Trocadas em 2026-12-24, versão
  provisória:** 32 ataques e 15 falhas, com a câmera de lado mostrando os dois. *Veredito do usuário
  depois do próximo playtest.* Não entraram: mordida do lobo, curas e proteções.

### D. Cenários e arte
- ~~As lutas da história precisam de cenários próprios (hoje se repetem, até na do dragão).~~
  **Feito em 2026-12-24, versão provisória:** cripta, serra nevada (lobos), mina, cidade dos
  anões, ninho com o dragão ao fundo, clareira élfica, mata de cinza e pé da torre. Os lugares de andar
  (Khaz-Dorun, Ninho, Elarin, Torre) foram refeitos junto. *Espera o feedback do usuário.*
- ~~A cripta (alçapão do cemitério) e a forja estão escuras demais.~~ **Feito em 2026-12-24, versão provisória:**
  velas e braseiros de verdade, chão claro, e os fios de cinza agora aparecem. *Espera o feedback.*
- ~~A forja está pequena e sem sentido: parece só uma forja gigante dentro de uma pedra onde moram
  cinco anões.~~ **Feito em 2026-12-24, versão provisória:** Khaz-Dorun virou uma cidade dentro
  da montanha: portão entre dois reis, avenida com casas e oficinas, moradores e, no fundo, a fornalha
  em forma de rosto (apagada até o fim do capítulo). *Espera o feedback.*
- ~~A igreja não tem sino, e o sino de bronze do mapa é feio.~~ **Feito em 2026-12-24, versão provisória:**
  um sino só para o jogo todo (igreja, cripta, torre e mapa); no mapa ele fica numa torre pequena.
  *Espera o feedback.*
- ~~O capuz dos seguidores da Cinza está quadrado demais.~~ **Feito em 2026-12-24, versão provisória:**
  capuz de pano, com ponta e dobras, e gola sobre o manto. *Espera o feedback.*
- ~~Melhorar os lobos.~~ **Feito em 2026-12-24, versão provisória:** modelo novo com juntas: respira,
  trota, salta e morde, recua ao apanhar e cai de lado. *Espera o feedback.*
- ~~No acampamento à noite, cada um num canto e numa pose.~~ **Feito em 2026-12-24, versão provisória:**
  aquecendo as mãos, deitado vendo estrelas, afiando a adaga, encostado na cabana, junto da lenha, e o
  Corvin de guarda; a câmera passa por eles. *Espera o feedback.*

### E. História e falas
- O começo (do Guia entrando até sair da cidade) é repentino: um tutorial de luta na cidade, em
  que o jogador é atacado e precisa pegar uma arma de cima de uma mesa.
- O jogador não sabe o que as habilidades fazem: ensinar na primeira cidade e ter um lugar para
  consultar. Proposta, respeitando a regra de não ter texto explicativo: o Corvin comenta na
  primeira luta, a luta é montada para cada habilidade ficar óbvia, e uma ficha do personagem
  mostra nome, alcance e efeito em números.
- A decisão de {carisma} não considera nada e nem parece sorrateira.
- Não fica claro como "procurar outra entrada" leva a uma batalha.
- A luta contra o anão do mal não faz sentido.
- As falas dos personagens precisam de mais personalidade.
- A parte de explorar é seca: só clicar.
- Não há encerramento (cutscenes finais e créditos).

### Semana sugerida
| Dia | Foco | Itens |
|---|---|---|
| 1 | ~~Bugs~~ (feito em 2026-12-19) | Grupo A |
| 2 | ~~Leitura~~ (feito em 2026-12-24; símbolo e menu de nível provisórios até o próximo playtest) | Grupo B |
| 3 | ~~Combate na prática~~ (feito em 2026-12-24; ícones e animações provisórios até o próximo playtest) | Grupo C |
| 4 | Abertura | Tutorial de luta com armas na mesa; ficha e explicação das habilidades |
| 5 | ~~Cenários~~ (feito em 2026-12-24, provisório até o feedback) | Cripta e forja com luz, forja com sentido, arena do dragão diferente |
| 6 | ~~Arte e animação~~ (feito em 2026-12-24, provisório até o feedback) | Sino, capuz, lobos, poses do acampamento, animações de ataque |
| 7 | Falas e playtest 3 | Carisma, "procurar outra entrada", anão do mal, personalidade |

Para as semanas seguintes do mês: o menu de nível refeito, a exploração mais rica, o
encerramento e os créditos, e os cenários das lutas que sobrarem.

### Eventos do tabuleiro (referência)
| Estrada | Evento | O que acontece |
|---|---|---|
| Pedravelha → Brumavale | `mercador` | Carroça tombada: ajudar custa tempo, em troca de mercadoria |
| | `pegadas` | Marcas das carroças da caravana entrando no bosque |
| | `emboscada` | Três capuzes cinzas querem levar o Corvin: escolha com luta |
| Brumavale → Khaz-Dorun | `refugiados` | Família fugida de Vau-do-Corvo pedindo comida |
| | `lobos` | Lobos com cinza no pelo: luta |
| Khaz-Dorun → Ninho ou Elarin | `acampamento` | Noite com o Corvin: perguntas para ele |
| Ninho ↔ Elarin | `nevoa` | Vila tomada pela névoa: contornar custa a tarde |
| Elarin ou Ninho → Torre do Sino | `nevoa_final` | Muro de névoa: atravessar é luta, contornar custa tempo |

## Perguntas em aberto (decisões de design)

- **O que acontece com quem morre?** Hoje, quem chega a 0 de vida só cai e não age mais na luta;
  na luta seguinte volta com a vida cheia. Falta decidir: morte permanente? Fica "caído" e um
  aliado pode levantar? Perde algo (ouro, item, nível)? E se o grupo inteiro cair fora de uma cena
  com derrota escrita?
- **A vida se mantém entre lutas?** Hoje cada luta começa com todos cheios. Descanso, acampamento,
  poções e o Bálsamo deveriam valer fora da luta?
- **Quem move a peça no tabuleiro de viagem?** Hoje só o líder rola e move. Voto? Um de cada vez?
- **Nível (feito em versão bruta)**: falta decidir o nível máximo de verdade, as árvores de raça
  completas (hoje 2 ações por raça, nos níveis 2 e 4) e se os pontos podem ser guardados (no menu
  novo, a tela só fecha depois de gastar todos).
- **A divisão do grupo** (igreja x cemitério) hoje passa uma linha depois da outra para todos. Na
  versão final, as duas linhas deveriam acontecer ao mesmo tempo, com a câmera alternando, e cada
  jogador numa delas.
- **Quem tem mais Carisma vai com o padre**: hoje sai do atributo inicial da raça (sem nível, sem
  equipamento). Empate: ordem dos bancos.
- **Depois do fim**: a campanha termina com a cena `Fim` e o grupo na taverna, sem tela de
  créditos nem opção de recomeçar ou começar outra campanha (o final "contida" promete uma
  segunda).
- **A luta final está difícil** para quem joga sozinho com os dublês (o Arauto tem 42 de vida e
  defesa 8); falta balancear com grupos de verdade.
- **Corvin "seguir sem ele"**: no capítulo 4 ele não aparece e o preço dele some das opções;
  nas estradas e cenas entre o capítulo 3 e a torre ele ainda está no tabuleiro.
- **O dragão mantido acorrentado** só muda uma fala do Arauto; não vira inimigo.
- **Nível 3 e a Lâmina Rúnica**: a lâmina vira uma ação nova para todos (d10 + Força) e aparece na
  mão de todos; não há equipamento de verdade, nem quem a carrega.
- **Entre capítulos o grupo volta para a taverna** (bancos), mesmo no meio da estrada. Faz
  sentido, ou deveria ficar no lugar (ex.: acampamento)?
- **Thrain fugiu** (se o grupo perder na forja) e **o padre fugiu** (cap. 1): ainda sem
  consequência.
- **Derrota na cripta**: o Corvin salva o grupo e o padre foge (`padre_fugiu`). Isso precisa de
  consequência depois (ele reaparece?).

## Tabuleiro de viagem

- **Eventos contornados** precisam ter consequência (decidido: contornar é liberdade do jogador).
  Entra junto com os novos eventos grandes.
- **O acampamento** é só a cena (prioridade baixa): eventos pequenos durante a noite (ataques,
  visitas, sonhos, conversas com escolhas), luz da fogueira mais forte, figuras menos apertadas.

## Som

- **As músicas e os sons foram escolhidos pelo nome, sem ouvir** (versão bruta): ouvir cada um no
  jogo e trocar o que não combinar (lista em `Soundtrack.luau` e `CombatSounds.luau`). Volumes a
  acertar.
- Faltam: passos, sons de interface além do clique, o sino, o dragão, sons nas cenas (portas,
  vento, fogueira), uma música de vitória/derrota no fim da luta, as cutscenes com música própria.
- As músicas de 60 s (Khaz-Dorun, o tabuleiro) repetem rápido; procurar versões longas.

## Combate

- **Animações (versão bruta, no código)**: guarda por arma e uma animação por ação feitas; faltam
  a queda e a morte (quem cai deita de uma vez; os derrotados ficam deitados no tabuleiro), ~~o lobo
  (é de blocos soldados, não mexe nada)~~ (2026-12-24), as pernas dobrando (R6 não tem joelho: o agachar e o
  ajoelhar afundam um pouco as pernas no chão) e animações do jeito de cada raça. As ações sem arma
  (Fôlego, Bálsamo, as de raça) são feitas com a arma ainda na mão.
- **Ícones das ações**: ~~sem brilho de verdade (os halos não renderizaram), a chama do cajado sai
  solta do cristal~~ (redesenhados em 2D em 2026-12-24); as ações dos inimigos não têm ícone (não
  aparecem na barra). Os ícones das armas na bolsa ainda são emojis.
- **Equipamento (versão bruta)**: só existe o espaço da arma (sem armadura, amuleto, anéis); todos
  têm as seis armas comuns desde o começo (falta decidir como se acha ou compra arma); só dá para
  trocar de arma dentro da luta (não há ficha fora dela); a bolsa só guarda armas (sem itens,
  poções). As armas ficam apontadas para a frente o tempo todo (sem pose de guarda).
- **Ações de classe (versão bruta, 4 por arma, com estados)**: falta balancear os números com
  grupos de verdade; os estados só aparecem como símbolos (sem partículas no corpo: sangue, fogo,
  escudo); o empurrão é um passo andado; as ações de apoio não são usadas pelos dublês do Studio
  (só atacam); quem está Atordoado ou Preso não tem aviso além do símbolo e do corte; a área não
  pega aliados (a Bola de Fogo não queima o próprio grupo); faltam as árvores crescendo com o nível.
- **O que acontece ao falhar** (eventos pequenos): hoje falhar só não faz efeito. Depois: tropeçar,
  a perna ficar presa, andar menos do que queria etc.
- **Melhorar os modelos das armas** (todas as de `art/combat/weapons.py` e as dos capuzes em
  `art/npc/bandits.py`): hoje são blocos simples; faltam detalhe, proporção e acabamento.
- **A fila de turnos**: retratos feitos; com 7 ou 8 lutadores, nomes compridos aparecem cortados
  ("Conselheiro…").
- **Sem linha de visão**: flechas e facas atravessam pilares e pessoas.
- **Sem pedir a vez / sem aviso para os outros** além do banner "Sua vez".
- ~~O capuz dos bandidos é um bloco quadrado~~ (refeito em 2026-12-24); a aljava foi puxada para trás do
  manto em 2026-12-24 (falta confirmar jogando).
- A bolsa (equipamento + status) mostra só os atributos e as armas; a bolsa está vazia.
- ~~Na cripta, as bordas dos hexágonos somem no chão escuro.~~ (2026-12-24: cada arena tem a sua cor de borda)
- O F6 (luta de treino) existe só no Studio.

## Brumavale (capítulo 1)

- As casas e a igreja não têm interior (a conversa com o padre acontece na porta); as pegadas
  são blocos finos no chão (lista dos modelos: `docs/MODELOS_PROVISORIOS.md`).
- A Lia é a mesma figura dos jogadores em tamanho menor; o Padre usa a roupa de Peregrino preta.
- O sino não toca de verdade (sem som, sem balançar); ~~os "fios de cinza" da
  cripta são só texto~~ (aparecem desde 2026-12-24).
- As pistas não brilham sozinhas: só ganham contorno quando o mouse passa por cima.
- Ninguém volta à vila depois (os moradores salvos, a Lia) e a escolha do sino ainda não muda
  nada depois do capítulo.
- Na cripta a Lia fala ("Mamãe!"), mas ela não está lá (só aparece na vila).
- Sem objetivo na tela: quem não lê a fala do Corvin pode não saber que precisa procurar pistas
  (regra: sem texto explicativo; talvez um brilho ou som que puxe o olhar).

## Khaz-Dorun (capítulo 2)

- ~~A porta, as estátuas, o salão e a forja são blocos (modelar no Blender).~~ (2026-12-24)
- ~~A mina e a forja na luta são a mesma sala de pedra da cripta (outras cores); não parecem o salão.~~ (2026-12-24)
- ~~O lobo é feito de blocos, sem animação (nem de andar, nem de morder); ao morrer tomba de lado.~~ (2026-12-24)
- Os testes de atributo nas cenas aparecem só como texto, sem o dado 3D.
- A Hilda é uma anã com roupa de Batedora; o guarda e os conselheiros usam roupas dos jogadores.
- O teste de Intelecto ("falar do sino") só acontece sem o pano do sino; com ele, passa direto.

## Ninho de Brasa e Elarin (capítulo 3)

- ~~O Ninho é muito escuro e a névoa vermelha esconde o dragão de longe; o dragão é de blocos~~
  (refeitos em 2026-12-24); o dragão continua parado, sem animação nem voo ao ser libertado.
- ~~Em Elarin as árvores grandes são as árvores do campo de luta aumentadas; a árvore-mãe é um
  cilindro com blocos~~ (2026-12-24); a Aelwen usa roupa de Caçadora.
- ~~A luta de Elarin acontece no campo de outono (não parece a floresta élfica).~~ (2026-12-24)
- O julgamento de Elarin é só texto e números (sem o dado 3D); quem rola é sempre quem tem mais
  do atributo.
- Ao voltar para a taverna depois de uma estrada à noite, a luz da noite pode continuar.

## Torre do Sino (capítulo 4)

- ~~A torre é um cilindro com um sino~~ (2026-12-24); os aliados aparecem parados no lugar (a Lia, a Hilda, a
  Aelwen), o dragão só no texto; os aliados não lutam no tabuleiro, só tiram inimigos.
- Os desfechos são só texto: o Corvin não sobe a torre de verdade, a porta não é selada na tela.
  ~~O sino não cai~~ (2026-12-24: ele some do alto e aparece rachado no chão; a queda em si não se vê).
- ~~A sala da luta é a mesma da cripta com o sino (outras cores).~~ (2026-12-24)

## Técnico

- A ferramenta de inserir assets do Studio deixou as peças importadas em (0, -1000000, 0); usar
  `InsertService:LoadAsset` (anotado nos scripts de importação).
- O Rojo às vezes não manda uma edição para o Studio (aconteceu com o `CampaignService`);
  conferir o código no Studio quando algo "não existe".
- Com o Studio minimizado, nada renderiza (as capturas falham e a câmera não anda).
- Nos testes longos, o cliente do Studio às vezes não responde às consultas por um tempo
  (o jogo segue normal no servidor).

## Histórico do que foi resolvido

O mais recente em cima. O detalhe de cada item está no `docs/DESIGN.md`.

### 2026-12-24 (cenários e arte)
Os sete itens do grupo D, todos em versão provisória até o feedback do usuário: cenários das lutas, luz
da cripta e da forja, Khaz-Dorun, sinos, capuz, lobos e acampamento.

### 2026-12-24 (combate na prática)
Os seis itens do grupo C: atacar sem andar antes, vida dos inimigos, alvo fácil de ver e clicar, dado
longe dos personagens, ícones em 2D e animações de ataque e falha (os dois últimos em versão
provisória, a avaliar no próximo playtest).

### 2026-12-24 (leitura e interface)
Os cinco itens do grupo B: números das casas, letras miúdas, fala no centro, símbolo de missão e menu
de nível (os dois últimos em versão provisória, a avaliar no próximo playtest).

### 2026-12-19 (bugs do playtest 2)
Os sete itens do grupo A, no topo deste documento.

### 2026-12-06 (ajustes do começo do jogo)
- Primeira cutscene: porta, mesa, Guia, garçonete e cajado se atravessavam.
- O vão das portas abertas mostrava a parede; agora mostra luz (taverna e igreja).
- O chão do tabuleiro piscava.
- As nuvens da borda do tabuleiro eram muito maiores que as do mapa.
- O nome de um lugar só aparece no mapa depois de descoberto.
- Retrato da fala sem fundo e sem contorno dourado.
- Músicas mais baixas no geral.

### 2026-12-06 (pontos do playtest anterior)
- Retrato de quem fala, e um modelo próprio para o mercador da estrada.
- Dá para mover a câmera do tabuleiro sem mover o grupo.
- Nuvens permanentes em volta do tabuleiro, depois do mar.
- Números do d4 maiores, com o resultado flutuando em cima dele.
- Som de voz nas falas.
- O som de fundo abaixa quando alguém fala.
- No acampamento, os lugares em volta da fogueira ficaram mais afastados.
- Música nova no tabuleiro.
