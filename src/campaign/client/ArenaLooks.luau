--!strict
-- The light, the fog and the board's lines of each fight arena (server/ArenaScenes; "campo" is
-- the road's meadow). The fog's colour also paints the far walls round the place (CombatView's
-- dome), so the distance melts away.

export type Look = { light: { [string]: any }, edge: Color3, edgeAlpha: number }

local rgb = Color3.fromRGB

local function look(clock: number, brightness: number, ambient: Color3, outdoor: Color3, top: Color3, fog: Color3, near: number, far: number,
	edge: Color3, edgeAlpha: number?): Look
	return {
		light = {
			ClockTime = clock,
			Brightness = brightness,
			Ambient = ambient,
			OutdoorAmbient = outdoor,
			ColorShift_Top = top,
			FogColor = fog,
			FogStart = near,
			FogEnd = far,
			EnvironmentDiffuseScale = 0.35,
			EnvironmentSpecularScale = 0.25,
		},
		edge = edge,
		edgeAlpha = edgeAlpha or 0.45,
	}
end

local BLACK = Color3.new()

local LOOKS: { [string]: Look } = {
	campo = look(15.8, 2.3, rgb(116, 104, 90), rgb(150, 136, 112), rgb(255, 226, 180), rgb(214, 196, 160), 70, 230, rgb(58, 46, 30)),
	-- a cold dusk, the last light on the snow
	neve = look(16.2, 2.0, rgb(126, 128, 146), rgb(152, 156, 176), rgb(255, 206, 170), rgb(190, 192, 210), 60, 260, rgb(70, 84, 116)),
	-- candlelight on pale stone
	cripta = look(0, 0, rgb(132, 118, 104), rgb(100, 90, 80), BLACK, rgb(40, 34, 30), 80, 210, rgb(222, 200, 160), 0.6),
	mina = look(0, 0, rgb(122, 102, 84), rgb(90, 76, 62), BLACK, rgb(38, 29, 22), 70, 200, rgb(226, 190, 140), 0.62),
	forja = look(0, 0, rgb(126, 110, 98), rgb(96, 84, 74), BLACK, rgb(48, 36, 30), 80, 240, rgb(230, 196, 150), 0.62),
	ninho = look(16.8, 1.5, rgb(142, 114, 104), rgb(156, 118, 102), rgb(255, 176, 130), rgb(132, 74, 54), 60, 240, rgb(255, 170, 110), 0.6),
	elarin = look(9.6, 1.5, rgb(104, 124, 108), rgb(130, 156, 136), rgb(230, 245, 220), rgb(182, 208, 190), 55, 230, rgb(44, 66, 40)),
	cinzas = look(15, 1.2, rgb(126, 122, 116), rgb(142, 138, 132), rgb(220, 218, 214), rgb(168, 166, 162), 40, 170, rgb(66, 62, 58)),
	torre = look(16, 1.4, rgb(118, 117, 120), rgb(134, 133, 136), rgb(214, 200, 190), rgb(122, 121, 124), 60, 270, rgb(40, 38, 38)),
}

return LOOKS
