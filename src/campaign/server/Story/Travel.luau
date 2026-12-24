--!strict
-- The road from Pedravelha to Brumavale (docs/HISTORIA.md, between the Prologue and Chapter 1):
-- the scenes that play on the travel board. Same steps as any cutscene (server/Cutscene), but
-- with no camera shots: the board stays in view. An empty speaker is the narrator.
-- `{ "flag", "_turnos", n }` costs the party n more turns of the day (TravelService reads it).

local Travel = {}

Travel.START = {
	{ "say", "", "Ao amanhecer, o grupo deixa Pedravelha pela estrada do norte." },
	{ "say", "Corvin", "Brumavale fica além do bosque e do rio. Dois dias, se a estrada for gentil." },
}

Travel.EVENTS = {
	mercador = {
		{ "say", "", "Na beira da estrada, uma carroça tombada. Um velho mercador tenta, sozinho, erguer a roda quebrada." },
		{ "say", "Mercador", "Ei! Vocês aí! Uma ajuda, pelo amor dos deuses. Não tenho prata... mas tenho mercadoria." },
		{ "say", "Corvin", "Ajudar custa tempo. E tempo, nesta estrada, é o que a caravana não teve." },
		{
			"choice",
			"evento_mercador",
			"A roda pesa. O dia corre.",
			{ { "ajudar", "Ajudar" }, { "seguir", "Seguir viagem" } },
			{
				ajudar = {
					{ "say", "", "Com o ombro de todos, a carroça volta para a estrada." },
					{ "say", "Mercador", "Que os deuses paguem em dobro! Levem isto: bálsamo de casca-roxa. Fecha corte como linha de costura." },
					{ "flag", "balsamo", true },
					{ "flag", "_turnos", 1 },
				},
				seguir = {
					{ "say", "Mercador", "Pois que a estrada seja mais gentil com vocês do que foi comigo..." },
					{ "say", "Corvin", "Não olhem para trás. Só pesa." },
				},
			},
		},
	},
	pegadas = {
		{ "say", "", "A lama guarda marcas: rodas de carroça saindo da estrada, para dentro do bosque. Muitas pegadas. Nenhuma voltando." },
		{ "say", "Corvin", "As carroças da caravana. Saíram da estrada aqui." },
		{
			"choice",
			"evento_pegadas",
			"As marcas somem entre as árvores.",
			{ { "seguir", "Seguir as marcas" }, { "estrada", "Continuar pela estrada" } },
			{
				seguir = {
					{ "say", "", "Entre as árvores, uma caixa de suprimentos aberta. Dentro, só cinza: fina e fria, como neve que não derrete." },
					{ "say", "Corvin", "...Cinza. Então é verdade." },
					{ "flag", "pista_cinza", true },
					{ "flag", "_turnos", 1 },
				},
				estrada = {
					{ "say", "Corvin", "Brumavale primeiro. Se a caravana passou por aqui, foi para lá." },
				},
			},
		},
	},
	emboscada = {
		{ "say", "", "Um tronco atravessado na estrada. Do mato, saem três figuras de capuz cinza." },
		{ "say", "Bandido", "O velho do chapéu vem com a gente. O resto pode ir embora." },
		{ "say", "Corvin", "Não conheço esses homens. Mas eles parecem me conhecer." },
		{
			"choice",
			"evento_emboscada",
			"Os capuzes cinzentos esperam.",
			{ { "lutar", "Lutar" }, { "negociar", "Negociar" }, { "fugir", "Cortar pelo bosque" } },
			{
				lutar = {
					{ "say", "Corvin", "Fiquem longe do arqueiro. E não deixem que me levem." },
					{
						"combat",
						"emboscada",
						{
							win = {
								{ "say", "", "O último capuz cai no capim. Os que ainda respiram fogem para o mato, deixando para trás um pano cinza bordado com um sino." },
								{ "say", "Corvin", "..." },
								{ "flag", "pano_do_sino", true },
							},
							lose = {
								{ "say", "", "O grupo cai, um a um. Quando os capuzes se voltam para o velho, o cajado de Corvin estala no chão." },
								{ "say", "Corvin", "Basta." },
								{ "say", "", "Os bandidos recuam, como se tivessem visto um fantasma. Somem no mato. O grupo se levanta, ferido e devagar." },
								{ "flag", "_turnos", 1 },
							},
						},
					},
				},
				negociar = {
					{ "say", "Bandido", "Hm. Hoje não. Mas a Cinza sempre encontra quem procura." },
					{ "say", "", "Eles somem entre as árvores, tão quietos quanto chegaram." },
				},
				fugir = {
					{ "say", "", "O grupo corta pelo mato. Galhos, lama, e o resto da tarde perdido." },
					{ "flag", "_turnos", 1 },
				},
			},
		},
	},
}

Travel.ARRIVAL = {
	{ "say", "", "Brumavale surge no fim da estrada: telhados quietos, nenhuma fumaça nas chaminés. A cinza cobre tudo como poeira velha." },
	{ "say", "", "Então, o sino da igreja toca. Uma vez. Duas." },
	{ "say", "Corvin", "Ninguém deveria estar lá para tocá-lo." },
}

return Travel
