--!strict
-- Chapter 1, "O Sino de Brumavale" (docs/HISTORIA.md), played by server/BrumavaleService:
--
--   CHEGADA      the party walks into the empty village (then explores freely)
--   CLUES        the feast table, the diary, the footprints: each one found plays here, for all
--   ALL_CLUES    after the three, a sob under a cellar hatch
--   LIA          the hatch: Lia; the bell tolls by itself; Father Anselmo comes out smiling
--   SPLIT        whoever has the most Carisma goes with the priest; the rest stay with Lia
--                (the planned split, played one line after the other for now)
--   REVEAL       both lines meet in the crypt: the townsfolk asleep in the mist, tied to a bell
--   FIGHT        Anselmo and the taken; then the bell: ring it backwards or destroy it
--   ENDING       Corvin knows the bell: the Order of the Bell, forged in Khaz-Dorun. Level 2.
-- Positions are in Brumavale's space (server/Brumavale), the crypt's in its own
-- (CombatArena.CRYPT_AT). {carisma} is the name of the party member with the most Carisma.

local Story = {}

Story.SHOTS = {
	entrada = { from = Vector3.new(0, 9, 84), at = Vector3.new(0, 6, 0), fov = 55 },
	mesa = { from = Vector3.new(-17, 7, 19), at = Vector3.new(-11, 3, 8), fov = 50 },
	diario = { from = Vector3.new(-16.5, 5.5, 22), at = Vector3.new(-22.8, 2, 17.6), fov = 45 },
	pegadas = { from = Vector3.new(-8, 10, -6), at = Vector3.new(0, 1, -30), fov = 55 },
	porao = { from = Vector3.new(24, 8, 34), at = Vector3.new(27, 1, 22.5), fov = 50 }, -- between the houses (not inside one)
	lia = { from = Vector3.new(23.5, 4.2, 30.5), at = Vector3.new(26, 2.6, 25), fov = 40 },
	sino = { from = Vector3.new(9, 17, 20), at = Vector3.new(0, 34, -38), fov = 30 },
	padre = { from = Vector3.new(7, 5, -12), at = Vector3.new(1, 4, -24), fov = 45 },
	igreja = { from = Vector3.new(-7, 5, -22), at = Vector3.new(0, 4, -32), fov = 45 },
	cemiterio = { from = Vector3.new(20, 8, -34), at = Vector3.new(30, 1, -46), fov = 50 },
}
Story.CRYPT_SHOTS = {
	cripta = { from = Vector3.new(-3, 11, 29), at = Vector3.new(0, 5.5, -16), fov = 66 },
	sino = { from = Vector3.new(8, 5, -11), at = Vector3.new(0, 10, -27), fov = 50 },
	padre = { from = Vector3.new(-6, 5, 4), at = Vector3.new(0, 4, -8), fov = 45 },
}

-- where the NPCs wait (feet, Brumavale space)
Story.LIA_HIDDEN = CFrame.new(27, -6, 22.5)
Story.LIA_OUT = CFrame.lookAt(Vector3.new(26, 0, 25), Vector3.new(20, 0, 28))
Story.PRIEST_HIDDEN = CFrame.lookAt(Vector3.new(0, 0, -37.5), Vector3.new(0, 0, 0))
Story.GUIDE_AT = CFrame.lookAt(Vector3.new(-7, 0, 56), Vector3.new(0, 0, 0))
Story.PARTY_LIA = { Vector3.new(18, 0, 28), Vector3.new(20, 0, 31), Vector3.new(16, 0, 31), Vector3.new(14, 0, 28) }

Story.CHEGADA = {
	{ "shot", "entrada" },
	{ "say", "", "Brumavale. Nenhum cachorro late, nenhuma porta range. Só a cinza, fina e fria, cobrindo tudo." },
	{ "say", "Corvin", "Olhem tudo. Ninguém some sem deixar rastro." },
}

Story.CLUES = {
	mesa = {
		{ "shot", "mesa" },
		{ "say", "", "Pratos servidos, pão ainda macio debaixo da cinza. Ninguém terminou de comer." },
		{ "say", "Corvin", "Levantaram no meio da refeição. Todos de uma vez." },
	},
	diario = {
		{ "shot", "diario" },
		{ "say", "", "Um diário aberto num banco. A última página:" },
		{ "say", "", "\"Domingo. O padre Anselmo anunciou a missa da névoa. Disse que quem for nunca mais vai sentir medo.\"" },
	},
	pegadas = {
		{ "shot", "pegadas" },
		{ "say", "", "Pegadas de dezenas de pés, todas na mesma direção: a igreja." },
		{ "say", "", "Nenhuma volta." },
	},
}

Story.ALL_CLUES = {
	{ "shot", "porao" },
	{ "say", "", "Um som abafado, vindo do chão. Um soluço, debaixo de um alçapão." },
}

Story.LIA = {
	{ "party", Story.PARTY_LIA, Vector3.new(27, 0, 22.5) },
	{ "place", "Guide", CFrame.lookAt(Vector3.new(19, 0, 24), Vector3.new(27, 0, 23)) },
	{ "shot", "porao" },
	{ "say", "", "O alçapão range. Lá embaixo, encolhida entre sacos de batata, uma menina." },
	{ "place", "Lia", Story.LIA_OUT },
	{ "hide", "Lia", false },
	{ "shot", "lia" },
	{ "say", "Lia", "Não! Não me levem pra missa!" },
	{ "say", "Corvin", "Calma, pequena. Ninguém aqui é da igreja." },
	{ "say", "Lia", "O padre chamou todo mundo para a missa da névoa. A mamãe foi. Todo mundo foi." },
	{ "say", "Lia", "Eu me escondi. Depois o sino tocou... e ninguém voltou." },
	{ "shot", "sino" },
	{ "wait", 1 },
	{ "say", "", "O sino da igreja toca. Uma vez. Duas." },
	{ "say", "Lia", "É ele." },
	{ "shot", "padre" },
	{ "door", true, 1.6 },
	{ "hide", "Padre", false },
	{ "walk", "Padre", { Vector3.new(0, 0, -30), Vector3.new(1, 0, -24) }, 3 },
	{ "door", false, 1.6 },
	{ "say", "Padre Anselmo", "Viajantes! Que bênção, em dias tão cinzentos." },
	{ "say", "Padre Anselmo", "Venham, a igreja tem pão e abrigo. E a pequena Lia... estávamos tão preocupados." },
	{
		"choice",
		"brumavale_convite",
		"O padre sorri e espera.",
		{ { "aceitar", "Ir com o padre" }, { "desconfiar", "Desconfiar" } },
		{
			aceitar = {
				{ "say", "", "{carisma} acompanha o padre até a igreja. Os outros ficam com Lia." },
			},
			desconfiar = {
				{ "say", "Padre Anselmo", "Desconfiança... a estrada ensina isso, eu sei." },
				{ "say", "", "Ainda assim, {carisma} vai com ele, para ganhar tempo. Os outros ficam com Lia." },
			},
		},
	},
}

Story.SPLIT = {
	-- at the church door: whoever went with the priest
	{ "place", "Padre", CFrame.lookAt(Vector3.new(0, 0, -32), Vector3.new(-3, 0, -26)) },
	{ "shot", "igreja" },
	{ "say", "Padre Anselmo", "Esta igreja já teve trezentas almas aos domingos. Hoje tem a paz que elas procuravam." },
	{
		"choice",
		"brumavale_igreja",
		"{carisma} olha o padre de perto.",
		{ { "observar", "Observar as mãos dele" }, { "perguntar", "Perguntar da missa" } },
		{
			observar = {
				{ "say", "", "Nas mangas do padre, cinza fresca. Debaixo das unhas, também." },
				{ "flag", "padre_suspeito", true },
			},
			perguntar = {
				{ "say", "Padre Anselmo", "A missa da névoa? Um consolo para quem tem medo. Nada mais." },
				{ "say", "", "Ele não pisca ao dizer isso." },
			},
		},
	},
	-- meanwhile, at the cemetery: the others with Lia
	{ "shot", "cemiterio" },
	{ "say", "", "Enquanto isso, no cemitério: covas abertas. Vazias. Nenhum corpo, só cinza." },
	{ "say", "Lia", "É por ali que o sino canta. Debaixo da terra." },
	{ "say", "", "Entre as covas, um alçapão de ferro, aberto por dentro. Os degraus descem para debaixo da igreja." },
}

Story.REVEAL = {
	{ "shot", "cripta" },
	{ "say", "", "Debaixo da igreja, as duas metades do grupo se reencontram." },
	{ "say", "", "Na cripta, os moradores de Brumavale: de pé, olhos abertos, imóveis na névoa." },
	{ "shot", "sino" },
	{ "say", "", "Fios de cinza saem de cada um e sobem até um sino de bronze, pendurado no escuro." },
	{ "shot", "padre" },
	{ "say", "Padre Anselmo", "Vocês não deviam ter descido." },
	{ "say", "Padre Anselmo", "Mas a Cinza perdoa. A Cinza apaga o medo, a dor... e todo o resto." },
	{ "say", "Corvin", "Esse sino... Anselmo, o que você fez?" },
}

Story.FIGHT = {
	-- the scene's own priest and guide step aside while the fight's figures take the board
	{ "hide", "Padre", true },
	{ "hide", "Guide", true },
	{
		"combat",
		"brumavale",
		{
			win = {
				{ "hide", "Padre", false },
				{ "hide", "Guide", false },
				{ "shot", "padre" },
				{ "say", "", "Anselmo cai de joelhos. A cinza em volta dele se desfaz em pó." },
				{ "say", "Padre Anselmo", "Ele... vai... ouvir." },
				{ "shot", "sino" },
				{
					"choice",
					"brumavale_sino",
					"O sino ainda vibra.",
					{ { "inverter", "Tocar o sino ao contrário" }, { "destruir", "Destruir o sino" } },
					{
						inverter = {
							{ "say", "", "O grupo puxa a corda ao contrário. O som sai torto, como um grito engolido." },
							{ "show", "Fios", false }, -- the threads let them go
							{ "shot", "cripta" },
							{ "say", "", "Um a um, os moradores piscam. Caem de joelhos. Respiram." },
							{ "say", "Lia", "Mamãe!" },
							{ "say", "", "Muito longe, alguma coisa responde ao som." },
							{ "flag", "brumavale_salva", true },
						},
						destruir = {
							{ "show", "Sino", false },
							{ "show", "SinoNoChao", true },
							{ "show", "Fios", false },
							{ "say", "", "O bronze racha com um estalo. Os fios de cinza se rompem." },
							{ "shot", "cripta" },
							{ "wait", 1 },
							{ "show", "Moradores", false },
							{ "say", "", "E os moradores se desfazem, como estátuas de areia ao vento." },
							{ "say", "Lia", "Não... não, não..." },
							{ "flag", "brumavale_salva", false },
						},
					},
				},
			},
			lose = {
				{ "hide", "Padre", false },
				{ "hide", "Guide", false },
				{ "shot", "padre" },
				{ "say", "", "O grupo cai. Anselmo ergue as mãos para o sino." },
				{ "say", "Corvin", "Não enquanto eu estiver de pé." },
				{ "shot", "sino" },
				{ "say", "", "O cajado de Corvin acerta o sino. O bronze racha, os fios de cinza se rompem, e Anselmo foge pela névoa." },
				{ "shot", "cripta" },
				{ "say", "", "Os moradores se desfazem em pó." },
				{ "flag", "brumavale_salva", false },
				{ "flag", "padre_fugiu", true },
			},
		},
		{ arena = "cripta", enemies = { "padre", "tomado", "tomado", "tomado" } },
	},
}

Story.ENDING = {
	{ "shot", "sino" },
	{ "say", "Corvin", "Esse símbolo no sino... é da Ordem do Sino. Fazia vinte anos que eu não via um." },
	{ "say", "Corvin", "Foi forjado nas montanhas, em Khaz-Dorun. Se quisermos entender a Cinza, é para lá que vamos." },
	{ "say", "", "O grupo chega ao nível 2." },
	{ "flag", "nivel", 2 },
	{ "say", "", "Fim do Capítulo 1." },
	{ "progress", "fim_capitulo_1" },
}

return Story
