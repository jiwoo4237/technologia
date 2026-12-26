-- 건물, 탐험지, 하늘탑, 장식의 모양 데이터
-- 한 줄이 파트 하나: { 모양, 크기, 위치, 색, 재질, 회전(도), 투명도 }
--   모양 box/wedge/ball: 크기 {x, y, z}
--   모양 cyl: 크기 {높이, 지름} (세워진 원기둥)
--   위치 {x, y, z}: 바닥 가운데가 원점, y는 파트 중심 높이. -z가 마을 가운데를 본다.

local Shapes = {}

local WOOD = { 134, 94, 58 }
local DARKWOOD = { 92, 62, 40 }
local THATCH = { 205, 170, 95 }
local STONE = { 150, 148, 142 }
local PALE = { 222, 212, 190 }
local METAL = { 120, 126, 138 }
local DARK = { 58, 62, 72 }
local WHITE = { 236, 240, 245 }
local GLOW = { 255, 205, 110 }
local CYAN = { 90, 220, 255 }
local RED = { 205, 70, 60 }
local GREEN = { 88, 158, 74 }

Shapes.TECHS = {
	-- 원시
	language = { -- 이야기 바위: 그림이 새겨진 돌과 앉을 통나무
		{ "box", { 7, 6, 1.4 }, { 0, 3, 1.5 }, STONE, "Slate", { 6, 0, 0 } },
		{ "box", { 1, 2, 0.3 }, { -1.8, 3.6, 0.7 }, RED, "SmoothPlastic", { 6, 0, 0 } },
		{ "ball", { 1.1, 1.1, 0.4 }, { 0.2, 4.2, 0.6 }, RED, "SmoothPlastic" },
		{ "box", { 1.8, 0.5, 0.3 }, { 1.9, 3, 0.7 }, RED, "SmoothPlastic", { 6, 0, 20 } },
		{ "box", { 5, 1, 1.2 }, { 0, 0.5, -3 }, DARKWOOD, "Wood" },
	},
	fire = { -- 불 지킴이의 움막과 화로
		{ "wedge", { 6, 6, 3.5 }, { 0, 3, -0.2 }, THATCH, "Fabric" },
		{ "wedge", { 6, 6, 3.5 }, { 0, 3, 3.3 }, THATCH, "Fabric", { 0, 180, 0 } },
		{ "cyl", { 1, 3 }, { 0, 0.5, -4.5 }, STONE, "Slate" },
		{ "ball", { 1.8, 1.8, 1.8 }, { 0, 1.8, -4.5 }, GLOW, "Neon" },
	},
	stone_tools = { -- 도구 작업대
		{ "box", { 7, 0.6, 3 }, { 0, 2.6, 0 }, WOOD, "Wood" },
		{ "box", { 0.7, 2.4, 2.6 }, { -2.8, 1.2, 0 }, DARKWOOD, "Wood" },
		{ "box", { 0.7, 2.4, 2.6 }, { 2.8, 1.2, 0 }, DARKWOOD, "Wood" },
		{ "box", { 0.4, 3, 0.4 }, { -1.5, 3.2, 0 }, DARKWOOD, "Wood", { 0, 0, 78 } },
		{ "wedge", { 0.8, 1.2, 1.6 }, { 0.2, 3.4, 0 }, STONE, "Slate", { 0, 90, 0 } },
		{ "ball", { 1.4, 1.2, 1.4 }, { 2, 3.4, 0.2 }, STONE, "Slate" },
	},
	farming = { -- 밭 세 이랑과 허수아비
		{ "box", { 10, 0.5, 8 }, { 0, 0.25, 0 }, { 104, 72, 46 }, "Ground" },
		{ "box", { 9, 1.4, 1 }, { 0, 1.1, -2.6 }, { 214, 184, 78 }, "Grass" },
		{ "box", { 9, 1.4, 1 }, { 0, 1.1, 0 }, GREEN, "Grass" },
		{ "box", { 9, 1.4, 1 }, { 0, 1.1, 2.6 }, { 214, 184, 78 }, "Grass" },
		{ "box", { 0.4, 5, 0.4 }, { 3, 2.5, 1.3 }, DARKWOOD, "Wood" },
		{ "box", { 3, 0.4, 0.4 }, { 3, 3.8, 1.3 }, DARKWOOD, "Wood" },
		{ "ball", { 1.3, 1.3, 1.3 }, { 3, 5.3, 1.3 }, THATCH, "Fabric" },
	},
	-- 고대
	writing = { -- 두루마리 서고
		{ "box", { 8, 5, 6 }, { 0, 2.5, 1 }, PALE, "Sandstone" },
		{ "box", { 9, 0.8, 7.4 }, { 0, 5.4, 1 }, { 170, 92, 66 }, "Brick" },
		{ "box", { 2, 3.4, 0.4 }, { 0, 1.7, -2.1 }, DARKWOOD, "Wood" },
		{ "cyl", { 5, 0.9 }, { -3, 2.5, -2.6 }, WHITE, "Marble" },
		{ "cyl", { 5, 0.9 }, { 3, 2.5, -2.6 }, WHITE, "Marble" },
	},
	bronze = { -- 용광로와 모루
		{ "cyl", { 6, 5.5 }, { 0, 3, 1.5 }, { 150, 86, 60 }, "Brick" },
		{ "cyl", { 4, 2.6 }, { 0, 8, 1.5 }, { 120, 70, 52 }, "Brick" },
		{ "box", { 2, 1.8, 0.8 }, { 0, 1.4, -1.2 }, { 255, 140, 60 }, "Neon" },
		{ "box", { 2.6, 0.8, 1.2 }, { 3.8, 1.8, -2 }, { 176, 122, 62 }, "Metal" },
		{ "box", { 1.2, 1.4, 1 }, { 3.8, 0.7, -2 }, DARK, "Metal" },
	},
	masonry = { -- 돌집
		{ "box", { 8, 6, 7 }, { 0, 3, 0 }, STONE, "Cobblestone" },
		{ "wedge", { 9, 3, 4 }, { 0, 7.5, -2 }, { 110, 82, 72 }, "Slate" },
		{ "wedge", { 9, 3, 4 }, { 0, 7.5, 2 }, { 110, 82, 72 }, "Slate", { 0, 180, 0 } },
		{ "box", { 1.8, 3.4, 0.4 }, { 0, 1.7, -3.6 }, DARKWOOD, "Wood" },
		{ "box", { 1.3, 1.3, 0.3 }, { -2.6, 3.6, -3.6 }, GLOW, "Neon" },
		{ "box", { 1.3, 1.3, 0.3 }, { 2.6, 3.6, -3.6 }, GLOW, "Neon" },
	},
	irrigation = { -- 우물과 물길
		{ "cyl", { 2, 5 }, { 0, 1, 1 }, STONE, "Cobblestone" },
		{ "cyl", { 0.3, 4 }, { 0, 2, 1 }, { 70, 150, 220 }, "Glass" },
		{ "box", { 0.5, 6, 0.5 }, { -2.3, 3, 1 }, WOOD, "Wood" },
		{ "box", { 0.5, 6, 0.5 }, { 2.3, 3, 1 }, WOOD, "Wood" },
		{ "box", { 6, 0.6, 3 }, { 0, 6.2, 1 }, THATCH, "Fabric" },
		{ "box", { 2, 0.4, 6 }, { 0, 0.25, -4 }, { 70, 150, 220 }, "Glass" },
	},
	-- 산업
	medicine = { -- 진료소
		{ "box", { 9, 6, 7 }, { 0, 3, 0 }, WHITE, "SmoothPlastic" },
		{ "box", { 9.6, 0.7, 7.6 }, { 0, 6.3, 0 }, { 120, 170, 160 }, "SmoothPlastic" },
		{ "box", { 2.4, 0.7, 0.3 }, { 0, 4.8, -3.6 }, GREEN, "Neon" },
		{ "box", { 0.7, 2.4, 0.3 }, { 0, 4.8, -3.65 }, GREEN, "Neon" },
		{ "box", { 2, 3, 0.4 }, { 0, 1.5, -3.5 }, METAL, "Metal" },
	},
	steel = { -- 제철소
		{ "box", { 10, 6, 7 }, { 0, 3, 1 }, DARK, "Metal" },
		{ "wedge", { 10, 2.4, 3.5 }, { 0, 7.2, -0.8 }, METAL, "Metal" },
		{ "wedge", { 10, 2.4, 3.5 }, { 0, 7.2, 2.7 }, METAL, "Metal" },
		{ "cyl", { 13, 2 }, { 3.6, 6.5, 3 }, { 150, 86, 60 }, "Brick" },
		{ "box", { 4, 2.4, 0.4 }, { -1.5, 1.6, -2.6 }, { 255, 140, 60 }, "Neon" },
	},
	steam = { -- 증기기관
		{ "cyl", { 8, 4.6 }, { 0, 3.6, 0 }, METAL, "Metal", { 0, 0, 90 } },
		{ "cyl", { 5, 1.3 }, { -2.6, 7.6, 0 }, DARK, "Metal" },
		{ "cyl", { 0.8, 5 }, { 1.6, 2.8, -2.8 }, { 176, 122, 62 }, "Metal", { 90, 0, 0 } },
		{ "box", { 9, 1.2, 4 }, { 0, 0.6, 0 }, DARK, "Metal" },
		{ "ball", { 2.4, 2, 2.4 }, { -2.6, 11, 0 }, WHITE, "SmoothPlastic", nil, 0.45 },
		{ "ball", { 3.2, 2.6, 3.2 }, { -2, 13, 0.6 }, WHITE, "SmoothPlastic", nil, 0.65 },
	},
	electricity = { -- 발전 코일
		{ "box", { 6, 1.6, 6 }, { 0, 0.8, 0 }, DARK, "Metal" },
		{ "cyl", { 9, 1.4 }, { 0, 6, 0 }, METAL, "Metal" },
		{ "cyl", { 0.6, 4.4 }, { 0, 4, 0 }, { 200, 130, 70 }, "Metal" },
		{ "cyl", { 0.6, 3.8 }, { 0, 6, 0 }, { 200, 130, 70 }, "Metal" },
		{ "cyl", { 0.6, 3.2 }, { 0, 8, 0 }, { 200, 130, 70 }, "Metal" },
		{ "ball", { 3, 3, 3 }, { 0, 11.4, 0 }, CYAN, "Neon" },
	},
	-- 현대·우주
	radio = { -- 송신탑
		{ "box", { 6, 3.4, 5 }, { 0, 1.7, 0 }, WHITE, "SmoothPlastic" },
		{ "box", { 1.2, 16, 1.2 }, { 0, 11, 0 }, RED, "Metal" },
		{ "box", { 5, 0.4, 0.4 }, { 0, 12, 0 }, WHITE, "Metal" },
		{ "box", { 3.6, 0.4, 0.4 }, { 0, 15, 0 }, WHITE, "Metal" },
		{ "ball", { 1.4, 1.4, 1.4 }, { 0, 19.6, 0 }, { 255, 80, 80 }, "Neon" },
	},
	radar = { -- 접시 안테나
		{ "cyl", { 5, 6 }, { 0, 2.5, 0 }, WHITE, "SmoothPlastic" },
		{ "box", { 1.2, 4, 1.2 }, { 0, 6.6, 0 }, METAL, "Metal" },
		{ "cyl", { 0.8, 9 }, { 0, 9.6, -0.6 }, WHITE, "SmoothPlastic", { -50, 0, 0 } },
		{ "cyl", { 3.4, 0.4 }, { 0, 11, -2 }, DARK, "Metal", { -50, 0, 0 } },
		{ "ball", { 1, 1, 1 }, { 0, 12.1, -3.3 }, CYAN, "Neon" },
	},
	rocket = { -- 발사대의 로켓
		{ "cyl", { 0.8, 10 }, { 0, 0.4, 0 }, DARK, "Concrete" },
		{ "cyl", { 12, 3.6 }, { 0, 8, 0 }, WHITE, "SmoothPlastic" },
		{ "ball", { 3.6, 5, 3.6 }, { 0, 14, 0 }, RED, "SmoothPlastic" },
		{ "wedge", { 0.5, 4, 2.4 }, { 0, 4, -2.8 }, RED, "SmoothPlastic" },
		{ "wedge", { 0.5, 4, 2.4 }, { 0, 4, 2.8 }, RED, "SmoothPlastic", { 0, 180, 0 } },
		{ "ball", { 1.4, 1.4, 1.4 }, { 0, 10.6, -1.4 }, CYAN, "Neon" },
		{ "box", { 1, 14, 1 }, { 4, 7, 0 }, METAL, "Metal" },
		{ "box", { 2.4, 0.5, 0.8 }, { 2.6, 10, 0 }, METAL, "Metal" },
	},
	machinery = { -- 톱니바퀴 공방
		{ "box", { 9, 5, 5 }, { 0, 2.5, 1.5 }, { 128, 88, 66 }, "Brick" },
		{ "box", { 9.6, 0.7, 5.6 }, { 0, 5.3, 1.5 }, DARK, "Metal" },
		{ "cyl", { 0.8, 4.4 }, { -1.8, 3, -1.6 }, { 176, 122, 62 }, "Metal", { 90, 0, 0 } },
		{ "cyl", { 1, 1.4 }, { -1.8, 3, -1.8 }, DARK, "Metal", { 90, 0, 0 } },
		{ "cyl", { 0.8, 2.8 }, { 1.7, 2.2, -1.6 }, METAL, "Metal", { 90, 0, 0 } },
		{ "cyl", { 1, 0.9 }, { 1.7, 2.2, -1.8 }, DARK, "Metal", { 90, 0, 0 } },
		{ "cyl", { 5, 1.4 }, { 3, 7.6, 2.4 }, DARK, "Metal" },
	},
	fertilizer = { -- 비료 탱크와 새싹 온실
		{ "cyl", { 6, 4 }, { -2.8, 3, 1 }, WHITE, "SmoothPlastic" },
		{ "ball", { 4, 2.4, 4 }, { -2.8, 6, 1 }, GREEN, "SmoothPlastic" },
		{ "box", { 1.2, 1.2, 0.4 }, { -2.8, 3.4, -1 }, GREEN, "Neon" },
		{ "box", { 5, 1, 5 }, { 2.4, 0.5, 0 }, { 104, 72, 46 }, "Ground" },
		{ "box", { 4.4, 1.6, 1 }, { 2.4, 1.6, -1.2 }, GREEN, "Grass" },
		{ "box", { 4.4, 1.6, 1 }, { 2.4, 1.6, 1.2 }, GREEN, "Grass" },
		{ "box", { 5, 4, 5 }, { 2.4, 2.4, 0 }, { 190, 230, 240 }, "SmoothPlastic", nil, 0.65 },
	},
	computer = { -- 거대한 화면과 서버 탑
		{ "box", { 9, 1, 6 }, { 0, 0.5, 0 }, DARK, "Metal" },
		{ "box", { 7, 4.6, 0.6 }, { 0, 4.6, 0.6 }, DARK, "Metal" },
		{ "box", { 6.2, 3.8, 0.3 }, { 0, 4.6, 0.2 }, { 60, 140, 220 }, "Neon" },
		{ "box", { 4, 0.4, 0.3 }, { -0.7, 5.6, 0 }, WHITE, "Neon" },
		{ "box", { 2.6, 0.4, 0.3 }, { -1.4, 4.6, 0 }, WHITE, "Neon" },
		{ "box", { 1.6, 7, 3 }, { -4.2, 4, 1.4 }, METAL, "Metal" },
		{ "box", { 1.6, 7, 3 }, { 4.2, 4, 1.4 }, METAL, "Metal" },
		{ "box", { 5, 0.4, 1.6 }, { 0, 1.4, -1.8 }, WHITE, "SmoothPlastic", { -12, 0, 0 } },
	},
	satellite = { -- 받침 위에 뜬 인공위성
		{ "cyl", { 1, 7 }, { 0, 0.5, 0 }, DARK, "Metal" },
		{ "cyl", { 6, 0.8 }, { 0, 4, 0 }, CYAN, "Neon", nil, 0.6 },
		{ "box", { 2.6, 3, 2.6 }, { 0, 9, 0 }, { 230, 190, 90 }, "Metal" },
		{ "box", { 4, 2.4, 0.3 }, { -3.6, 9, 0 }, { 50, 90, 180 }, "SmoothPlastic" },
		{ "box", { 4, 2.4, 0.3 }, { 3.6, 9, 0 }, { 50, 90, 180 }, "SmoothPlastic" },
		{ "cyl", { 0.5, 2.4 }, { 0, 11, -0.6 }, WHITE, "SmoothPlastic", { -40, 0, 0 } },
	},
	-- 미래
	genetics = { -- 나선 모양 유전자 탑
		{ "cyl", { 1, 6 }, { 0, 0.5, 0 }, WHITE, "SmoothPlastic" },
		{ "box", { 5, 0.4, 0.4 }, { 0, 2.6, 0 }, WHITE, "SmoothPlastic", { 0, 0, 0 } },
		{ "box", { 5, 0.4, 0.4 }, { 0, 5, 0 }, WHITE, "SmoothPlastic", { 0, 45, 0 } },
		{ "box", { 5, 0.4, 0.4 }, { 0, 7.4, 0 }, WHITE, "SmoothPlastic", { 0, 90, 0 } },
		{ "box", { 5, 0.4, 0.4 }, { 0, 9.8, 0 }, WHITE, "SmoothPlastic", { 0, 135, 0 } },
		{ "ball", { 1.6, 1.6, 1.6 }, { 2.5, 2.6, 0 }, { 120, 230, 140 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { -2.5, 2.6, 0 }, { 200, 130, 255 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { 1.8, 5, -1.8 }, { 120, 230, 140 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { -1.8, 5, 1.8 }, { 200, 130, 255 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { 0, 7.4, -2.5 }, { 120, 230, 140 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { 0, 7.4, 2.5 }, { 200, 130, 255 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { -1.8, 9.8, -1.8 }, { 120, 230, 140 }, "Neon" },
		{ "ball", { 1.6, 1.6, 1.6 }, { 1.8, 9.8, 1.8 }, { 200, 130, 255 }, "Neon" },
	},
	fusion = { -- 빛나는 고리 반응로
		{ "cyl", { 1.4, 9 }, { 0, 0.7, 0 }, DARK, "Metal" },
		{ "cyl", { 1.6, 8 }, { 0, 4, 0 }, METAL, "Metal" },
		{ "cyl", { 0.7, 8.6 }, { 0, 4, 0 }, { 120, 170, 255 }, "Neon" },
		{ "ball", { 4.4, 4.4, 4.4 }, { 0, 6.4, 0 }, { 255, 236, 160 }, "Neon" },
		{ "box", { 1, 7, 1 }, { -4, 3.5, 0 }, WHITE, "SmoothPlastic", { 0, 0, -10 } },
		{ "box", { 1, 7, 1 }, { 4, 3.5, 0 }, WHITE, "SmoothPlastic", { 0, 0, 10 } },
	},
	robotics = { -- 일하는 로봇
		{ "box", { 1.4, 2.6, 1.6 }, { -1.2, 1.3, 0 }, DARK, "Metal" },
		{ "box", { 1.4, 2.6, 1.6 }, { 1.2, 1.3, 0 }, DARK, "Metal" },
		{ "box", { 5, 4.2, 3 }, { 0, 4.7, 0 }, { 236, 180, 70 }, "Metal" },
		{ "box", { 1.8, 1.2, 0.3 }, { 0, 5, -1.6 }, CYAN, "Neon" },
		{ "box", { 1.1, 4, 1.4 }, { -3.2, 4.6, -0.4 }, METAL, "Metal", { 16, 0, 0 } },
		{ "box", { 1.1, 4, 1.4 }, { 3.2, 4.6, -0.4 }, METAL, "Metal", { 16, 0, 0 } },
		{ "box", { 3, 2.2, 2.4 }, { 0, 8, 0 }, WHITE, "SmoothPlastic" },
		{ "ball", { 0.7, 0.7, 0.7 }, { -0.7, 8.2, -1.2 }, CYAN, "Neon" },
		{ "ball", { 0.7, 0.7, 0.7 }, { 0.7, 8.2, -1.2 }, CYAN, "Neon" },
		{ "box", { 0.3, 1.4, 0.3 }, { 0, 9.7, 0 }, DARK, "Metal" },
		{ "ball", { 0.8, 0.8, 0.8 }, { 0, 10.6, 0 }, RED, "Neon" },
	},
	shield = { -- 방어막 발생기
		{ "cyl", { 1.2, 9 }, { 0, 0.6, 0 }, DARK, "Metal" },
		{ "cyl", { 5, 2.4 }, { 0, 3.6, 0 }, METAL, "Metal" },
		{ "ball", { 3, 3, 3 }, { 0, 7, 0 }, CYAN, "Neon" },
		{ "ball", { 9.4, 9.4, 9.4 }, { 0, 5, 0 }, { 120, 200, 255 }, "SmoothPlastic", nil, 0.72 },
	},
	station = { -- 고리가 달린 우주 정거장 모형
		{ "cyl", { 1, 6 }, { 0, 0.5, 0 }, DARK, "Metal" },
		{ "box", { 0.8, 6, 0.8 }, { 0, 4, 0 }, METAL, "Metal" },
		{ "cyl", { 1, 9 }, { 0, 10, 0 }, WHITE, "SmoothPlastic", { 0, 0, 16 } },
		{ "cyl", { 0.5, 9.4 }, { 0, 10, 0 }, CYAN, "Neon", { 0, 0, 16 } },
		{ "cyl", { 6, 2.4 }, { 0, 10, 0 }, METAL, "Metal", { 0, 0, 16 } },
		{ "ball", { 2.4, 2.4, 2.4 }, { -0.9, 13.2, 0 }, GLOW, "Neon" },
	},
}

Shapes.SITES = {
	ruins = {
		{ "cyl", { 0.8, 13 }, { 0, 0.4, 0 }, PALE, "Sandstone" },
		{ "cyl", { 9, 1.8 }, { -4, 4.9, 2 }, PALE, "Marble" },
		{ "cyl", { 6, 1.8 }, { 4, 3.4, 2 }, PALE, "Marble", { 0, 0, 6 } },
		{ "cyl", { 5, 1.8 }, { 1, 1.5, -3.6 }, PALE, "Marble", { 0, 25, 90 } },
		{ "box", { 3, 4, 1 }, { 0, 2.8, 3.6 }, STONE, "Slate" },
		{ "box", { 1.6, 0.4, 0.3 }, { 0, 3.4, 3 }, CYAN, "Neon" },
	},
	cave = {
		{ "ball", { 13, 11, 10 }, { 0, 2.5, 2 }, { 104, 100, 98 }, "Slate" },
		{ "ball", { 7, 7, 8 }, { -6, 1.5, 1 }, { 120, 116, 112 }, "Slate" },
		{ "ball", { 5.4, 6.4, 2 }, { 0, 2.2, -2.7 }, { 18, 16, 20 }, "SmoothPlastic" },
		{ "ball", { 0.5, 0.5, 0.5 }, { -0.7, 2.8, -3.6 }, GLOW, "Neon" },
		{ "ball", { 0.5, 0.5, 0.5 }, { 0.7, 2.8, -3.6 }, GLOW, "Neon" },
	},
	spring = {
		{ "cyl", { 1, 12 }, { 0, 0.5, 0 }, STONE, "Cobblestone" },
		{ "cyl", { 0.4, 10 }, { 0, 0.95, 0 }, { 96, 200, 215 }, "Glass" },
		{ "ball", { 3, 3, 3 }, { 4.6, 1.2, 3.2 }, STONE, "Slate" },
		{ "ball", { 3, 2.4, 3 }, { -1.5, 3.6, 0 }, WHITE, "SmoothPlastic", nil, 0.7 },
		{ "ball", { 2.4, 2, 2.4 }, { 1.4, 5.4, 0.6 }, WHITE, "SmoothPlastic", nil, 0.8 },
	},
	crater = {
		{ "cyl", { 0.7, 14 }, { 0, 0.35, 0 }, { 74, 62, 58 }, "Basalt" },
		{ "cyl", { 0.8, 9 }, { 0, 0.42, 0 }, { 40, 34, 36 }, "CrackedLava" },
		{ "ball", { 4.4, 4, 4.4 }, { 0, 1.6, 0 }, { 66, 58, 74 }, "Slate" },
		{ "box", { 1, 3, 1 }, { 1.4, 3, -0.8 }, { 170, 120, 255 }, "Neon", { 18, 0, 22 } },
		{ "box", { 0.8, 2.2, 0.8 }, { -1.4, 2.8, 0.4 }, { 170, 120, 255 }, "Neon", { -14, 0, -26 } },
	},
	wreck = {
		{ "cyl", { 12, 5 }, { 0, 2.2, 0 }, METAL, "DiamondPlate", { 0, 20, 76 } },
		{ "ball", { 5, 5, 5 }, { 5.4, 3.6, -2 }, DARK, "Glass", nil, 0.2 },
		{ "wedge", { 0.6, 4, 5 }, { -3.6, 4.2, 1.2 }, RED, "Metal", { 0, 20, 0 } },
		{ "box", { 2, 0.4, 2 }, { 1, 0.3, -5 }, METAL, "DiamondPlate", { 0, 35, 8 } },
		{ "ball", { 1, 1, 1 }, { 0, 4.8, -0.4 }, CYAN, "Neon" },
	},
}

-- 하늘탑: 단계마다 아래에서 위로 쌓인다
Shapes.WONDER = {
	{
		{ "box", { 14, 2, 14 }, { 0, 1, 0 }, STONE, "Cobblestone" },
		{ "box", { 11, 2, 11 }, { 0, 3, 0 }, PALE, "Sandstone" },
		{ "box", { 4, 2, 3 }, { 0, 1, -8 }, STONE, "Cobblestone" },
	},
	{
		{ "cyl", { 14, 1.6 }, { -3.6, 11, -3.6 }, WHITE, "Marble" },
		{ "cyl", { 14, 1.6 }, { 3.6, 11, -3.6 }, WHITE, "Marble" },
		{ "cyl", { 14, 1.6 }, { -3.6, 11, 3.6 }, WHITE, "Marble" },
		{ "cyl", { 14, 1.6 }, { 3.6, 11, 3.6 }, WHITE, "Marble" },
		{ "cyl", { 14, 4 }, { 0, 11, 0 }, PALE, "Sandstone" },
	},
	{
		{ "box", { 11, 1.2, 11 }, { 0, 18.6, 0 }, PALE, "Marble" },
		{ "cyl", { 9, 6.5 }, { 0, 23.7, 0 }, METAL, "Metal" },
		{ "cyl", { 1, 7.4 }, { 0, 24, 0 }, CYAN, "Neon" },
		{ "cyl", { 1, 9 }, { 0, 28.7, 0 }, { 214, 176, 90 }, "Metal" },
	},
	{
		{ "cyl", { 6, 1 }, { 0, 32, 0 }, { 214, 176, 90 }, "Metal" },
		{ "ball", { 6, 6, 6 }, { 0, 37.5, 0 }, { 255, 226, 140 }, "Neon" },
		{ "cyl", { 0.5, 12 }, { 0, 37.5, 0 }, { 255, 226, 140 }, "Neon", { 20, 0, 0 }, 0.35 },
	},
}

-- 행성마다 다른 작은 장식 (여러 개를 흩뿌린다)
Shapes.DECOR = {
	arkea = {
		{ "box", { 0.2, 1.4, 0.2 }, { 0, 0.7, 0 }, GREEN, "Grass" },
		{ "ball", { 1, 0.6, 1 }, { 0, 1.5, 0 }, { 255, 170, 190 }, "SmoothPlastic" },
		{ "box", { 0.2, 1, 0.2 }, { 1, 0.5, 0.6 }, GREEN, "Grass" },
		{ "ball", { 0.8, 0.5, 0.8 }, { 1, 1.1, 0.6 }, { 255, 225, 120 }, "SmoothPlastic" },
	},
	volkan = {
		{ "cyl", { 0.3, 4 }, { 0, 0.16, 0 }, { 255, 110, 40 }, "Neon" },
		{ "ball", { 2, 1.6, 2 }, { 2, 0.5, 0.8 }, { 60, 44, 42 }, "Basalt" },
		{ "ball", { 1.4, 1.2, 1.4 }, { -1.8, 0.4, -1 }, { 60, 44, 42 }, "Basalt" },
	},
	glacia = {
		{ "box", { 1.2, 5, 1.2 }, { 0, 2, 0 }, { 190, 230, 255 }, "Ice", { 8, 30, 10 } },
		{ "box", { 0.9, 3.4, 0.9 }, { 1.4, 1.3, 0.4 }, { 190, 230, 255 }, "Ice", { -10, 10, -18 } },
	},
}

-- list의 모양을 base(바닥 가운데 CFrame)에 만들어 parent에 넣고, 만든 파트 목록을 돌려준다
function Shapes.make(list, base, parent)
	local made = {}
	for _, d in ipairs(list) do
		local kind, size, offset, color, material, rot, alpha = d[1], d[2], d[3], d[4], d[5], d[6], d[7]
		local p = Instance.new(kind == "wedge" and "WedgePart" or "Part")
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local cf = base * CFrame.new(offset[1], offset[2], offset[3])
		if rot then
			cf = cf * CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
		end
		if kind == "cyl" then
			-- Roblox 원기둥은 x축으로 누워 있어서 세워 준다
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(size[1], size[2], size[2])
			cf = cf * CFrame.Angles(0, 0, math.rad(90))
		elseif kind == "ball" then
			p.Size = Vector3.new(size[1], size[2], size[3])
			if size[1] == size[2] and size[2] == size[3] then
				p.Shape = Enum.PartType.Ball
			else
				-- 타원은 구 모양 메시로 만든다 (Ball 파트는 찌그러뜨릴 수 없다)
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
		else
			p.Size = Vector3.new(size[1], size[2], size[3])
		end
		p.CFrame = cf
		p.Color = Color3.fromRGB(color[1], color[2], color[3])
		p.Material = Enum.Material[material]
		if alpha then
			p.Transparency = alpha
			p.CanCollide = false
		end
		p.Parent = parent
		table.insert(made, p)
	end
	return made
end

return Shapes
