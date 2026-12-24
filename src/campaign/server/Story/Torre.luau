--!strict
-- Chapter 4, "A Torre do Sino": the end of the campaign (played by server/Chapter4Service).
-- Every earlier choice comes back here (docs/HISTORIA.md, "Como as escolhas pesam"):
--
--   Voices(flags)   the Grey Herald speaks with the voices of those the party saved or lost
--   Allies(flags)   who comes to help: Lia and Brumavale, Hilda's dwarves, the dragon, the elves
--   Fight(...)      the Herald and the taken at the tower's foot; each ally takes some of them
--   Price(trusted)  who pays to undo the pact: Corvin (if the party kept him), or destroy the
--                   bell, or seal the tower. Saved as "final" = magia | sem_magia | contida
--   Epilogue(flags) what became of each place, then the end
-- Positions in the tower's space (server/Torre).

local Story = {}

Story.SHOTS = {
	chegada = { from = Vector3.new(-5, 7, 72), at = Vector3.new(0, 44, -46), fov = 66 },
	arauto = { from = Vector3.new(4, 5, -10), at = Vector3.new(0, 4.5, -20), fov = 40 },
	aliados = { from = Vector3.new(-6.5, 6.5, 24), at = Vector3.new(0, 4, 4), fov = 55 },
	topo = { from = Vector3.new(2.5, 75, -6), at = Vector3.new(0, 82, -46), fov = 50 },
	queda = { from = Vector3.new(-2, 5, -4), at = Vector3.new(10, 3, -21), fov = 50 },
}
Story.HERALD_AT = CFrame.lookAt(Vector3.new(0, 0, -20), Vector3.new(0, 0, 20))
Story.GUIDE_AT = CFrame.lookAt(Vector3.new(-6, 0, 34), Vector3.new(0, 0, -20))
-- where each ally stands when they arrive
Story.ALLY_AT = {
	Lia = CFrame.lookAt(Vector3.new(-10, 0, 8), Vector3.new(0, 0, -20)),
	Hilda = CFrame.lookAt(Vector3.new(10, 0, 8), Vector3.new(0, 0, -20)),
	Aelwen = CFrame.lookAt(Vector3.new(-4, 0, 12), Vector3.new(0, 0, -20)),
	Sarkha = CFrame.lookAt(Vector3.new(4, 0, 12), Vector3.new(0, 0, -20)),
}

export type Flags = { [string]: any }

local function append(to: { any }, steps: { any })
	for _, s in steps do
		table.insert(to, s)
	end
end

Story.ARRIVAL = {
	{ "shot", "chegada" },
	{ "say", "", "Ao pé da torre, uma figura de manto cinza espera. Não tem rosto próprio: tem o de quem olha para ela." },
	{ "hide", "Arauto", false },
	{ "shot", "arauto" },
	{ "say", "Arauto Cinzento", "Vocês vieram. Ele sempre disse que viriam." },
	{ "say", "Corvin", "O Arauto. A voz do pacto." },
}

function Story.Voices(f: Flags): { any }
	local s: { any } = { { "shot", "arauto" } }
	if f.brumavale_salva then
		table.insert(s, { "say", "Arauto Cinzento", "Os moradores que vocês acordaram em Brumavale... eu ainda escuto a respiração deles." })
	else
		table.insert(s, { "say", "Arauto (com a voz de Brumavale)", "Vocês quebraram o sino, e nós viramos pó. Lembram de nós?" })
	end
	if f.thrain_fugiu then
		table.insert(s, { "say", "Arauto (com a voz de Thrain)", "Eu fugi das minas, mas não fugi dele. Ninguém foge." })
	else
		table.insert(s, { "say", "Arauto (com a voz de Thrain)", "Escama de dragão... vocês leram o livro. Que bom. Agora sabem o preço." })
	end
	if f.dragao_livre == "manter" then
		table.insert(s, { "say", "Arauto Cinzento", "O dragão continua acorrentado. Eu agradeço." })
	end
	if f.confia_em_corvin == "nao" then
		table.insert(s, { "say", "Arauto Cinzento", "Até o velho vocês deixaram para trás. Quem vai pagar, agora?" })
	else
		table.insert(s, { "say", "Arauto Cinzento", "Corvin. Testemunha. Você ainda tem uma assinatura a honrar." })
		table.insert(s, { "say", "Corvin", "Eu sei." })
	end
	return s
end

-- the allies that come (each takes on one of the Herald's taken)
function Story.AllyList(f: Flags): { string }
	local out = {}
	if f.brumavale_salva then
		table.insert(out, "Lia")
	end
	if f.arma_runica then
		table.insert(out, "Hilda")
	end
	if f.dragao_livre == "libertar" then
		table.insert(out, "Ignarth")
	end
	local passes = 0
	for i = 1, 3 do
		if f["elarin_t" .. i] == "pass" then
			passes += 1
		end
	end
	if passes >= 2 then
		table.insert(out, "Aelwen")
	end
	return out
end

function Story.Allies(allies: { string }): { any }
	local s: { any } = {
		{ "shot", "arauto" },
		{ "say", "", "Da névoa atrás do Arauto saem os tomados: gente de todo o reino, de olhos brancos, em fila." },
	}
	if #allies == 0 then
		table.insert(s, { "say", "Corvin", "Ninguém vem nos ajudar. Então é com a gente." })
		return s
	end
	table.insert(s, { "shot", "aliados" })
	for _, a in allies do
		if a == "Lia" then
			append(s, { { "hide", "Lia", false }, { "say", "Lia", "Viemos também! Todo mundo de Brumavale que conseguia andar." } })
		elseif a == "Hilda" then
			append(s, { { "hide", "Hilda", false }, { "say", "Hilda", "Khaz-Dorun paga suas dívidas. Machados, para a frente!" } })
		elseif a == "Aelwen" then
			append(s, { { "hide", "Aelwen", false }, { "say", "Aelwen", "A floresta mandou seus arcos." } })
		elseif a == "Ignarth" then
			append(s, { { "shot", "topo" }, { "say", "", "Um rugido racha o céu: Ignarth desce das nuvens e cospe fogo sobre a névoa." }, { "shot", "aliados" } })
		end
	end
	table.insert(s, { "say", "", "Os aliados seguram uma parte dos tomados. O resto é do grupo." })
	return s
end

function Story.Fight(enemies: { string }, ambush: boolean): { any }
	return {
		{ "hide", "Arauto", true },
		{
			"combat",
			"torre",
			{
				win = {
					{ "hide", "Arauto", false },
					{ "shot", "arauto" },
					{ "say", "", "O Arauto cai de joelhos. O manto se esvazia, mas a voz continua." },
					{ "say", "Arauto Cinzento", "Vocês não podem matar uma promessa. Só pagar por ela." },
				},
				lose = {
					{ "hide", "Arauto", false },
					{ "shot", "arauto" },
					{ "say", "", "O grupo cai diante do Arauto. O sino no alto da torre começa a tocar sozinho." },
				},
			},
			{ arena = "torre", enemies = enemies, ambush = ambush },
		},
	}
end

local ENDINGS = {
	corvin = {
		{ "shot", "topo" },
		{ "say", "", "Corvin sobe a torre devagar, apoiado no cajado. Lá de cima, o sino toca ao contrário." },
		{ "say", "", "A névoa do reino inteiro corre para a torre como água para um ralo, e entra no velho." },
		{ "say", "", "Quando o som acaba, no alto da torre só há um chapéu de aba larga, com uma pena vermelha." },
		{ "shot", "chegada" },
		{ "say", "", "A magia volta ao mundo. Os Celestiais brilham de novo, a árvore-mãe floresce, as forjas de Khaz-Dorun acendem sozinhas." },
		{ "flag", "final", "magia" },
	},
	sino = {
		{ "shot", "topo" },
		{ "say", "", "A Lâmina Rúnica e os braços de todo o grupo derrubam o sino." },
		{ "show", "Sino", false },
		{ "wait", 0.7 },
		{ "show", "SinoNoChao", true },
		{ "shot", "queda" },
		{ "say", "", "Ele cai da torre, racha no chão e se cala para sempre." },
		{ "shot", "chegada" },
		{ "say", "", "A Cinza morre com ele. E a magia também: o mundo fica mais seguro, e mais cinza." },
		{ "flag", "final", "sem_magia" },
	},
	selar = {
		{ "shot", "chegada" },
		{ "say", "", "O grupo fecha a porta da torre com pedra, ferro e runas. Lá dentro, o sino continua a vibrar, baixinho." },
		{ "say", "", "A Cinza para de avançar. Mas não recua. Alguém vai ter que voltar aqui um dia." },
		{ "flag", "final", "contida" },
	},
}

function Story.Price(trusted: boolean): { any }
	if trusted then
		return {
			{ "shot", "arauto" },
			{ "say", "Corvin", "O pacto só se desfaz se alguém tocar o sino ao contrário, lá de cima, e ficar com o preço: a Cinza inteira, num corpo só." },
			{ "say", "Corvin", "Eu assinei. Eu pago." },
			{
				"choice",
				"preco",
				"Quem paga o preço do pacto?",
				{ { "corvin", "Deixar Corvin subir" }, { "sino", "Destruir o sino" }, { "selar", "Selar a torre" } },
				{ corvin = ENDINGS.corvin, sino = ENDINGS.sino, selar = ENDINGS.selar },
			},
		}
	end
	return {
		{ "shot", "arauto" },
		{ "say", "", "Sem Corvin, ninguém sabe ao certo como desfazer o pacto. Só há duas saídas, e as duas custam caro." },
		{
			"choice",
			"preco",
			"O sino espera.",
			{ { "sino", "Destruir o sino" }, { "selar", "Selar a torre" } },
			{ sino = ENDINGS.sino, selar = ENDINGS.selar },
		},
	}
end

-- after a lost fight: the allies (or Corvin) drag the party away and the tower is sealed
Story.FORCED = {
	{ "say", "", "Mãos puxam o grupo para longe: aliados, ou só a sorte. Alguém fecha a porta da torre com o que encontra." },
	{ "say", "", "A Cinza para de avançar. Mas não recua." },
	{ "flag", "final", "contida" },
}

function Story.Epilogue(f: Flags): { any }
	local s: { any } = { { "shot", "chegada" }, { "say", "", "Depois." } }
	table.insert(s, {
		"say", "",
		if f.brumavale_salva then "Em Brumavale, Lia toca o sino da igreja todo domingo. Só para lembrar que pode."
			else "Brumavale continua vazia. Às vezes alguém deixa flores no cemitério, sem dizer de quem.",
	})
	table.insert(s, {
		"say", "",
		if f.arma_runica then "As portas de Khaz-Dorun ficam abertas, e Hilda guarda uma brasa acesa para quando o grupo voltar."
			else "Khaz-Dorun reabre as portas, devagar, desconfiada como sempre.",
	})
	table.insert(s, {
		"say", "",
		if f.dragao_livre == "libertar" then "Ignarth voa sobre o Ninho de Brasa. Os draconatos dizem que às vezes ele pousa só para dormir em paz."
			else "No Ninho de Brasa, as correntes de Ignarth foram trocadas por correntes novas.",
	})
	table.insert(s, {
		"say", "",
		if f.final == "magia" then "Em Elarin, a árvore-mãe solta folhas novas, verdes como nunca."
			elseif f.final == "sem_magia" then "Em Elarin, a árvore-mãe vive, mas não brilha mais."
			else "Em Elarin, os elfos vigiam o norte, esperando o dia em que o sino voltar a tocar.",
	})
	table.insert(s, { "say", "", "Fim da campanha: A Cinza de Valdoren." })
	table.insert(s, { "progress", "fim" })
	return s
end

return Story
