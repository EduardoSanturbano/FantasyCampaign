--!strict
-- Chapter 2, "As Forjas de Khaz-Dorun" (docs/HISTORIA.md), played by server/KhazDorunService:
--
--   Gate(cloth)   at the closed gate: convince the guard (Carisma), tell of Brumavale's bell
--                 (Intelecto; no roll if the party carries the grey cloth with the bell), or go
--                 round by the old mines. Saves "kd_entrada" = "portao" | "minas"
--   MINES         the old copper mine: a fight against miners taken by the Ash
--   HALL          inside: Hilda, the forge master, lets them see the Old Forge
--   CLUES         the bell's mould, the ledger (dragon scale paid for the pact), the cold furnace
--   Council(warned)  Councillor Thrain's eyes are white. If Corvin trusts the party (they didn't
--                 haggle in the Prologue) he warns them in time; if not, Thrain strikes first
--   Fight(warned) Thrain and two taken dwarves on the forge's floor
--   ENDING        the runic blade (flag "arma_runica"), level 3, the dragon and the elves: the
--                 party votes where Chapter 3 begins
-- Positions in Khaz-Dorun's space (server/KhazDorun).

local Story = {}

Story.SHOTS = {
	portao = { from = Vector3.new(-3, 6, 16), at = Vector3.new(0, 13, -40), fov = 58 },
	guarda = { from = Vector3.new(7, 4.5, -24), at = Vector3.new(-6, 4, -33), fov = 45 },
	salao = { from = Vector3.new(-5, 24, -53), at = Vector3.new(3, 13, -112), fov = 70 },
	conselho = { from = Vector3.new(9, 6, -62), at = Vector3.new(0, 4, -78), fov = 50 },
	hilda = { from = Vector3.new(3, 4.6, -70), at = Vector3.new(0, 4.2, -78), fov = 40 },
	thrain = { from = Vector3.new(-1, 4.6, -70), at = Vector3.new(-5, 4.2, -78), fov = 38 },
	molde = { from = Vector3.new(-8, 7, -122), at = Vector3.new(-20, 4.6, -134), fov = 48 },
	registro = { from = Vector3.new(15.4, 7, -127.5), at = Vector3.new(19, 4.2, -134), fov = 38 },
	fornalha = { from = Vector3.new(-6, 6, -116), at = Vector3.new(0, 15, -154), fov = 62 },
}

-- where the NPCs stand (feet)
Story.NPCS = {
	{ name = "Guarda1", at = CFrame.lookAt(Vector3.new(-6, 0, -33), Vector3.new(0, 0, 0)) },
	{ name = "Guarda2", at = CFrame.lookAt(Vector3.new(6, 0, -33), Vector3.new(0, 0, 0)) },
	{ name = "Hilda", at = CFrame.lookAt(Vector3.new(0, 0, -79), Vector3.new(0, 0, -60)) },
	{ name = "Thrain", at = CFrame.lookAt(Vector3.new(-5, 0, -79), Vector3.new(0, 0, -60)) },
	{ name = "Borin", at = CFrame.lookAt(Vector3.new(5, 0, -79), Vector3.new(0, 0, -60)) },
}
-- the people of the city, watching the strangers from their doors (dress: Looks.DWARVES)
Story.TOWNSFOLK = {
	{ look = 1, at = CFrame.lookAt(Vector3.new(-39, 0, -66), Vector3.new(0, 0, -70)) },
	{ look = 2, at = CFrame.lookAt(Vector3.new(-37, 0, -69), Vector3.new(0, 0, -66)) },
	{ look = 3, at = CFrame.lookAt(Vector3.new(38, 0, -74), Vector3.new(0, 0, -72)) },
	{ look = 4, at = CFrame.lookAt(Vector3.new(25.5, 0, -83), Vector3.new(0, 0, -76)) },
	{ look = 1, at = CFrame.lookAt(Vector3.new(38, 0, -107), Vector3.new(0, 0, -100)) },
	{ look = 5, at = CFrame.lookAt(Vector3.new(-25.5, 0, -115), Vector3.new(-10, 0, -100)) },
	{ look = 2, at = CFrame.lookAt(Vector3.new(16, 0, -109), Vector3.new(0, 0, -90)) },
	{ look = 3, at = CFrame.lookAt(Vector3.new(0, 17.5, -96), Vector3.new(0, 17.5, -60)) }, -- on the bridge
	{ look = 4, at = CFrame.lookAt(Vector3.new(4, 17.5, -96), Vector3.new(0, 17.5, -60)) },
}
Story.GUIDE_OUT = CFrame.lookAt(Vector3.new(-6, 0, 56), Vector3.new(0, 0, -40))
Story.GUIDE_IN = CFrame.lookAt(Vector3.new(-7, 0, -62), Vector3.new(0, 0, -78))

local function toMines(): { any }
	return {
		{ "say", "Corvin", "Então vamos pelas minas velhas. Há uma entrada de cobre na encosta; ninguém a usa há cem anos." },
		{ "flag", "kd_entrada", "minas" },
	}
end

local function opened(): { any }
	return {
		{ "flag", "kd_entrada", "portao" },
	}
end

function Story.Gate(cloth: boolean): { any }
	local sino: { any }
	if cloth then
		sino = {
			{ "say", "", "{lider} desdobra o pano cinza com o sino bordado, o que os capuzes deixaram na estrada." },
			{ "say", "Guarda", "Esse símbolo... Onde vocês acharam isso? O Conselho precisa ver. Agora." },
		}
		for _, s in opened() do
			table.insert(sino, s)
		end
	else
		sino = {
			{ "say", "", "{lider} conta do sino de Brumavale: a cripta, os moradores imóveis, os fios de cinza." },
			{
				"check",
				"int",
				20,
				11,
				{
					pass = { { "say", "Guarda", "Um sino... com um símbolo de sino? Esperem aqui. O Conselho vai querer ouvir isso." }, opened()[1] },
					fail = { { "say", "Guarda", "Histórias de taverna. A porta continua fechada." }, toMines()[1], toMines()[2] },
				},
				"kd_teste_sino",
			},
		}
	end
	return {
		{ "shot", "portao" },
		{ "say", "", "Khaz-Dorun. Uma porta de pedra do tamanho de uma colina, fechada há um ano." },
		{ "shot", "guarda" },
		{ "say", "Guarda", "Alto! Ninguém entra. Ordem do Conselho: a Cinza não passa desta porta." },
		{ "say", "Corvin", "Não trazemos a Cinza. Trazemos perguntas sobre um sino. Um sino forjado aqui." },
		{
			"choice",
			"kd_portao",
			"O guarda espera, a mão no machado.",
			{ { "persuadir", "Convencer o guarda" }, { "sino", "Falar do sino de Brumavale" }, { "minas", "Procurar outra entrada" } },
			{
				persuadir = {
					{
						"check",
						"cha",
						20,
						13,
						{
							pass = { { "say", "Guarda", "...Está bem. Mas é o Conselho que decide o que fazer com vocês." }, opened()[1] },
							fail = { { "say", "Guarda", "Palavras bonitas. A porta continua fechada." }, toMines()[1], toMines()[2] },
						},
						"kd_teste_carisma",
					},
				},
				sino = sino,
				minas = toMines(),
			},
		},
	}
end

Story.OPEN_GATE = {
	{ "shot", "portao" },
	{ "say", "", "Com um gemido de pedra, a porta de Khaz-Dorun se abre." },
}

Story.MINES = {
	{ "say", "", "A boca da mina cheira a ferrugem e a cinza. Lá dentro, vultos se mexem: mineiros de olhos brancos." },
	{
		"combat",
		"minas",
		{
			win = {
				{ "say", "", "Os mineiros tomados caem. O túnel sobe e termina num alçapão... dentro de Khaz-Dorun." },
			},
			lose = {
				{ "say", "", "O grupo é arrastado para fora da mina, sem fôlego, por anões da guarda que ouviram a luta." },
				{ "say", "Guarda", "Vocês enfrentaram aquilo lá embaixo? ...Venham. O Conselho vai querer ver vocês." },
			},
		},
		{ arena = "mina", enemies = { "anao_tomado", "anao_tomado", "anao_tomado" } },
	},
}

Story.HALL = {
	{ "shot", "salao" },
	{ "say", "", "Por dentro, Khaz-Dorun é uma cidade inteira debaixo da pedra. E está quase em silêncio: as forjas estão frias." },
	{ "shot", "hilda" },
	{ "say", "Hilda", "Então vocês são os que falam de sinos. Sou Hilda, mestra da forja." },
	{ "say", "Hilda", "O Conselho fechou a porta para salvar o povo. Se trouxeram a Cinza, vão embora do jeito que entraram." },
	{ "say", "Corvin", "Trazemos perguntas, Hilda. A Forja Antiga. Deixe que eles vejam." },
	{ "say", "Hilda", "Vejam, então. A forja não tem mais segredos para esconder. Nem fogo." },
}

Story.CLUES = {
	molde = {
		{ "shot", "molde" },
		{ "say", "", "Um molde de sino, enorme e rachado. No bronze que ficou grudado, o mesmo símbolo: um sino dentro de um círculo." },
		{ "say", "Corvin", "..." },
	},
	registro = {
		{ "shot", "registro" },
		{ "say", "", "Um livro de registros, aberto há vinte anos na mesma página:" },
		{ "say", "", "\"Encomenda da Ordem do Sino. Metal entregue: escama de dragão, fundida a pedido do Mestre do Sino. O preço foi pago.\"" },
	},
	fornalha = {
		{ "shot", "fornalha" },
		{ "say", "", "A grande fornalha, apagada. Dentro, em vez de carvão, cinza fina e fria." },
		{ "say", "Hilda", "Ela apagou sozinha, há um ano. No mesmo dia em que a névoa chegou ao norte." },
	},
}

function Story.Council(warned: boolean): { any }
	local steps: { any } = {
		{ "shot", "hilda" },
		{ "say", "Hilda", "Escama de dragão... O Conselho jurou que esse registro tinha sido queimado." },
		{ "shot", "thrain" },
		{ "say", "Conselheiro Thrain", "E devia ter sido." },
		{ "say", "", "Os olhos de Thrain estão brancos, como os dos moradores de Brumavale." },
	}
	if warned then
		table.insert(steps, { "say", "Corvin", "Afastem-se dele! Agora!" })
	else
		table.insert(steps, { "say", "", "Corvin hesita um instante a mais. Desde a taverna, ele não confia inteiramente no grupo." })
		table.insert(steps, { "say", "", "Thrain ataca primeiro." })
	end
	return steps
end

function Story.Fight(warned: boolean): { any }
	return {
		{ "hide", "Thrain", true },
		{
			"combat",
			"khazdorun",
			{
				win = {
					{ "shot", "conselho" },
					{ "say", "", "Thrain cai, e o que sobra dele é cinza sobre a pedra." },
				},
				lose = {
					{ "shot", "conselho" },
					{ "say", "", "A guarda de Khaz-Dorun invade o salão. Thrain recua para as sombras das minas e some." },
					{ "flag", "thrain_fugiu", true },
				},
			},
			{ arena = "forja", enemies = { "thrain", "anao_tomado", "anao_tomado" }, ambush = not warned },
		},
	}
end

Story.ENDING = {
	{ "shot", "hilda" },
	{ "say", "Hilda", "Vocês nos mostraram o que estava dentro da nossa própria casa. A forja deve isso a vocês." },
	{ "shot", "fornalha" },
	{ "wait", 0.8 },
	{ "show", "Fogo", true }, -- the furnace, and every forge in the city
	{ "say", "", "Hilda reacende a fornalha com uma brasa guardada há um ano. Por uma noite inteira, o martelo canta." },
	{ "shot", "salao" },
	{ "say", "", "Ao amanhecer, ela entrega ao grupo uma lâmina com runas que brilham como brasa: a Lâmina Rúnica." },
	{ "flag", "arma_runica", true },
	{ "shot", "hilda" },
	{ "say", "Corvin", "Escama de dragão. Então foi isso que pagou o pacto..." },
	{ "say", "Hilda", "Só existe um dragão vivo: o que dorme acorrentado no Ninho de Brasa." },
	{ "say", "Hilda", "E se querem saber onde o pacto foi feito, os elfos de Elarin sabem. Mas não contam a qualquer um." },
	{ "say", "", "O grupo chega ao nível 3." },
	{ "flag", "nivel", 3 },
	{
		"choice",
		"capitulo3_primeiro",
		"Para onde, primeiro?",
		{ { "ninho", "O Ninho de Brasa" }, { "elarin", "A Floresta de Elarin" } },
		{
			ninho = { { "say", "Corvin", "O dragão, então. Que os deuses tenham pena de nós." } },
			elarin = { { "say", "Corvin", "Os elfos, então. Preparem a paciência." } },
		},
	},
	{ "say", "", "Fim do Capítulo 2." },
	{ "progress", "fim_capitulo_2" },
}

return Story
