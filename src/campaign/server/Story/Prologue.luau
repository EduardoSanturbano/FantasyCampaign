--!strict
-- The Prologue's opening (docs/HISTORIA.md, "Prólogo: o Javali Manco"): the party at the bar,
-- the Guide (Corvin) comes in from the night, asks if they are a group and offers the job; the
-- party votes. Next (to do): the bandits burst in looking for him (the tutorial fight).
--
-- Tavern space (server/Tavern): the bar along X, the party's stools at z = 0.6 (stool 1 at x 4.8
-- ... stool 4 at x -4.8), seated facing -Z; the door at (-24, 0, -6.9) on the back wall.
-- Corvin ends up at the bar's left end, facing the party, so every shot frames the same people
-- for every player: nobody's own character is privileged.

local Prologue = {}

-- Camera shots (tavern space). `at` = where it looks; `follow` = an actor it keeps looking at.
Prologue.SHOTS = {
	-- the whole room from above the front-right corner, the party small at the bar
	wide = { from = Vector3.new(10, 10.5, 17), at = Vector3.new(-7, 3, -1), fov = 60 },
	-- high over the tables, looking down at the door
	door = { from = Vector3.new(-20.5, 9, 6.5), at = Vector3.new(-24, 4.2, -6.5), fov = 52 },
	-- following Corvin as he crosses the room, from in front of the stools
	walk = { from = Vector3.new(-3, 6.4, 9.5), follow = "Guide", fov = 50 },
	-- from behind the bar, a little to the right: the four faces in a row, Corvin at the edge
	party = { from = Vector3.new(1.6, 6.9, -4.6), at = Vector3.new(0, 4.5, 0.8), fov = 64 },
	-- Corvin medium close, over the shoulder of whoever sits on stool 4 (the nearest to him)
	guide = { from = Vector3.new(-3.4, 6.6, 4.2), at = Vector3.new(-9, 4.6, 2.2), fov = 40 },
	-- high, from behind the party: the four backs at the bar and Corvin facing them
	together = { from = Vector3.new(4, 8.5, 10.5), at = Vector3.new(-4, 3.5, 0.8), fov = 55 },
}

-- Where Corvin waits outside, and where he stops (feet, tavern space).
local OUTSIDE = CFrame.lookAt(Vector3.new(-24, 0, -9.5), Vector3.new(-24, 0, 0))
local AT_BAR = Vector3.new(-9, 0, 2.2) -- a step back from the bar, facing the stools
local PARTY = Vector3.new(0, 0, 0.6)

Prologue.STEPS = {
	{ "place", "Guide", OUTSIDE },
	{ "shot", "wide" },
	{ "wait", 3 },
	{ "shot", "door" },
	{ "wait", 0.8 },
	{ "door", true, 1.3 },
	-- in through the door and two steps aside, clear of the leaf before it closes
	{ "walk", "Guide", { Vector3.new(-24, 0, -4.5), Vector3.new(-22, 0, -2.2) }, 3.2 },
	{ "say", "Corvin", "Boa noite. A estrada lá fora está fria... e aqui dentro, o cheiro de sempre: cerveja azeda e gente procurando trabalho." },
	{ "door", false, 1 },
	{ "shot", "walk" },
	-- along the aisle by the back wall (behind table 1's bench), then up to the bar's end
	{ "walk", "Guide", { Vector3.new(-13, 0, -2.4), AT_BAR }, 4 },
	{ "face", "Guide", PARTY },
	{ "shot", "guide" },
	{ "say", "Corvin", "Quatro de vocês no mesmo balcão, com cara de quem não dorme numa cama há semanas." },
	{ "say", "Corvin", "Vocês são um grupo?" },
	{ "shot", "party" },
	{ "wait", 2.2 },
	{ "shot", "guide" },
	{ "say", "Corvin", "Não precisam responder. Eu reconheço um grupo quando vejo um." },
	{ "shot", "together" },
	{ "say", "Corvin", "Meu nome é Corvin. Uma caravana de suprimentos sumiu na estrada norte, perto de Brumavale. Três carroças, seis homens. Nenhum voltou." },
	{ "say", "Corvin", "Preciso de gente que saiba usar o que carrega na cintura. Vinte moedas de prata por cabeça. Metade agora." },
	{ "shot", "party" },
	{
		"choice",
		"prologo_oferta",
		"Corvin espera a resposta.",
		{ { "aceitar", "Aceitar" }, { "negociar", "Pedir mais ouro" }, { "recusar", "Recusar" } },
		{
			aceitar = {
				{ "shot", "guide" },
				{ "say", "Corvin", "Bom. Gente decidida vive mais na estrada." },
				{ "say", "Corvin", "Partimos ao primeiro sinal de sol. Descansem: Brumavale fica a dois dias de caminhada." },
			},
			negociar = {
				{ "shot", "guide" },
				{ "say", "Corvin", "Ha. Mercenários de verdade, então." },
				{ "say", "Corvin", "Trinta. E nem uma moeda a mais: o resto eu guardo para os enterros." },
				{ "flag", "negociou", true },
			},
			recusar = {
				{ "shot", "guide" },
				{ "say", "Corvin", "Hm. Cada um sabe o peso da própria bolsa." },
				{ "say", "Corvin", "Fico no quarto dos fundos até o amanhecer. Se mudarem de ideia, batam duas vezes." },
				{ "flag", "recusou", true },
			},
		},
	},
	{ "shot", "wide", 2.5 },
	{ "wait", 2.5 },
	{ "progress", "prologo_oferta_feita" },
}

return Prologue
