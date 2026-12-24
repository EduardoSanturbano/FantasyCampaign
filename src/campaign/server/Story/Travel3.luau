--!strict
-- The roads of Chapter 3 (routes kd_ninho, kd_elarin, ninho_elarin, elarin_ninho in
-- server/TravelBoard): leaving Khaz-Dorun, the night camp with Corvin, the mist gaining ground
-- on the way to the second place, and the arrivals.

local Travel3 = {}

Travel3.START_A = {
	{ "say", "", "Com a Lâmina Rúnica nas costas, o grupo deixa Khaz-Dorun. Hilda fica na porta até perdê-los de vista." },
	{ "say", "Corvin", "Escama de dragão e segredos de elfo. A Ordem não deixou nada pela metade." },
}

Travel3.START_B = {
	{ "say", "", "O grupo segue para o segundo destino. No horizonte do norte, a névoa está mais alta do que antes." },
	{ "say", "Corvin", "Ela não espera por ninguém. Andem." },
}

Travel3.EVENTS = {
	acampamento = {
		{ "say", "", "A noite cai na estrada. O grupo acende uma fogueira entre as pedras." },
		{ "say", "Corvin", "Vocês querem perguntar alguma coisa. Perguntem logo, antes que eu durma." },
		{
			"choice",
			"acampamento_pergunta",
			"Uma pergunta, ao pé do fogo.",
			{ { "ordem", "\"O que era a Ordem do Sino?\"" }, { "corvin", "\"Quem é você, Corvin?\"" }, { "dormir", "Deixar ele dormir" } },
			{
				ordem = {
					{ "say", "Corvin", "Soldados. Juramentados para proteger o reino de qualquer guerra, a qualquer preço." },
					{ "say", "Corvin", "Esse 'qualquer preço' foi o erro." },
					{ "flag", "sabe_da_ordem", true },
				},
				corvin = {
					{ "say", "Corvin", "Um velho que conhece estradas. Hoje, só isso." },
					{ "say", "", "Ele vira para o lado e não diz mais nada. Mas demora a dormir." },
				},
				dormir = {
					{ "say", "", "O fogo estala. Ninguém pergunta nada. Pela primeira vez em dias, o grupo descansa." },
					{ "flag", "_turnos", 1 },
				},
			},
		},
	},
	nevoa = {
		{ "say", "", "Uma vila na beira da estrada, inteira dentro da névoa cinzenta. Nenhum som lá de dentro." },
		{ "say", "Corvin", "Não entrem. Quem entra, não sai. Contornem." },
		{ "say", "", "O grupo perde a tarde dando a volta. A Cinza está ganhando terreno." },
		{ "flag", "_turnos", 1 },
	},
}

Travel3.ARRIVAL_NINHO = {
	{ "say", "", "O chão escurece e esquenta. Basalto, rachaduras de lava, um cheiro de enxofre." },
	{ "say", "", "O Ninho de Brasa: a casa dos draconatos, e a prisão do último dragão." },
}

Travel3.ARRIVAL_ELARIN = {
	{ "say", "", "As árvores ficam altas demais para serem árvores comuns. A luz entra verde e prateada." },
	{ "say", "", "A Floresta de Elarin. Em algum lugar no centro dela, a árvore-mãe dos elfos." },
}

return Travel3
