--!strict
-- The road from Brumavale to Khaz-Dorun (between Chapter 1 and Chapter 2): the scenes on the
-- travel board (route "khazdorun" in server/TravelBoard). Same steps as Story/Travel.

local Travel2 = {}

Travel2.START = {
	{ "say", "", "O grupo deixa Brumavale para trás, rumo às montanhas do oeste." },
	{ "say", "Corvin", "Khaz-Dorun fecha as portas para quase todo mundo. Vamos ter que dar um bom motivo." },
}

Travel2.EVENTS = {
	refugiados = {
		{ "say", "", "Uma família na beira da estrada: uma carroça sem cavalo, crianças com cinza no cabelo." },
		{ "say", "Refugiado", "Fugimos de Vau-do-Corvo. A névoa chegou numa noite e levou metade da vila." },
		{ "say", "Refugiado", "Não temos comida desde ontem. Por favor..." },
		{
			"choice",
			"evento_refugiados",
			"As crianças olham para as mochilas do grupo.",
			{ { "dividir", "Dividir a comida" }, { "seguir", "Seguir viagem" } },
			{
				dividir = {
					{ "say", "", "O grupo divide o que tem. A mãe chora baixinho, agradecendo." },
					{ "say", "Refugiado", "Uma coisa: a névoa veio do norte. E antes dela, um sino. Lembrem disso." },
					{ "flag", "refugiados_ajudados", true },
					{ "flag", "pista_sino_norte", true },
				},
				seguir = {
					{ "say", "Corvin", "Não podemos salvar todo mundo na estrada. Só podemos chegar mais rápido." },
				},
			},
		},
	},
	lobos = {
		{ "say", "", "Na subida da montanha, uivos. Olhos amarelos entre as pedras." },
		{ "say", "Corvin", "Lobos. Magros de fome... e com cinza no pelo." },
		{
			"combat",
			"lobos",
			{
				win = {
					{ "say", "", "O último lobo foge ganindo para dentro da névoa." },
					{ "say", "Corvin", "Até os bichos estão sendo tomados. Isso está se espalhando mais rápido do que eu pensava." },
				},
				lose = {
					{ "say", "", "O grupo recua pelas pedras, sangrando. Os lobos não seguem; ficam olhando, imóveis, como se alguém os chamasse de volta." },
					{ "flag", "_turnos", 1 },
				},
			},
			{ arena = "neve", enemies = { "lobo", "lobo", "lobo" } },
		},
	},
}

Travel2.ARRIVAL = {
	{ "say", "", "No fim da trilha, a montanha tem uma porta: Khaz-Dorun, a cidade dos anões, talhada na rocha." },
	{ "say", "", "A porta está fechada. Há um ano, dizem, ninguém entra nem sai." },
}

return Travel2
