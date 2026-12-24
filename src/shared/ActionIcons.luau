--!strict
-- The combat actions' icons, drawn in code (art/icons/v2/draw.py writes the SVGs; pack.py makes one
-- image of 8 x 5 cells of 128 px, and the same greyed for what can't be used now). The background's
-- colour says what kind of action it is. Each action (CombatRules.SKILLS id) has its cell's corner;
-- an action with no icon keeps its text glyph.

local ActionIcons = {}

ActionIcons.IMAGE = "rbxassetid://130431339864480" -- the atlas (asset FC_ActionIcons2D)
ActionIcons.IMAGE_OFF = "rbxassetid://75504028759486" -- greyed (FC_ActionIcons2D_off)
ActionIcons.CELL = 128

local CELLS: { [string]: { number } } = {
	ate_a_morte = { 0, 0 },
	balsamo = { 128, 0 },
	bencao = { 256, 0 },
	bola_fogo = { 384, 0 },
	chama = { 512, 0 },
	chuva_flechas = { 640, 0 },
	corte_fundo = { 768, 0 },
	derrubar = { 896, 0 },
	desafio = { 0, 128 },
	escudo_arcano = { 128, 128 },
	estocada = { 256, 128 },
	faca = { 384, 128 },
	faisca = { 512, 128 },
	flecha_presa = { 640, 128 },
	flechada = { 768, 128 },
	folego = { 896, 128 },
	garras = { 0, 256 },
	giro = { 128, 256 },
	golpe = { 256, 256 },
	golpe_baixo = { 384, 256 },
	guarda_alta = { 512, 256 },
	luz = { 640, 256 },
	machadada = { 768, 256 },
	martelo_runico = { 896, 256 },
	missil = { 0, 384 },
	pancada = { 128, 384 },
	pele_de_pedra = { 256, 384 },
	prece = { 384, 384 },
	punhalada = { 512, 384 },
	racha_escudo = { 640, 384 },
	raio_de_luz = { 768, 384 },
	runa = { 896, 384 },
	runa_fogo = { 0, 512 },
	runa_pedra = { 128, 512 },
	santuario = { 256, 512 },
	segundo_folego = { 384, 512 },
	sombras = { 512, 512 },
	sopro = { 640, 512 },
	tiro_certeiro = { 768, 512 },
	vinculo = { 896, 512 },
}
ActionIcons.CELLS = CELLS

-- An ImageLabel showing the action's icon (nil when it has none), filling its parent;
-- `off`: greyed; `corner`: how round, as its parent.
function ActionIcons.Label(skillId: string, off: boolean?, corner: number?): ImageLabel?
	local cell = CELLS[skillId]
	if not cell then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.Name = "Icon"
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Image = if off then ActionIcons.IMAGE_OFF else ActionIcons.IMAGE
	img.ImageRectOffset = Vector2.new(cell[1], cell[2])
	img.ImageRectSize = Vector2.new(ActionIcons.CELL, ActionIcons.CELL)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, corner or 4)
	round.Parent = img
	return img
end

return ActionIcons
