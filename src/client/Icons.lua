-- 아이콘: 이미지 파일 없이 네모·동그라미·세모를 겹쳐 직접 그린다
-- 한 줄이 도형 하나: { 종류, x, y, 너비, 높이, 색, 회전(도), 둥글기(%) }
--   좌표는 0~100 칸짜리 정사각형 기준, x·y는 도형의 가운데
--   종류 r 네모, c 동그라미, o 고리(둥글기 자리에 선 두께), t 위를 보는 세모(x·y는 밑변 가운데, 너비는 밑변)

local Icons = {}

local INK = { 32, 38, 52 }
local WHITE = { 244, 246, 250 }
local GOLD = { 255, 205, 96 }
local ORANGE = { 255, 140, 62 }
local RED = { 232, 82, 78 }
local GREEN = { 104, 190, 96 }
local DARKGREEN = { 62, 140, 74 }
local BROWN = { 156, 104, 62 }
local DARKBROWN = { 112, 72, 44 }
local CREAM = { 232, 200, 150 }
local GRAY = { 156, 162, 174 }
local LIGHT = { 204, 210, 220 }
local DARK = { 96, 102, 116 }
local CYAN = { 92, 214, 255 }
local PALECYAN = { 200, 244, 255 }
local PURPLE = { 160, 124, 240 }

local function rays(color, inner, len, width)
	local list = {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local d = inner + len / 2
		table.insert(list, { "r", 50 + math.cos(a) * d, 50 + math.sin(a) * d, len, width, color, i * 45, 50 })
	end
	return list
end

local function join(...)
	local out = {}
	for _, list in ipairs({ ... }) do
		for _, shape in ipairs(list) do table.insert(out, shape) end
	end
	return out
end

Icons.DATA = {
	-- 자원
	food = {
		{ "r", 56, 24, 6, 30, DARKBROWN, 20, 50 },
		{ "r", 72, 20, 30, 14, GREEN, -20, 50 },
		{ "c", 34, 62, 48, 48, RED },
		{ "c", 66, 64, 48, 48, { 208, 58, 66 } },
		{ "c", 26, 52, 12, 12, { 255, 178, 170 } },
	},
	wood = {
		{ "r", 48, 68, 76, 30, BROWN, 0, 50 },
		{ "c", 78, 68, 30, 30, CREAM },
		{ "c", 78, 68, 14, 14, BROWN },
		{ "r", 48, 36, 70, 30, { 176, 120, 74 }, 0, 50 },
		{ "c", 76, 36, 30, 30, CREAM },
		{ "c", 76, 36, 14, 14, BROWN },
	},
	stone = {
		{ "r", 38, 62, 56, 46, GRAY, -8, 30 },
		{ "r", 68, 68, 44, 36, DARK, 10, 34 },
		{ "r", 34, 50, 28, 10, LIGHT, -8, 50 },
	},
	metal = {
		{ "r", 30, 72, 42, 26, { 200, 136, 72 }, 0, 18 },
		{ "r", 72, 72, 42, 26, { 200, 136, 72 }, 0, 18 },
		{ "r", 51, 42, 42, 26, { 238, 178, 104 }, 0, 18 },
		{ "r", 30, 64, 32, 6, { 246, 200, 140 }, 0, 50 },
		{ "r", 72, 64, 32, 6, { 246, 200, 140 }, 0, 50 },
		{ "r", 51, 34, 32, 6, { 255, 226, 176 }, 0, 50 },
	},
	energy = {
		{ "r", 50, 50, 54, 54, CYAN, 45, 12 },
		{ "r", 42, 42, 26, 26, PALECYAN, 45, 10 },
		{ "c", 88, 20, 10, 10, PALECYAN },
		{ "c", 14, 80, 8, 8, PALECYAN },
	},
	-- 상태
	ap = {
		{ "r", 56, 32, 20, 50, GOLD, 24, 12 },
		{ "r", 50, 50, 46, 16, GOLD, -14, 20 },
		{ "r", 44, 68, 20, 50, GOLD, 24, 12 },
	},
	people = {
		{ "c", 70, 34, 26, 26, GRAY },
		{ "r", 70, 72, 40, 44, GRAY, 0, 45 },
		{ "c", 40, 32, 32, 32, CREAM },
		{ "r", 40, 76, 50, 50, { 92, 150, 232 }, 0, 42 },
	},
	unrest = {
		{ "c", 50, 50, 86, 86, ORANGE },
		{ "c", 34, 50, 12, 12, INK },
		{ "c", 66, 50, 12, 12, INK },
		{ "r", 33, 37, 24, 7, INK, 24, 50 },
		{ "r", 67, 37, 24, 7, INK, -24, 50 },
		{ "r", 50, 70, 32, 8, INK, 0, 50 },
	},
	calm = {
		{ "c", 50, 50, 86, 86, GREEN },
		{ "c", 34, 42, 12, 12, INK },
		{ "c", 66, 42, 12, 12, INK },
		{ "r", 50, 68, 28, 8, INK, 0, 50 },
		{ "r", 34, 64, 14, 8, INK, 36, 50 },
		{ "r", 66, 64, 14, 8, INK, -36, 50 },
	},
	sun = join(rays(GOLD, 32, 16, 9), { { "c", 50, 50, 52, 52, GOLD }, { "c", 42, 42, 16, 16, { 255, 238, 180 } } }),
	moon = {
		{ "c", 50, 50, 78, 78, { 226, 230, 246 } },
		{ "c", 36, 40, 20, 20, { 188, 194, 220 } },
		{ "c", 64, 58, 26, 26, { 188, 194, 220 } },
		{ "c", 42, 72, 12, 12, { 188, 194, 220 } },
	},
	advice = {
		{ "c", 50, 40, 60, 60, GOLD },
		{ "r", 50, 70, 30, 14, GOLD, 0, 20 },
		{ "r", 50, 82, 30, 8, GRAY, 0, 50 },
		{ "r", 50, 92, 20, 7, GRAY, 0, 50 },
		{ "c", 40, 32, 16, 16, { 255, 242, 200 } },
	},
	star = {
		{ "t", 50, 62, 84, 0, GOLD },
		{ "t", 50, 38, 84, 0, GOLD, 180 },
	},
	check = {
		{ "c", 50, 50, 88, 88, GREEN },
		{ "r", 37, 58, 30, 11, WHITE, 45, 40 },
		{ "r", 60, 49, 48, 11, WHITE, -50, 40 },
	},
	box = { -- 아직 안 한 일
		{ "r", 50, 50, 84, 84, { 150, 160, 196 }, 0, 20 },
		{ "r", 50, 50, 62, 62, { 26, 30, 50 }, 0, 14 },
	},
	boxcheck = { -- 끝낸 일
		{ "r", 50, 50, 84, 84, { 66, 160, 104 }, 0, 20 },
		{ "r", 36, 58, 13, 32, { 255, 255, 255 }, -45, 30 },
		{ "r", 58, 48, 13, 56, { 255, 255, 255 }, 40, 30 },
	},
	lock = {
		{ "o", 50, 38, 36, 40, LIGHT, 0, 9 },
		{ "r", 50, 66, 64, 48, GRAY, 0, 16 },
		{ "c", 50, 62, 13, 13, INK },
		{ "r", 50, 73, 7, 16, INK, 0, 40 },
	},
	-- 탭
	gather = {
		{ "r", 48, 56, 10, 78, BROWN, 45, 40 },
		{ "r", 66, 34, 66, 14, LIGHT, 45, 50 },
		{ "r", 66, 34, 24, 20, GRAY, 45, 20 },
	},
	jobs = {
		{ "r", 50, 34, 60, 34, GOLD, 0, 50 },
		{ "r", 50, 44, 82, 11, { 232, 170, 60 }, 0, 50 },
		{ "r", 50, 32, 10, 34, { 255, 228, 150 }, 0, 40 },
		{ "c", 50, 60, 36, 36, CREAM },
		{ "r", 50, 92, 62, 26, { 92, 150, 232 }, 0, 45 },
		{ "r", 50, 44, 82, 11, { 232, 170, 60 }, 0, 50 },
	},
	research = {
		{ "r", 50, 24, 22, 34, PALECYAN, 0, 10 },
		{ "r", 50, 10, 34, 9, LIGHT, 0, 50 },
		{ "c", 50, 64, 64, 64, PALECYAN },
		{ "r", 50, 76, 50, 28, PURPLE, 0, 46 },
		{ "r", 50, 66, 57, 12, PURPLE, 0, 30 },
		{ "c", 42, 60, 9, 9, WHITE },
		{ "c", 58, 68, 7, 7, WHITE },
	},
	explore = {
		{ "c", 50, 50, 88, 88, { 214, 176, 100 } },
		{ "c", 50, 50, 68, 68, WHITE },
		{ "t", 50, 50, 22, 0, RED },
		{ "r", 50, 38, 9, 26, RED, 0, 40 },
		{ "r", 50, 62, 9, 26, DARK, 0, 40 },
		{ "c", 50, 50, 14, 14, INK },
	},
	planets = {
		{ "c", 50, 50, 62, 62, GREEN },
		{ "r", 42, 40, 26, 12, { 152, 220, 130 }, -14, 50 },
		{ "r", 58, 62, 22, 10, DARKGREEN, -14, 50 },
		{ "r", 50, 52, 104, 8, GOLD, -18, 50 },
	},
	-- 재난
	drought = join(rays(RED, 32, 16, 9), {
		{ "c", 50, 50, 54, 54, ORANGE },
		{ "r", 46, 42, 6, 22, { 150, 60, 30 }, 24, 40 },
		{ "r", 48, 58, 6, 18, { 150, 60, 30 }, -28, 40 },
	}),
	plague = join(rays(DARKGREEN, 28, 18, 10), {
		{ "c", 50, 50, 60, 60, { 142, 190, 70 } },
		{ "c", 40, 42, 16, 16, DARKGREEN },
		{ "c", 62, 54, 12, 12, DARKGREEN },
		{ "c", 44, 64, 9, 9, DARKGREEN },
	}),
	earthquake = {
		{ "r", 24, 62, 40, 52, BROWN, -7, 10 },
		{ "r", 76, 68, 40, 52, BROWN, 7, 10 },
		{ "r", 23, 39, 42, 10, GREEN, -7, 40 },
		{ "r", 78, 45, 42, 10, GREEN, 7, 40 },
		{ "r", 54, 26, 8, 28, GOLD, 26, 30 },
		{ "r", 48, 48, 8, 28, GOLD, -26, 30 },
		{ "r", 53, 70, 8, 28, GOLD, 26, 30 },
	},
	alien = {
		{ "t", 50, 94, 74, 0, { 120, 226, 130 } },
		{ "c", 50, 34, 42, 42, PALECYAN },
		{ "c", 50, 34, 18, 20, GREEN },
		{ "r", 50, 48, 92, 22, GRAY, 0, 50 },
		{ "c", 24, 48, 9, 9, GOLD },
		{ "c", 50, 50, 9, 9, GOLD },
		{ "c", 76, 48, 9, 9, GOLD },
	},
	asteroid = {
		{ "r", 66, 30, 66, 20, ORANGE, -45, 50 },
		{ "r", 74, 44, 44, 12, GOLD, -45, 50 },
		{ "r", 54, 22, 44, 12, GOLD, -45, 50 },
		{ "c", 34, 66, 54, 54, { 130, 102, 96 } },
		{ "c", 26, 58, 14, 14, { 96, 74, 72 } },
		{ "c", 44, 74, 11, 11, { 96, 74, 72 } },
	},
	-- 행동
	rocket = {
		{ "t", 50, 92, 26, 0, ORANGE, 180 },
		{ "t", 50, 74, 66, 0, RED },
		{ "r", 50, 46, 30, 62, WHITE, 0, 46 },
		{ "t", 50, 26, 26, 0, RED },
		{ "c", 50, 46, 15, 15, CYAN },
	},
	gift = {
		{ "r", 50, 64, 72, 48, { 92, 150, 232 }, 0, 8 },
		{ "r", 50, 38, 84, 18, { 120, 176, 250 }, 0, 14 },
		{ "r", 50, 58, 13, 60, GOLD, 0, 0 },
		{ "o", 37, 20, 18, 14, GOLD, 24, 8 },
		{ "o", 63, 20, 18, 14, GOLD, -24, 8 },
	},
	radio = {
		{ "r", 36, 62, 8, 60, LIGHT, 16, 20 },
		{ "r", 64, 62, 8, 60, LIGHT, -16, 20 },
		{ "r", 50, 66, 30, 7, LIGHT, 0, 20 },
		{ "c", 50, 28, 20, 20, RED },
		{ "o", 50, 28, 40, 40, RED, 0, 5 },
	},
	speaker = {
		{ "r", 22, 50, 22, 30, LIGHT, 0, 12 },
		{ "r", 34, 50, 14, 42, LIGHT, 0, 12 },
		{ "r", 46, 50, 14, 68, LIGHT, 0, 20 },
		{ "r", 68, 50, 7, 28, LIGHT, 0, 50 },
		{ "r", 84, 50, 7, 50, LIGHT, 0, 50 },
	},
	siren = {
		{ "c", 50, 46, 56, 56, RED },
		{ "r", 50, 60, 56, 30, RED, 0, 8 },
		{ "r", 38, 44, 9, 26, { 255, 176, 164 }, 0, 50 },
		{ "r", 50, 82, 78, 17, LIGHT, 0, 24 },
	},
	fly = {
		{ "r", 50, 82, 70, 20, WHITE, 0, 50 },
		{ "c", 38, 74, 28, 28, WHITE },
		{ "c", 60, 72, 34, 34, WHITE },
		{ "r", 50, 44, 18, 36, GOLD, 0, 10 },
		{ "t", 50, 34, 56, 0, GOLD },
	},
	tower = {
		{ "r", 50, 90, 72, 13, GRAY, 0, 10 },
		{ "r", 50, 62, 34, 46, LIGHT, 0, 4 },
		{ "r", 50, 38, 54, 9, GRAY, 0, 20 },
		{ "c", 50, 19, 30, 30, GOLD },
	},
}

local function color3(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- 세모: 정사각형의 절반을 투명하게 지우고 45도 돌린다
local HALF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.51, 1),
	NumberSequenceKeypoint.new(1, 1),
})

-- parent 안에 size 픽셀짜리 아이콘을 그린다. props로 위치 등을 바꿀 수 있다.
function Icons.draw(parent, name, size, props)
	local holder = Instance.new("Frame")
	holder.Name = "Icon_" .. name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(0, size, 0, size)
	for k, v in pairs(props or {}) do holder[k] = v end
	local k = size / 100
	for i, s in ipairs(Icons.DATA[name] or {}) do
		local kind, x, y, w, h, color, rot, round = s[1], s[2], s[3], s[4], s[5], s[6], s[7] or 0, s[8] or 0
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.new(0, x * k, 0, y * k)
		f.Size = UDim2.new(0, w * k, 0, h * k)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color3(color)
		f.Rotation = rot
		f.ZIndex = i
		if kind == "t" then
			local side = w * k / math.sqrt(2)
			f.Size = UDim2.new(0, side, 0, side)
			f.Rotation = rot + 45
			local g = Instance.new("UIGradient")
			g.Rotation = 45
			g.Transparency = HALF
			g.Parent = f
		else
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new((kind == "r") and round / 100 or 0.5, 0)
			c.Parent = f
			if kind == "o" then
				f.BackgroundTransparency = 1
				local stroke = Instance.new("UIStroke")
				stroke.Color = color3(color)
				stroke.Thickness = math.max(1, round * k)
				stroke.Parent = f
			end
		end
		f.Parent = holder
	end
	holder.Parent = parent
	return holder
end

return Icons
