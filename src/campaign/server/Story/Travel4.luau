--!strict
-- The last road (Chapter 4): from the last place of Chapter 3 north to the Tower of the Bell
-- (routes elarin_torre and ninho_torre in server/TravelBoard). The mist now covers half the
-- kingdom: crossing it means a fight, going round costs time.

local Travel4 = {}

Travel4.START = {
	{ "say", "", "O grupo parte para o norte. Cada légua, o céu fica mais cinza e o chão mais mudo." },
	{ "say", "", "A Cinza já cobre metade do reino." },
}

Travel4.EVENTS = {
	nevoa_final = {
		{ "say", "", "A névoa atravessa a estrada de um lado a outro, como um muro. Lá dentro, vultos andam em fila, para o norte." },
		{
			"choice",
			"nevoa_final",
			"O muro de névoa não tem fim à vista.",
			{ { "atravessar", "Atravessar a névoa" }, { "contornar", "Contornar" } },
			{
				atravessar = {
					{ "say", "", "O grupo entra na névoa. Os vultos se viram, todos de uma vez." },
					{
						"combat",
						"nevoa_final",
						{
							win = { { "say", "", "Do outro lado, o ar volta a ser ar. Ninguém olha para trás." } },
							lose = {
								{ "say", "", "O grupo sai da névoa se arrastando, pelo outro lado, mais fraco e mais tarde." },
								{ "flag", "_turnos", 1 },
							},
						},
						{ arena = "cinzas", enemies = { "tomado", "tomado", "elfo_tomado", "anao_tomado" } },
					},
				},
				contornar = {
					{ "say", "", "Dois dias inteiros dando a volta. Quando o grupo enfim passa, a névoa já avançou mais." },
					{ "flag", "_turnos", 2 },
					{ "flag", "torre_atrasados", true },
				},
			},
		},
	},
}

Travel4.ARRIVAL = {
	{ "say", "", "No fim do mundo cinzento, uma torre. Alta, estreita, sem janelas. No topo, um sino de bronze." },
	{ "say", "", "A Torre do Sino. O lugar onde o pacto foi feito." },
}

return Travel4
