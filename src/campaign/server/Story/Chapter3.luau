--!strict
-- The end of Chapter 3, played in whichever place the party visits second (server/
-- Chapter3Service): Corvin tells the truth (he signed the pact as a witness), and the party votes
-- whether to keep going with him (flag "confia_em_corvin" = "sim" | "nao"). Level 4. The shot
-- given is that place's own (Story/Ninho or Story/Elarin).

local Story = {}

function Story.Final(shot: string, scratchedName: boolean): { any }
	local steps: { any } = {
		{ "shot", shot },
		{ "say", "Corvin", "Eu preciso contar uma coisa. Antes que outra pessoa conte." },
		{ "say", "Corvin", "Eu era da Ordem do Sino. Estava na torre naquela noite. Assinei o pacto como testemunha." },
	}
	if scratchedName then
		table.insert(steps, { "say", "Corvin", "O nome raspado na pedra do Ninho era o meu. Eu mesmo raspei, anos depois." })
	end
	for _, s in {
		{ "say", "Corvin", "Vim consertar o que ajudei a quebrar. Se vocês não quiserem mais andar comigo, eu entendo." },
		{
			"choice",
			"confia_em_corvin",
			"Corvin espera, o chapéu na mão.",
			{ { "sim", "Seguir com Corvin" }, { "nao", "Seguir sem ele" } },
			{
				sim = { { "say", "Corvin", "Obrigado. Vou fazer valer." } },
				nao = {
					{ "say", "Corvin", "Então eu sigo atrás, de longe. A torre fica ao norte. Não demorem." },
					{ "say", "", "Ele vai embora sem olhar para trás. A pena vermelha some entre as árvores." },
				},
			},
		},
		{ "say", "", "O grupo chega ao nível 4." },
		{ "flag", "nivel", 4 },
		{ "say", "", "Fim do Capítulo 3." },
		{ "progress", "fim_capitulo_3" },
	} do
		table.insert(steps, s)
	end
	return steps
end

return Story
