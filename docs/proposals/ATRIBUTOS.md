# Proposta — Atributos, raças, classes e habilidades

*Status: revisão 5 (2026-12-02). **Todas as perguntas foram respondidas**; as decisões estão em `docs/DESIGN.md`. Este arquivo fica como referência (D&D e exemplos).*

**Já decidido** (ver `docs/DESIGN.md`):
- **Atributos:** Força, Agilidade, Vigor, Intelecto, Percepção e Carisma. Cada ponto soma +1 no
  dado.
- **Rolagem:** uma só por ação, o dado da ação + o atributo contra um mínimo. A margem define a
  eficácia.
- **Progressão:** por nível, as raças ganham +3 (1 livre + 1 em cada atributo de afinidade); o
  Humano ganha +2 livres e começa com 2 pontos a mais.
- **Valores iniciais:** cada raça começa com valores próprios, sem atributos em 0.
- **Classes:** Guerreiro, Ladino, Patrulheiro, Mago e Clérigo, definidas pela arma. As
  habilidades da arma pedem atributo mínimo.
- **Habilidades:** 3 árvores de habilidades por raça.
- **Nível máximo:** em aberto, balanceado durante a criação.

---

## Parte 1 — Como o D&D faz

### Atributos
Seis atributos, com valores de 3 a 20. O que importa nos dados é o **modificador**:
`(valor − 10) ÷ 2`, arredondado para baixo. 10 dá +0, 14 dá +2, 20 dá +5.

| Atributo | Para que serve |
|---|---|
| **Força** | Ataque e dano corpo a corpo, carga, atletismo, armadura pesada |
| **Destreza** | Ataque e dano à distância e com armas leves, Classe de Armadura (CA), iniciativa, furtividade |
| **Constituição** | Pontos de vida por nível, manter concentração em magias, resistir a veneno |
| **Inteligência** | Magia do mago, conhecimento (arcano, história), investigação |
| **Sabedoria** | Magia de clérigo/druida, **Percepção**, intuição, resistir a efeitos mentais |
| **Carisma** | Magia de bardo/feiticeiro/bruxo, persuasão, enganação, intimidação |

No D&D, **Percepção não é atributo**: é uma *perícia* (skill) de Sabedoria. Há 18 perícias, cada
uma ligada a um atributo (Atletismo → Força, Furtividade → Destreza, Arcanismo → Inteligência…).

### Como se distribui
- **Compra de pontos** (point buy): todos começam em 8 e há 27 pontos. Até 13, cada ponto custa
  1; o 14 e o 15 custam 2 cada. Ninguém começa acima de 15.
- **Valores fixos:** 15, 14, 13, 12, 10, 8, distribuídos à vontade.
- **Rolagem:** 4d6 por atributo, descartando o menor dado.
- A **raça** somava +2 em um atributo e +1 em outro (regras de 2014; em 2024 isso foi para o
  "antecedente" do personagem). Ao subir de nível, de tempos em tempos ganha-se +2 para distribuir,
  com teto de 20.

### Raças
Dão bônus de atributo, tamanho, velocidade e **traços** (visão no escuro, resistências, sopro…).
Qualquer raça pode ser de qualquer classe; a raça só deixa certas combinações mais fortes.

### Classes
Cada classe tem um **atributo principal** (guerreiro: Força ou Destreza; mago: Inteligência;
clérigo: Sabedoria…), um dado de vida (d6 para o mago, d12 para o bárbaro) e as proficiências.
São 12–13 classes: bárbaro, bardo, bruxo, clérigo, druida, feiticeiro, guerreiro, ladino, mago,
monge, paladino, patrulheiro (e artífice).

### Armas e armaduras
- **Simples x marciais:** as marciais pedem treino (proficiência).
- **Dano por dado:** adaga d4, espada curta d6, espada longa d8, machado grande d12…
- **Propriedades:** *acuidade* (usa Força **ou** Destreza), *leve* (duas armas), *pesada*,
  *duas mãos*, *versátil* (uma ou duas mãos), *alcance*, *à distância*.
- **Atributo do ataque:** corpo a corpo usa Força; à distância e acuidade usam Destreza.
- **Armaduras:** leve (soma toda a Destreza na CA), média (Destreza até +2), pesada (CA alta,
  ignora Destreza, exige Força mínima).

### Como o D&D tenta impedir "tudo em Força"
1. **Custos crescentes:** subir de 14 para 15 custa o dobro de subir de 8 para 9.
2. **Cada atributo aparece em vários sistemas:** Constituição dá vida a *todo mundo*; Destreza
   dá CA e iniciativa; Sabedoria dá Percepção e protege contra controle mental.
3. **Testes de resistência por atributo:** monstros miram o seu ponto fraco (um guerreiro sem
   Sabedoria é dominado; um mago sem Constituição cai com veneno).
4. **Fora do combate:** armadilhas, portas, enigmas e conversas pedem atributos diferentes.

### Onde o D&D falha (e não devemos copiar)
- **Atributos que viram lixo:** para muitas classes, Inteligência e Carisma não fazem nada em
  combate. Eles são os primeiros a ir para 8.
- **Destreza forte demais:** dá ataque, dano, CA, iniciativa e furtividade. Força perde.
- **Degraus:** só os números pares mudam o modificador, então 13 e 12 são quase iguais.
  Num jogo eletrônico, cada ponto deve valer alguma coisa.

---

## Parte 2 — O que falta decidir

### A. Valores iniciais de cada raça
Todas as raças começam com **12 pontos**, com **pelo menos 1 em cada atributo**. O Humano começa
com **14** (os 2 a mais), equilibrado e sem nenhum atributo baixo.

| Raça | Força | Agilidade | Vigor | Intelecto | Percepção | Carisma | Total |
|---|---|---|---|---|---|---|---|
| Humano | 2 | 2 | 3 | 2 | 2 | 3 | 14 |
| Elfo | 1 | 3 | 1 | 4 | 2 | 1 | 12 |
| Anão | 3 | 1 | 4 | 2 | 1 | 1 | 12 |
| Draconato | 4 | 1 | 2 | 1 | 1 | 3 | 12 |
| Celestial | 1 | 1 | 1 | 2 | 3 | 4 | 12 |

- **Humano:** Vigor 3 (tenacidade, "até a morte") e Carisma 3 (aumentar o dano do grupo).
- **Anão:** Intelecto 2, pela metalurgia.

### B. Um alerta sobre o ritmo: o atributo passa o dado cedo
Com +3 por nível, quem coloca o ponto livre num atributo de afinidade sobe **+2 por nível**
nele. Um elfo com Intelecto:

| Nível | Intelecto | Média de um d12 | Quem pesa mais |
|---|---|---|---|
| 1 | 4 | 6,5 | o dado |
| 3 | 8 | 6,5 | **o atributo já passou** |
| 10 | 22 | 6,5 | quase só o atributo |

Você disse que o atributo pesar mais é bom **mais para o fim**. Aqui isso acontece já no nível 3.
Há três saídas, que podem ser combinadas:

1. **As armas e habilidades rolam mais dados com o tempo.** Uma espada comum rola d8; a mesma
   espada melhorada pela forja anã rola 2d8; uma habilidade forte rola 3d8. A sorte cresce junto
   com o personagem. *(Minha recomendação: combina com a forja anã e com as habilidades sendo o
   centro do jogo.)*
2. **Os mínimos sobem com a campanha.** Inimigos mais fortes têm mínimo maior. Isso mantém a
   chance de falhar, mas não aumenta o peso da sorte no resultado.
3. **Menos pontos por nível:** por exemplo, +3 só a cada 2 níveis. Mais lento, perto do ritmo de
   mesa.

### C. Classes pela arma
A arma define a classe; as habilidades vêm da arma e pedem atributo mínimo.

| Classe | Armas | Atributo principal | Exemplo de habilidade |
|---|---|---|---|
| **Guerreiro** | Espadas, machados, martelos | Força | *Golpe devastador* (machado, Força 6): 2d12 |
| **Ladino** | Adagas, lâminas curtas | Agilidade | *Ataque furtivo* (adaga, Agilidade 5): dobra o dano se o alvo não te viu |
| **Patrulheiro** | Arcos, bestas | Percepção | *Tiro certeiro* (arco, Percepção 6): ignora parte da armadura |
| **Mago** | Cajados, varinhas, grimórios | Intelecto | *Bola de fogo* (cajado, Intelecto 6): 3d6 em área |
| **Clérigo** | Maças, símbolos sagrados | Carisma | *Bênção* (símbolo, Carisma 5): o próximo aliado rola +1 dado |

### D. As três árvores de cada raça
Nomes e exemplos para as mecânicas que você descreveu:

| Raça | Árvore 1 | Árvore 2 | Árvore 3 |
|---|---|---|---|
| **Humano** | **Tenacidade:** aguentar mais, resistir a efeitos, *Até a morte* (continua lutando por um turno com 0 de vida) | **Espírito de viver:** levantar após cair, recuperar vida entre lutas, inspirar quem está caído | **Comando:** gritos de guerra e formações que aumentam o dano do grupo |
| **Elfo** | **Invocação:** chamar seres mágicos (espíritos da floresta, fadas, um lobo feérico) | **Vínculo:** fortalecer as invocações, trocar de lugar com elas, compartilhar sentidos | **Feérico:** conversar com seres mágicos, pedir favores, acalmar criaturas, encantar a própria arma |
| **Anão** | **Forja:** criar armas e equipamentos | **Metalurgia:** fortalecer, encantar com runas, consertar, mais dados na arma | **Profundezas:** visão noturna, sentir a pedra, resistir a veneno, achar minério e tesouro |
| **Draconato** | **Transformação:** a mudança gradual em dragão (garras, escamas, chifres, asas, forma final) | **Chama:** controle avançado de fogo (o sopro e as variações dele, área, queimadura) | **Escamas:** resistências a elementos e dano, intimidar |
| **Celestial** | **Luz:** magias de luz fortes, cegar, banir criaturas sombrias | **Graça:** grandes curas, reviver, proteger | **Asas:** voo aprimorado, ficar acima do combate, descer sobre o inimigo |

Assim a raça ganha um peso enorme no estilo de jogo: um guerreiro draconato que se transforma é
muito diferente de um guerreiro anão que forja a própria arma.

---

## Perguntas abertas

1. **Valores iniciais:** a tabela A está boa?
2. **Ritmo:** qual das saídas de B? (Recomendo a 1, as armas e habilidades rolarem mais dados.)
3. **Trocar de arma troca de classe?** Um guerreiro pode pegar um arco e virar patrulheiro, ou a
   classe fica fixa depois da criação?
4. **Árvores de raça:** os nomes e exemplos da tabela D estão no caminho certo?
5. **Os pontos de habilidade:** as habilidades das árvores são liberadas só pelo nível, ou há
   pontos de habilidade por nível para o jogador escolher o que liberar?
