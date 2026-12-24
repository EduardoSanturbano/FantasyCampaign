--!strict
-- Chapter 3, the forest of Elarin (played by server/Chapter3Service): the elf elder Aelwen and
-- the trial: three rolls (Percepção, Intelecto, Carisma), each saved as "elarin_t1..3". Two or
-- more passed, the elves tell; fewer, taken elves come out of the wood drawn by the discord and
-- the party proves itself fighting. Either way Aelwen tells where the pact was made.
-- Visited second, the mother-tree is almost all grey and the trial is harder (minimum 13).
-- Positions in Elarin's space (server/Elarin).

local Story = {}

Story.SHOTS = {
	chegada = { from = Vector3.new(0, 7, 40), at = Vector3.new(0, 22, -34), fov = 60 },
	arvore = { from = Vector3.new(16, 6, -6), at = Vector3.new(0, 20, -34), fov = 55 },
	aelwen = { from = Vector3.new(3, 4.6, -10), at = Vector3.new(0, 4.2, -18), fov = 40 },
}
Story.AELWEN_AT = CFrame.lookAt(Vector3.new(0, 0, -18), Vector3.new(0, 0, 20))
Story.GUARDS_AT = { CFrame.lookAt(Vector3.new(-8, 0, -16), Vector3.new(0, 0, 20)), CFrame.lookAt(Vector3.new(8, 0, -16), Vector3.new(0, 0, 20)) }
Story.GUIDE_AT = CFrame.lookAt(Vector3.new(-6, 0, 14), Vector3.new(0, 0, -18))

function Story.Arrival(second: boolean): { any }
	return {
		{ "shot", "chegada" },
		{
			"say",
			"",
			if second then "No centro da floresta, a árvore-mãe. Quase toda a copa já está cinza; as folhas caem como neve suja."
				else "No centro da floresta, a árvore-mãe. Metade da copa ainda verde. A outra metade, cinza.",
		},
		{ "shot", "aelwen" },
		{ "say", "Aelwen", "Humanos, anões, draconatos... e um velho que já esteve aqui antes." },
		{ "say", "Corvin", "Aelwen." },
		{ "say", "Aelwen", "Vocês querem saber onde o pacto foi feito. Os elfos guardam essa memória, e só a entregam a quem passa pelo julgamento." },
	}
end

function Story.Trial(second: boolean): { any }
	local min = if second then 13 else 11
	return {
		{ "shot", "aelwen" },
		{ "say", "Aelwen", "Primeiro: escutem a floresta. O que ela diz?" },
		{
			"check", "per", 20, min,
			{
				pass = { { "say", "", "Entre as folhas, o grupo ouve um sino. Muito distante. Muito ao norte." } },
				fail = { { "say", "", "Só o vento. Aelwen não diz nada." } },
			},
			"elarin_t1",
		},
		{ "say", "Aelwen", "Segundo: o que pesa mais, uma promessa ou quem a fez?" },
		{
			"check", "int", 20, min,
			{
				pass = { { "say", "", "\"Quem a fez\", responde o grupo. \"Promessas não sangram.\" Aelwen sorri, de leve." } },
				fail = { { "say", "", "A resposta sai torta. Aelwen balança a cabeça." } },
			},
			"elarin_t2",
		},
		{ "say", "Aelwen", "Terceiro: falem por seus povos. Por que a floresta deveria confiar em vocês?" },
		{
			"check", "cha", 20, min,
			{
				pass = { { "say", "", "{carisma} fala de Brumavale, de Khaz-Dorun, dos que foram salvos. A floresta escuta." } },
				fail = { { "say", "", "As palavras não convencem. Os guardas elfos levam a mão aos arcos." } },
			},
			"elarin_t3",
		},
	}
end

Story.PASSED = {
	{ "shot", "aelwen" },
	{ "say", "Aelwen", "A floresta aceita vocês." },
}

Story.FAILED = {
	{ "shot", "arvore" },
	{ "say", "", "Da mata saem vultos: elfos de olhos brancos, arcos cinzentos. Atraídos pela discórdia, como moscas." },
	{ "say", "Aelwen", "Os nossos, tomados. Se a floresta não confia em palavras, confiará em aço. Defendam-na." },
	{
		"combat",
		"elarin",
		{
			win = { { "shot", "aelwen" }, { "say", "Aelwen", "Vocês lutaram pela floresta. Isso conta mais que respostas." } },
			lose = { { "shot", "aelwen" }, { "say", "", "Os guardas de Aelwen terminam o que o grupo começou." }, { "say", "Aelwen", "Vocês sangraram pela floresta. Isso basta." } },
		},
		{ arena = "elarin", enemies = { "elfo_tomado", "elfo_tomado", "lobo" } },
	},
}

function Story.Reveal(second: boolean): { any }
	local steps: { any } = {
		{ "shot", "aelwen" },
		{ "say", "Aelwen", "O pacto foi feito na Torre do Sino, no extremo norte." },
		{ "say", "Aelwen", "Lá, a Ordem trocou a magia do mundo por vinte anos de paz. A guerra que vinha nunca veio." },
		{ "say", "Aelwen", "Os vinte anos acabaram no ano passado. A Cinza é a conta chegando." },
		{ "flag", "sabe_do_pacto", true },
	}
	if second then
		table.insert(steps, { "shot", "arvore" })
		table.insert(steps, { "say", "Aelwen", "A árvore-mãe não vai durar outra estação. Se forem à torre, vão logo." })
	end
	return steps
end

return Story
