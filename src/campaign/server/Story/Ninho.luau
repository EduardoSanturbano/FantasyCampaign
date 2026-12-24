--!strict
-- Chapter 3, the Ninho de Brasa (played by server/Chapter3Service): the dragonborn guardian
-- Sarkha, the chained dragon Ignarth, three clues, the grey hoods coming for his scales, and the
-- vote: free him or keep him chained (flag "dragao_livre"). Visited second, the Ash has got there
-- first: the chains crack, more hoods come and they strike first.
-- Positions in the Ninho's space (server/Ninho).

local Story = {}

Story.SHOTS = {
	chegada = { from = Vector3.new(0, 14, 32), at = Vector3.new(0, 4, -30), fov = 55 },
	sarkha = { from = Vector3.new(3, 4.6, 0), at = Vector3.new(7, 4.2, -8), fov = 40 },
	dragao = { from = Vector3.new(-8, 4.6, 2), at = Vector3.new(0.5, 4, -13), fov = 50 },
	correntes = { from = Vector3.new(21, 6.5, -16), at = Vector3.new(15.6, 6.4, -27), fov = 45 },
	escamas = { from = Vector3.new(-15, 6, -30), at = Vector3.new(-5.6, 4, -38), fov = 45 },
	altar = { from = Vector3.new(-9, 4, -1), at = Vector3.new(-16, 2, -8), fov = 40 },
}
Story.SARKHA_AT = CFrame.lookAt(Vector3.new(7, 0, -8), Vector3.new(0, 0, 30))
Story.GUIDE_AT = CFrame.lookAt(Vector3.new(-6, 0, 30), Vector3.new(0, 0, -30))

function Story.Arrival(second: boolean): { any }
	local steps: { any } = {
		{ "shot", "chegada" },
		{ "say", "", "No fundo da cratera, deitado sobre brasas, um dragão. Correntes da grossura de troncos o prendem ao chão." },
	}
	if second then
		table.insert(steps, { "say", "", "As correntes estão rachadas. Há cinza nas escamas: a névoa chegou aqui antes do grupo." })
	end
	for _, s in {
		{ "shot", "sarkha" },
		{ "say", "Sarkha", "Forasteiros. Os draconatos guardam este lugar há vinte anos. Guardamos ele... e guardamos o mundo dele." },
		{ "say", "Corvin", "Viemos saber de onde veio a escama que pagou um pacto." },
		{ "say", "Sarkha", "Então olhem. Mas não acordem Ignarth." },
	} do
		table.insert(steps, s)
	end
	return steps
end

Story.CLUES = {
	correntes = {
		{ "shot", "correntes" },
		{ "say", "", "As correntes têm um selo de bronze: um sino dentro de um círculo. Forjadas em Khaz-Dorun." },
	},
	escamas = {
		{ "shot", "escamas" },
		{ "say", "", "No flanco do dragão, um pedaço sem escamas, cicatrizado há muito tempo. Alguém cortou ali, com cuidado." },
	},
	altar = {
		{ "shot", "altar" },
		{ "say", "", "Uma pedra de oferendas com nomes gravados: os cavaleiros da Ordem do Sino." },
		{ "say", "", "Um dos nomes foi raspado a faca. Sobrou só a primeira letra: C." },
		{ "flag", "nome_raspado", true },
	},
}

Story.WAKE = {
	{ "shot", "dragao" },
	{ "say", "", "O dragão abre um olho. Dourado, do tamanho de uma porta." },
	{ "say", "Ignarth", "Vocês cheiram a sino." },
	{ "say", "Ignarth", "Vinte anos atrás, homens de sino me prenderam e tiraram minha pele, escama por escama, para pagar uma promessa." },
	{ "say", "Ignarth", "E você, velho. Eu lembro do seu cheiro." },
	{ "say", "Corvin", "..." },
	{ "shot", "chegada" },
	{ "say", "", "Do alto da cratera, capuzes cinzentos descem pelas pedras. Vieram terminar o que começaram." },
	{ "say", "Sarkha", "Eles querem o resto das escamas! Defendam o dragão!" },
}

function Story.Fight(second: boolean): { any }
	local enemies = if second then { "bandido", "arqueiro", "bandido", "arqueiro", "bandido" } else { "bandido", "arqueiro", "bandido" }
	return {
		{
			"combat",
			"ninho",
			{
				win = {
					{ "shot", "chegada" },
					{ "say", "", "Os capuzes que sobram recuam pelas pedras e somem na fumaça." },
				},
				lose = {
					{ "shot", "chegada" },
					{ "say", "", "Sarkha e os draconatos expulsam os capuzes, mas não antes de arrancarem mais escamas. Ignarth sangra fogo." },
					{ "flag", "dragao_ferido", true },
				},
			},
			{ arena = "ninho", enemies = enemies, ambush = second },
		},
	}
end

Story.CHOICE = {
	{ "shot", "dragao" },
	{ "say", "Ignarth", "As correntes estão fracas. Um golpe da sua lâmina de runas e eu estou livre." },
	{ "shot", "sarkha" },
	{ "say", "Sarkha", "Se ele sair, ninguém sabe o que fará. Vinte anos de dor viram fúria." },
	{
		"choice",
		"dragao_livre",
		"As correntes esperam.",
		{ { "libertar", "Libertar o dragão" }, { "manter", "Manter as correntes" } },
		{
			libertar = {
				{ "shot", "dragao" },
				{ "say", "", "A Lâmina Rúnica corta o selo de bronze. As correntes caem, uma a uma." },
				{ "say", "Ignarth", "Eu lembrarei de quem quebrou as correntes. Quando a hora chegar." },
				{ "say", "", "O dragão sobe, e o céu do Ninho fica vermelho." },
			},
			manter = {
				{ "shot", "dragao" },
				{ "say", "Ignarth", "Então vocês são iguais a eles." },
				{ "shot", "sarkha" },
				{ "say", "Sarkha", "Talvez tenha sido o certo. Talvez não. Vamos descobrir juntos." },
			},
		},
	},
}

return Story
