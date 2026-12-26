-- 일러스트: 게임 속 3D 모형을 작은 무대에 올려 화면(ViewportFrame)에 그린다
-- 이미지 파일을 올리지 않아도 되고, 건물·탐험지 그림은 행성 위의 실제 모양과 같다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shapes"))

local Art = {}

---------------------------------------------------------------------
-- 무대 소품
---------------------------------------------------------------------
local SKIN = { 244, 208, 172 }
local SKIN2 = { 176, 122, 84 }
local FUR = { 140, 96, 60 }
local WOOD = { 134, 94, 58 }
local DARKWOOD = { 92, 62, 40 }
local LEAF = { 74, 150, 70 }
local STONE = { 150, 148, 142 }
local GLOW = { 255, 205, 110 }
local RED = { 214, 72, 64 }
local WHITE = { 240, 243, 248 }
local CYAN = { 90, 220, 255 }
local METAL = { 120, 126, 138 }

local function group(...)
	local out = {}
	for _, list in ipairs({ ... }) do
		for _, d in ipairs(list) do table.insert(out, d) end
	end
	return out
end

-- 모양 목록을 옮긴다 (회전은 그대로)
local function at(x, y, z, list)
	local out = {}
	for _, d in ipairs(list) do
		table.insert(out, { d[1], d[2], { d[3][1] + x, d[3][2] + y, d[3][3] + z }, d[4], d[5], d[6], d[7] })
	end
	return out
end

local function person(x, z, clothes, skin, s)
	s = s or 1
	return {
		{ "box", { 1.5 * s, 2 * s, 1.1 * s }, { x, 1 * s, z }, clothes or FUR, "Fabric" },
		{ "ball", { 1.5 * s, 1.5 * s, 1.5 * s }, { x, 2.7 * s, z }, skin or SKIN, "SmoothPlastic" },
		{ "ball", { 0.24 * s, 0.24 * s, 0.24 * s }, { x - 0.3 * s, 2.8 * s, z - 0.7 * s }, { 30, 30, 36 }, "SmoothPlastic" },
		{ "ball", { 0.24 * s, 0.24 * s, 0.24 * s }, { x + 0.3 * s, 2.8 * s, z - 0.7 * s }, { 30, 30, 36 }, "SmoothPlastic" },
	}
end

local function ground(color)
	return { { "cyl", { 1, 90 }, { 0, -0.5, 10 }, color, "Grass" } }
end

local function tree(x, z, s)
	return {
		{ "box", { 0.9 * s, 4 * s, 0.9 * s }, { x, 2 * s, z }, DARKWOOD, "Wood" },
		{ "ball", { 4.6 * s, 4.6 * s, 4.6 * s }, { x, 5.4 * s, z }, LEAF, "Grass" },
		{ "ball", { 3 * s, 3 * s, 3 * s }, { x + 1.4 * s, 4.4 * s, z - 0.8 * s }, { 98, 172, 84 }, "Grass" },
	}
end

local function campfire(x, z)
	return {
		{ "box", { 3, 0.6, 0.7 }, { x, 0.3, z }, DARKWOOD, "Wood", { 0, 35, 0 } },
		{ "box", { 3, 0.6, 0.7 }, { x, 0.4, z }, DARKWOOD, "Wood", { 0, -35, 0 } },
		{ "ball", { 1.7, 2.4, 1.7 }, { x, 1.6, z }, { 255, 140, 60 }, "Neon" },
		{ "ball", { 0.9, 1.4, 0.9 }, { x, 1.4, z - 0.6 }, GLOW, "Neon" },
	}
end

local function stars(count, seed)
	local out = {}
	for i = 1, count do
		local a = (i * 7.31 + seed) % 1
		local b = (i * 3.77 + seed * 2) % 1
		table.insert(out, { "ball", { 0.3, 0.3, 0.3 }, { (i / count - 0.5) * 44 + a * 2, 5 + b * 9, 16 }, WHITE, "Neon" })
	end
	return out
end

local function crystal(x, z, s, color)
	return {
		-- 가운데 큰 기둥과 양옆 작은 기둥. 빛나는 재질은 하얗게 떠서 쓰지 않는다
		{ "box", { 1 * s, 3.4 * s, 1 * s }, { x, 1.6 * s, z }, color, "SmoothPlastic", { 0, 35, 0 } },
		{ "box", { 0.7 * s, 2 * s, 0.7 * s }, { x + 0.8 * s, 0.9 * s, z - 0.3 * s }, color, "SmoothPlastic", { 0, 20, 10 } },
		{ "box", { 0.7 * s, 1.5 * s, 0.7 * s }, { x - 0.8 * s, 0.7 * s, z - 0.3 * s }, color, "SmoothPlastic", { 0, 50, -10 } },
	}
end

-- 둥근 행성: 겉에 얹을 것들을 함께 그린다
local function globe(color, patch)
	return {
		{ "ball", { 12, 12, 12 }, { 0, 6, 0 }, color, "Grass" },
		{ "ball", { 5, 3.4, 2 }, { -2.4, 7.6, -5 }, patch, "Grass" },
		{ "ball", { 3.6, 2.4, 2 }, { 2.8, 4.2, -5 }, patch, "Grass" },
	}
end

---------------------------------------------------------------------
-- 장면: sky는 배경색, view는 화면에 담을 너비와 높이
---------------------------------------------------------------------
local SKY_DAY = { 126, 186, 232 }
local SKY_DUSK = { 226, 148, 112 }
local SKY_NIGHT = { 28, 32, 66 }
local GRASS = { 106, 170, 84 }
local NIGHTGRASS = { 58, 92, 74 }

Art.SCENES = {
	-- 선택 사건
	wanderers = { sky = SKY_DUSK, view = { 20, 7 }, parts = group(ground({ 170, 150, 92 }), campfire(5, 0),
		person(8.4, 0.6), person(-2, 0, { 96, 104, 140 }, SKIN2), person(-4.6, 0.8, { 150, 92, 100 }), person(-6.6, -0.2, { 96, 104, 140 }, SKIN, 0.7),
		{ { "box", { 0.3, 4.4, 0.3 }, { -0.7, 2.2, -0.4 }, WOOD, "Wood" } }, tree(-11, 5, 1.1)) },
	mushroom = { sky = { 62, 74, 116 }, view = { 18, 7 }, parts = group(ground({ 60, 100, 78 }), {
		{ "cyl", { 3.6, 1.2 }, { 0, 1.8, 0 }, { 240, 232, 214 }, "SmoothPlastic" },
		{ "ball", { 5.4, 3, 5.4 }, { 0, 4, 0 }, { 170, 110, 240 }, "SmoothPlastic" },
		{ "ball", { 0.8, 0.8, 0.8 }, { -1.2, 4.6, -2 }, WHITE, "Neon" }, { "ball", { 0.8, 0.8, 0.8 }, { 1, 4.2, -2.4 }, WHITE, "Neon" },
		{ "cyl", { 2, 0.8 }, { 4.2, 1, -0.6 }, { 240, 232, 214 }, "SmoothPlastic" }, { "ball", { 3, 1.8, 3 }, { 4.2, 2.3, -0.6 }, CYAN, "Neon" },
		{ "cyl", { 1.4, 0.6 }, { -3.8, 0.7, -1 }, { 240, 232, 214 }, "SmoothPlastic" }, { "ball", { 2.2, 1.4, 2.2 }, { -3.8, 1.7, -1 }, { 255, 130, 180 }, "Neon" },
		}, person(7.6, 0), tree(-8.6, 4, 1.1), tree(11, 6, 1.2)) },
	festival = { sky = { 70, 52, 110 }, view = { 20, 7 }, parts = group(ground(NIGHTGRASS), stars(18, 0.3), campfire(0, 0),
		person(-3.4, 0, RED), person(-6.2, 0.8, { 240, 180, 70 }, SKIN2), person(3.4, 0, { 92, 150, 232 }, SKIN2), person(6.2, 0.8, { 120, 190, 100 }), {
		{ "box", { 0.4, 6, 0.4 }, { -9, 3, 1 }, WOOD, "Wood" }, { "box", { 0.4, 6, 0.4 }, { 9, 3, 1 }, WOOD, "Wood" }, { "box", { 18, 0.12, 0.12 }, { 0, 5.8, 1 }, WHITE, "Fabric" },
		{ "box", { 1, 1, 0.2 }, { -6, 5.2, 0.9 }, RED, "Fabric", { 0, 0, 45 } }, { "box", { 1, 1, 0.2 }, { -2, 5.2, 0.9 }, GLOW, "Fabric", { 0, 0, 45 } },
		{ "box", { 1, 1, 0.2 }, { 2, 5.2, 0.9 }, CYAN, "Fabric", { 0, 0, 45 } }, { "box", { 1, 1, 0.2 }, { 6, 5.2, 0.9 }, LEAF, "Fabric", { 0, 0, 45 } } }) },
	stargazer = { sky = SKY_NIGHT, view = { 18, 7 }, parts = group(ground({ 52, 74, 88 }), stars(34, 0.7), {
		{ "ball", { 7, 4, 5 }, { -2, 0.6, 1 }, STONE, "Slate" }, { "ball", { 3, 3, 3 }, { 7, 6, 12 }, { 236, 232, 206 }, "Neon" } },
		at(-2, 2.5, 0.4, person(0, 0, { 240, 180, 70 }, SKIN, 0.9)), { { "box", { 3, 3.6, 0.7 }, { 3.4, 1.8, 0 }, STONE, "Slate", { 6, 14, 0 } },
		{ "ball", { 0.4, 0.4, 0.4 }, { 2.7, 2.6, -0.6 }, GLOW, "Neon" }, { "ball", { 0.4, 0.4, 0.4 }, { 3.5, 1.8, -0.6 }, GLOW, "Neon" }, { "ball", { 0.4, 0.4, 0.4 }, { 4.1, 2.8, -0.6 }, GLOW, "Neon" } }) },
	quarrel = { sky = SKY_DUSK, view = { 18, 8.4 }, parts = group(ground({ 178, 140, 88 }), person(-3, 0, RED, SKIN, 1.3), person(3, 0, { 84, 120, 210 }, SKIN2, 1.3), {
		{ "box", { 0.35, 7, 0.35 }, { -1.5, 3.4, -0.8 }, WOOD, "Wood", { 0, 0, -20 } }, { "box", { 0.35, 7, 0.35 }, { 1.5, 3.4, -0.8 }, WOOD, "Wood", { 0, 0, 20 } },
		{ "box", { 0.8, 1.2, 0.3 }, { -0.3, 6.7, -0.8 }, STONE, "Slate", { 0, 0, 25 } }, { "box", { 0.8, 1.2, 0.3 }, { 0.3, 6.7, -0.4 }, STONE, "Slate", { 0, 0, -25 } } },
		person(-6.4, 1.6, { 170, 80, 70 }), person(-8.4, 2.4, { 170, 80, 70 }, SKIN2), person(6.4, 1.6, { 84, 104, 160 }), person(8.4, 2.4, { 84, 104, 160 }, SKIN2)) },
	beast = { sky = { 170, 204, 224 }, view = { 21, 10 }, parts = group(ground({ 150, 176, 120 }), {
		{ "ball", { 10, 7.4, 6 }, { 2, 5, 1 }, { 128, 84, 58 }, "Fabric" }, { "ball", { 5, 5, 5 }, { -3.4, 6, 0 }, { 142, 96, 66 }, "Fabric" },
		{ "cyl", { 4, 1.7 }, { -1, 1.7, -0.6 }, { 104, 68, 48 }, "Fabric" }, { "cyl", { 4, 1.7 }, { 5, 1.7, -0.6 }, { 104, 68, 48 }, "Fabric" }, { "cyl", { 4, 1.7 }, { 1, 1.7, 2.4 }, { 104, 68, 48 }, "Fabric" }, { "cyl", { 4, 1.7 }, { 6, 1.7, 2.4 }, { 104, 68, 48 }, "Fabric" },
		{ "box", { 1.1, 5, 1.1 }, { -5.4, 3, -0.6 }, { 128, 84, 58 }, "Fabric", { 0, 0, -12 } }, { "box", { 3.4, 0.6, 0.6 }, { -6, 4.2, -2 }, { 246, 238, 214 }, "SmoothPlastic", { 0, 20, -20 } }, { "box", { 3.4, 0.6, 0.6 }, { -6, 4.2, 1.6 }, { 246, 238, 214 }, "SmoothPlastic", { 0, -20, -20 } },
		{ "ball", { 0.5, 0.5, 0.5 }, { -5, 6.8, -1.8 }, { 24, 22, 26 }, "SmoothPlastic" } }, person(-9.4, -1), person(-11.2, 0, { 226, 214, 186 }, SKIN2)) },
	longnight = { sky = { 22, 26, 52 }, view = { 18, 7 }, parts = group(ground({ 196, 208, 226 }), stars(16, 0.1), campfire(0, -0.6), at(6.4, 0, 2, Shapes.TECHS.fire),
		person(-2.8, 0.2), person(-4.4, 0.6, { 96, 104, 140 }, SKIN2), person(-3.6, 1.8, { 150, 92, 100 }), {
		{ "ball", { 0.4, 0.4, 0.4 }, { -7, 5, -1 }, WHITE, "SmoothPlastic" }, { "ball", { 0.4, 0.4, 0.4 }, { 2.6, 6, -1 }, WHITE, "SmoothPlastic" }, { "ball", { 0.4, 0.4, 0.4 }, { -1.6, 4.6, -1 }, WHITE, "SmoothPlastic" }, { "ball", { 0.4, 0.4, 0.4 }, { 8, 4.6, -3 }, WHITE, "SmoothPlastic" } }) },
	children = { sky = SKY_DAY, view = { 18, 7 }, parts = group(ground(GRASS), person(-3, 0, { 240, 180, 70 }, SKIN, 0.8), person(0, -0.6, RED, SKIN2, 0.7), person(3, 0, { 92, 150, 232 }, SKIN, 0.8), {
		{ "ball", { 1.4, 1.4, 1.4 }, { 1.4, 3.6, -1 }, { 255, 130, 90 }, "SmoothPlastic" } }, tree(-7.6, 3, 1.1), at(8, 0, 3, Shapes.TECHS.farming)) },
	meteorite = { sky = SKY_DUSK, view = { 18, 7 }, parts = group(ground({ 128, 104, 70 }), { { "cyl", { 0.4, 9 }, { 0, 0.1, 0 }, { 60, 48, 46 }, "Basalt" },
		{ "ball", { 4.6, 4.2, 4.6 }, { 0, 1.8, 0 }, { 74, 60, 70 }, "Slate" }, { "ball", { 1.2, 1.2, 1.2 }, { -1, 2.4, -1.8 }, { 255, 130, 60 }, "Neon" }, { "ball", { 0.8, 0.8, 0.8 }, { 1.2, 1.6, -1.9 }, { 255, 130, 60 }, "Neon" } },
		at(0, 3, 0, crystal(0, 0, 0.8, { 190, 140, 255 })), person(6, 0), person(-6, 0.4, { 226, 214, 186 }, SKIN2), person(-7.8, 1, RED, SKIN)) },
	signal = { sky = SKY_NIGHT, view = { 20, 9.6 }, parts = group(ground({ 46, 64, 80 }), stars(26, 0.5), {
		{ "ball", { 7, 1.8, 7 }, { 2, 7.4, 4 }, METAL, "Metal" }, { "ball", { 3.4, 2.8, 3.4 }, { 2, 8.4, 4 }, CYAN, "Neon" }, { "ball", { 0.7, 0.7, 0.7 }, { -0.4, 7, 0.9 }, { 150, 255, 140 }, "Neon" }, { "ball", { 0.7, 0.7, 0.7 }, { 2, 6.9, 0.5 }, { 150, 255, 140 }, "Neon" }, { "ball", { 0.7, 0.7, 0.7 }, { 4.4, 7, 0.9 }, { 150, 255, 140 }, "Neon" } },
		campfire(-5, 0), person(-7.4, 0.2), person(-2.8, 0.4, { 226, 214, 186 }, SKIN2)) },

	-- 결말
	golden = { sky = { 74, 56, 116 }, view = { 26, 20 }, parts = group(globe({ 118, 184, 92 }, { 152, 210, 112 }), stars(30, 0.2),
		at(0, 11.4, 0, { { "box", { 4, 1, 4 }, { 0, 0.5, 0 }, STONE, "Marble" }, { "cyl", { 4, 1.6 }, { 0, 3, 0 }, WHITE, "Marble" }, { "box", { 3, 0.5, 3 }, { 0, 5.2, 0 }, GLOW, "Metal" }, { "ball", { 2.4, 2.4, 2.4 }, { 0, 6.8, 0 }, GLOW, "Neon" } }),
		{ { "cyl", { 0.3, 21 }, { 0, 6, 0 }, GLOW, "Neon", { 16, 0, 14 }, 0.4 } }) },
	survival = { sky = { 40, 60, 110 }, view = { 26, 17 }, parts = group(globe({ 106, 170, 84 }, { 140, 200, 104 }), stars(26, 0.6),
		at(-2.4, 11.2, 0, { { "box", { 2, 2, 2 }, { 0, 1, 0 }, WHITE, "SmoothPlastic" }, { "wedge", { 2.6, 1.2, 1.3 }, { 0, 2.6, -0.65 }, RED, "Brick" }, { "wedge", { 2.6, 1.2, 1.3 }, { 0, 2.6, 0.65 }, RED, "Brick", { 0, 180, 0 } } }), at(0.8, 11.7, 0, person(0, 0, FUR, SKIN, 0.8)), at(3, 10.8, 0, tree(0, 0, 0.6))) },
	multi_win = { sky = { 36, 34, 78 }, view = { 28, 20 }, parts = group(globe({ 106, 170, 84 }, { 140, 200, 104 }), stars(26, 0.4),
		{ { "box", { 0.3, 5, 0.3 }, { 0, 14, 0 }, WHITE, "Metal" }, { "box", { 3, 1.8, 0.2 }, { 1.6, 15.6, 0 }, GLOW, "SmoothPlastic" }, { "ball", { 4, 4, 4 }, { -11, 11, 6 }, { 96, 88, 92 }, "Slate" }, { "ball", { 3, 3, 3 }, { 12, 4, 6 }, { 96, 88, 92 }, "Slate" } }) },
	destroyed = { sky = { 74, 28, 34 }, view = { 26, 16 }, parts = group({ { "ball", { 11, 11, 11 }, { -1, 6, 0 }, { 92, 52, 44 }, "Basalt" }, { "ball", { 6, 5, 3 }, { 1.4, 6.6, -4.2 }, { 255, 120, 50 }, "Neon" }, { "ball", { 3.4, 3, 2 }, { 2, 6.8, -5.4 }, { 255, 214, 120 }, "Neon" },
		{ "box", { 2.6, 2.2, 2 }, { 8, 10, -1 }, { 92, 52, 44 }, "Basalt", { 20, 30, 40 } }, { "box", { 1.6, 1.8, 1.4 }, { 9.4, 5, 0 }, { 92, 52, 44 }, "Basalt", { 50, 10, 20 } }, { "box", { 1.4, 1.2, 1.4 }, { 6.6, 13, 0 }, { 255, 120, 50 }, "Neon", { 10, 40, 60 } }, { "box", { 1.4, 1.2, 1.4 }, { -9, 12, 0 }, { 92, 52, 44 }, "Basalt", { 30, 40, 10 } } }, stars(16, 0.8)) },
	extinction = { sky = { 46, 48, 58 }, view = { 26, 16 }, parts = group(globe({ 112, 112, 116 }, { 134, 134, 138 }), stars(16, 0.9),
		at(-1.6, 11.6, 0, { { "cyl", { 2.6, 0.8 }, { 0, 1.2, 0 }, { 170, 168, 160 }, "Marble", { 0, 0, 8 } }, { "cyl", { 1.4, 0.8 }, { 1.8, 0.6, 0 }, { 170, 168, 160 }, "Marble" }, { "cyl", { 2, 0.8 }, { 4, -0.6, -0.4 }, { 170, 168, 160 }, "Marble", { 0, 0, 80 } } })) },
	unknown = { sky = { 30, 34, 46 }, view = { 26, 16 }, parts = group({ { "ball", { 12, 12, 12 }, { 0, 7, 0 }, { 48, 54, 70 }, "SmoothPlastic" } }) },
	-- 대기실 간판
	title = { sky = { 24, 26, 58 }, view = { 34, 13 }, parts = group(stars(40, 0.35), at(0, -1, 0, globe({ 106, 170, 84 }, { 140, 200, 104 })), { { "cyl", { 0.3, 20 }, { 0, 5, 0 }, GLOW, "Neon", { 14, 0, 16 }, 0.3 },
		{ "ball", { 4.4, 4.4, 4.4 }, { -13, 8, 4 }, { 172, 84, 58 }, "Basalt" }, { "ball", { 5, 5, 5 }, { 13, 4, 4 }, { 176, 212, 236 }, "Ice" } }) },
}

---------------------------------------------------------------------
-- 카드 그림: 배경 없이 물건만. 크기는 알아서 맞춘다
---------------------------------------------------------------------
local CARDS = {
	harvest = Shapes.TECHS.farming,
	division = group(person(-2.2, 0, RED), person(0, -0.6, { 92, 150, 232 }, SKIN2), person(2.2, 0, { 120, 190, 100 })),
	fertility = group(person(-1.7, 0, { 150, 92, 100 }), person(1.7, 0, { 96, 104, 140 }, SKIN2), person(0, -1, { 240, 180, 70 }, SKIN, 0.6)),
	genius = group(person(0, 0, { 240, 180, 70 }), { { "ball", { 2, 2, 2 }, { 0, 5.4, 0 }, GLOW, "Neon" }, { "cyl", { 0.6, 1 }, { 0, 4.3, 0 }, METAL, "Metal" } }),
	curiosity = Shapes.TECHS.writing,
	wall = { { "box", { 9, 4, 2 }, { 0, 2, 0 }, STONE, "Cobblestone" }, { "box", { 1.8, 1.4, 2 }, { -3.6, 4.7, 0 }, STONE, "Cobblestone" }, { "box", { 1.8, 1.4, 2 }, { 0, 4.7, 0 }, STONE, "Cobblestone" }, { "box", { 1.8, 1.4, 2 }, { 3.6, 4.7, 0 }, STONE, "Cobblestone" }, { "box", { 2, 2.6, 0.3 }, { 0, 1.3, -1.1 }, DARKWOOD, "Wood" } },
	prophet = { { "cyl", { 1.2, 3.4 }, { 0, 0.6, 0 }, { 214, 176, 90 }, "Metal" }, { "ball", { 4, 4, 4 }, { 0, 3, 0 }, { 160, 124, 240 }, "SmoothPlastic" }, { "ball", { 1.4, 1.4, 1.4 }, { -0.7, 3.8, -1.4 }, { 232, 220, 255 }, "Neon" } },
	gambler = { { "box", { 3.4, 3.4, 3.4 }, { -1.6, 1.7, 0 }, WHITE, "SmoothPlastic", { 0, 24, 0 } }, { "ball", { 0.8, 0.8, 0.8 }, { -0.9, 1.7, -1.6 }, RED, "SmoothPlastic" }, { "box", { 2.8, 2.8, 2.8 }, { 2.4, 1.4, 0.6 }, RED, "SmoothPlastic", { 0, -30, 0 } }, { "ball", { 0.6, 0.6, 0.6 }, { 1.4, 1.9, -0.8 }, WHITE, "SmoothPlastic" }, { "ball", { 0.6, 0.6, 0.6 }, { 2, 0.9, -1.1 }, WHITE, "SmoothPlastic" } },
	forest = group(tree(0, 0, 1), tree(-3.4, 1.4, 0.8), tree(3.4, 1.2, 0.85)),
	artisan = Shapes.TECHS.bronze,
	stardust = group(crystal(0, 0, 1.4, { 190, 140, 255 }), crystal(-2.6, 0.4, 1, CYAN), crystal(2.8, -0.4, 0.9, GLOW)),
	explorer = group(person(-1, 0), { { "box", { 0.3, 5.6, 0.3 }, { 0.6, 2.8, -0.4 }, WOOD, "Wood" }, { "box", { 2.2, 1.4, 0.2 }, { 1.8, 4.9, -0.4 }, RED, "Fabric" }, { "ball", { 4, 1.4, 3 }, { 0, 0, 0 }, STONE, "Slate" } }),
	peace = group(campfire(0, -0.6), person(-2.6, 0, { 120, 190, 100 }), person(2.6, 0, { 240, 180, 70 }, SKIN2)),
	shelter = { { "ball", { 9, 6, 7 }, { 0, 0.6, 1 }, LEAF, "Grass" }, { "box", { 2.6, 2.8, 1 }, { 0, 1.2, -2.6 }, DARKWOOD, "Wood" }, { "box", { 3.6, 0.6, 1.4 }, { 0, 2.8, -2.6 }, STONE, "Slate" }, { "ball", { 0.6, 0.6, 0.6 }, { 1.7, 2, -3 }, GLOW, "Neon" } },
	mobilize = Shapes.TECHS.steel,
}

---------------------------------------------------------------------
-- 그리기
---------------------------------------------------------------------
local FOV = 30

local OBJECTS = {
	tech = Shapes.TECHS,
	site = Shapes.SITES,
	card = CARDS,
	planet = {
		arkea = globe({ 106, 170, 84 }, { 152, 210, 112 }),
		volkan = group(globe({ 140, 72, 52 }, { 96, 50, 42 }), { { "ball", { 1.8, 1.8, 1.8 }, { 0.4, 6.4, -5.6 }, { 255, 120, 50 }, "Neon" } }),
		glacia = globe({ 170, 205, 230 }, { 226, 242, 252 }),
	},
}

-- 파트들을 모두 감싸는 상자의 가운데와 반지름
local function bounds(parts)
	local lo, hi
	for _, p in ipairs(parts) do
		local r = p.Size.Magnitude / 2 * 0.75
		local c = p.Position
		lo = lo and Vector3.new(math.min(lo.X, c.X - r), math.min(lo.Y, c.Y - r), math.min(lo.Z, c.Z - r)) or c - Vector3.new(r, r, r)
		hi = hi and Vector3.new(math.max(hi.X, c.X + r), math.max(hi.Y, c.Y + r), math.max(hi.Z, c.Z + r)) or c + Vector3.new(r, r, r)
	end
	return (lo + hi) / 2, (hi - lo).Magnitude / 2
end

local function newViewport(list)
	local v = Instance.new("ViewportFrame")
	v.BorderSizePixel = 0
	v.Ambient = Color3.fromRGB(150, 150, 165)
	v.LightColor = Color3.fromRGB(255, 246, 228)
	v.LightDirection = Vector3.new(-0.6, -1, 0.8)
	local model = Instance.new("Model")
	local parts = Shapes.make(list, CFrame.new(), model)
	model.Parent = v
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = v
	v.CurrentCamera = camera
	return v, camera, parts
end

local cache = {} -- [열쇠] = ViewportFrame. 화면을 다시 그릴 때마다 새로 만들지 않는다

local function place(key, build, parent, props)
	local v = cache[key]
	if not v then
		v = build()
		v.Name = "Art_" .. key
		cache[key] = v
	end
	for k, value in pairs(props or {}) do v[k] = value end
	v.Parent = parent
	return v
end

-- 물건 하나. kind: tech(기술 건물) / site(탐험지) / card(증강 카드) / planet(행성). tag는 같은 그림을 두 곳에 그릴 때 구분하는 이름
function Art.object(parent, kind, id, props, tag)
	return place(kind .. "_" .. id .. (tag or ""), function()
		local list = OBJECTS[kind][id]
		local v, camera, parts = newViewport(list)
		v.BackgroundTransparency = 1
		local center, radius = bounds(parts)
		local dist = radius / math.sin(math.rad(FOV / 2)) * 0.8
		camera.CFrame = CFrame.lookAt(center + Vector3.new(-0.5, 0.45, -1).Unit * dist, center)
		return v
	end, parent, props)
end

-- 하늘탑: 지금까지 올린 단계만 또렷하게, 남은 단계는 흐리게
function Art.wonder(parent, stage, props)
	return place("wonder_" .. stage, function()
		local list = {}
		for i, layer in ipairs(Shapes.WONDER) do
			for _, d in ipairs(layer) do
				if i <= stage then
					table.insert(list, d)
				else
					table.insert(list, { d[1], d[2], d[3], { 84, 96, 128 }, "SmoothPlastic", d[6], 0.75 })
				end
			end
		end
		local v, camera = newViewport(list)
		v.BackgroundTransparency = 1
		local center = Vector3.new(0, 20.5, 0)
		camera.CFrame = CFrame.lookAt(center + Vector3.new(-0.5, 0.22, -1).Unit * 84, center)
		return v
	end, parent, props)
end

-- 장면 (사건, 결말, 대기실). aspect는 그림의 가로÷세로, tag는 같은 장면을 두 곳에 그릴 때 구분하는 이름
function Art.scene(parent, id, aspect, props, tag)
	return place("scene_" .. id .. (tag or ""), function()
		local scene = Art.SCENES[id]
		local v, camera = newViewport(scene.parts)
		v.BackgroundColor3 = Color3.fromRGB(scene.sky[1], scene.sky[2], scene.sky[3])
		local w, h = scene.view[1], scene.view[2]
		local tan = math.tan(math.rad(FOV / 2))
		local dist = math.max(h / 2 / tan, w / 2 / tan / aspect)
		local center = Vector3.new(0, h / 2, 0)
		camera.CFrame = CFrame.lookAt(center + Vector3.new(-0.06, 0.09, -1).Unit * dist, center)
		return v
	end, parent, props)
end

-- frame을 지우기 전에 부른다: 안에 있던 그림은 버리지 않고 떼어 둔다
function Art.release(frame)
	for _, v in pairs(cache) do
		if v.Parent and v:IsDescendantOf(frame) then v.Parent = nil end
	end
end

return Art
