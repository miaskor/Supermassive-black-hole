local AmoebaSprites = require(script.Parent.AmoebaSprites)
local MiniSprites = require(script.Parent.MiniSprites)
local Grove = require(script.Parent.GroveSprites)
local PixelArt = {}

local hunterPalette = {
	o = "24152f", n = "491938", b = "832039", d = "b42b42", r = "ed4346",
	c = "ff7152", p = "ffa683", h = "ffe2ae", w = "fff8d2", y = "ffbb39",
	v = "813669", m = "ca4776", f = "fa6790", l = "ffabc6", k = "442751",
}

local sprites = {
	bacterium = {
		colors = {
			o = "092535", n = "11394c", b = "19716d", m = "31af8b", l = "a6ffb5",
			h = "dcffca", w = "fffff3", c = "67eaa9", a = "48d49f", t = "32b99a",
			d = "299f88",
		},
		rows = {
			"............ooooooooooo..........",
			".........ooommmmmmmmmmmooo.......",
			".......oommhhhhhhlllhhhmmmoo.....",
			"......ommhhwwwwwhhlllllhhhmmo....",
			".....omhwwwlllccccccccdlllhhbo...",
			"....omhhldcccccccccccllhhlllhbo..",
			"...omhldccccccccccccccllccdllbo..",
			"..omhldccllccccccccccccccccdclbo.",
			"..omhldccccccccccccccccccccdclbo.",
			".omhldccccccccccccccccaacaaadclbo",
			".omhldcccccccccccccccaaaaaaadclbo",
			".omhldcccccccccccccaaaaaaaaadhhno",
			"omhldchlccccccccccaaaaaaaaaadcwho",
			"omhldlhcccccccccaaaaaaaaaaaadchho",
			"omhldcccccccccaaaaaaaaaaaaaadcbno",
			"obhldcccccccaaaaaaaaaaatalctdcbno",
			".obhldccccaaaaaaaaaaatttttltdmbno",
			".oblldcaaaaaaaaaaaattttttttdmbno.",
			"..oblldaaaaaattttttttttttttdmbno.",
			"..oblcldaaaaaaaattttttttttdmbno..",
			"...obllcdaaaalltttttttttdmmbno...",
			"....obblccdattttttddttdmmbbno....",
			".....oonllcccdtttttdmmmbbnno.....",
			".......onnmmmccmmmmmbmmnnoo......",
			"........oonnnbbbbbbbnnnoo........",
			"..........ooonnnnnnnooo..........",
			".............ooooooo.............",
		},
	},
	nucleoid = {
		colors = { d = "299f88", n = "11394c", k = "193460", v = "306494", r = "7ddff5", w = "fffff3" },
		rows = {
			"..ddnnnnn......",
			".dnvvvvvnnd....",
			"dnvrwwrkvnnnd..",
			"dnvrrkvvnnvvnn.",
			"nrvvknvvvkkvrvn",
			"nvkkkvvrkkkvrvn",
			"nvkkvrvkkkvvvvn",
			"dnvvvkkkvrwrrnd",
			".dnvvvvvvvvvnd.",
			"..dnnnnnnnnnd..",
		},
	},
	graspLobe = {
		colors = { o = "113e48", b = "249c8d", c = "78efb1", l = "e3ffcd" },
		rows = {
			".....oooooo...", "...oocllllloo.", "..oclccbbbcclo", ".olccbooo..ooo",
			"olcbo.........", "occo..........", "obo...........",
		},
	},
	nutrient = {
		colors = { d = "24746c", a = "f9be51", h = "fff4a8" },
		rows = { ".dd.", "dhad", "daad", ".dd." },
	},
	cell = {
		colors = { o = "204952", b = "298c8e", c = "75dcc7", l = "c2ffdf", n = "6456a3", w = "f5ddff" },
		rows = {
			".....ooooo.....",
			"...ooblllboo...",
			"..obllcccllbo..",
			".olcccnnnccclo.",
			".olccnnwnncclo.",
			"obccnnwwnnnccbo",
			"obccnnwnnnnccbo",
			"obcccnnnnncccbo",
			"obccccnnnccccbo",
			".obccccccccbbo.",
			"..obbcbbcbbbo..",
			"...oobbbboo....",
			".....ooooo.....",
		},
	},
	food = {
		colors = { o = "265a56", b = "42a78d", c = "8cecb0", l = "dbffd9" },
		rows = { "..ooo..", ".oblbo.", "obllcbo", "obcccco", "obcccbo", ".obbbo.", "..ooo.." },
	},
	swimmer = {
		colors = {
			o = "0b303d", b = "136067", m = "189880", g = "41d690", l = "8af9ad",
			h = "dcffca", w = "ffffed", n = "163f54", v = "287487", y = "ffbf63",
		},
		rows = {
			"........ooooo....",
			"......oomlllhoo..",
			"....oomlhwwhhgbo.",
			"...omlhhlgggllgbo",
			"..omhlgggnnnnglgo",
			".omlgllgnvyywnggo",
			"oblgmgggnvyynngmo",
			".obmgmmggnnnvgmbo",
			"..obbmgllggggmmbo",
			"....obbmmgggmbbo.",
			"......oobbbboo...",
			"........oooo.....",
		},
	},
	glider = {
		colors = {
			o = "162e35", b = "305541", m = "548b40", g = "8dc749", l = "c3ee67",
			h = "e9ffad", w = "ffffe2", n = "224f4e", c = "76e8b1",
		},
		rows = {
			".......oooooo.......",
			".....ooglhhhloo.....",
			"....oglwwhlgllloo...",
			"...ohhlgmgllmglllbo.",
			"..olglmgllmggmmgggbo",
			".oggmmbmmnnnnbbbbbo.",
			"obbbnnnnnccnnmglgbo.",
			".obmggmbmggmmglgbo..",
			"...obglmmglggmmbo...",
			".....obbmmmmbbo.....",
			"........oooo........",
		},
	},
	twitcher = {
		colors = {
			o = "0e2e38", b = "145452", m = "188669", g = "43b966", l = "86ec78",
			h = "deff99", w = "ffffdb", n = "263749", y = "ffa857", a = "ffe982",
		},
		rows = {
			"....ooooo....",
			"..oomhhgmoo..",
			".olhwllglmgo.",
			".ohlgmmmglgo.",
			"omlgmnnnmglmo",
			"ohgmnaawnmgho",
			"olbmnyaynmllo",
			"oglgmnyymggbo",
			"obglmnnnmlgbo",
			".ommlggglgbo.",
			".obggmbgmboo.",
			"..oobgmoboo..",
			"....ooooo....",
		},
	},
	lancer = {
		colors = hunterPalette,
		rows = {
			"........ooooooo..........",
			"......oodrrccrrooo.......",
			"....oobrccppppccrroo.....",
			"...obrcpphhhpppcccrroo...",
			"..odcppppccdrrrrrrrrdbbo.",
			".obpprrcdddbbnnooonnnhhho",
			"obbccddbbbdnnkkknnnphwwwy",
			"odrrbbnrvvbnkvvknnrrccpbo",
			"obbbndmvmmmbnnnnbbrdboo..",
			".onbrrmmvnbdrdddrdboo....",
			"..ondrrbbdrccrddboo......",
			"...onnddddrddboo.........",
			".....ooonnbboo...........",
			"........oooo.............",
		},
	},
	reaper = {
		colors = hunterPalette,
		rows = {
			".......ooo...........",
			".....oocproooo.......",
			"...oobphhcprrcroo....",
			"..obdphcdrchpprddoo..",
			".obrcpcdrbrrddrccho..",
			".orhcrdbdcbnnnbdrro..",
			"obrcrdbdbnnokknnbboo.",
			"odcrbdbbnkkkvvkkndco.",
			"odbdnbrbnkvvvvkknrpho",
			"obnbddrbnnvvvkkndcoo.",
			"onbdrcdrbbnnknnrrbo..",
			".obcrddbrcdbbdcpo....",
			".onrdbnrbdcrrppdno...",
			"..ondbnrdddrrcrbbo...",
			"...onndbrcdrrbdno....",
			"....oobnndbbnnno.....",
			"......ooonnnooo......",
			".........ooo.........",
		},
	},
	vortex = {
		colors = hunterPalette,
		rows = {
			"......oooooo.......",
			"....oobmffmboo.....",
			"...omflllffrmboo...",
			"..oflhhfmvrcccrbo..",
			".obllfmvbnndrrcrbo.",
			".omffvnnnnnnbdrpco.",
			"obmfvbnkkvvknnbcco.",
			"omfmbnkvffvvknnrdo.",
			"offbnkvflffvkknbdo.",
			"omvbnkvffmmvkknbbo.",
			"obnbbnkvmmvkknvrro.",
			"obdrdbnkkkkknvmfmo.",
			".odcrdbnnnnnvmffbo.",
			".obccrdbbvvmmfmbno.",
			"..obdrrrmmmffmbno..",
			"...onndbbvvmbnoo...",
			".....oobnnnnoo.....",
			".......ooooo.......",
		},
	},
	hunterCore = {
		colors = hunterPalette,
		rows = { "..ooo..", ".oywyo.", "oywyyco", "ohyycco", ".occro.", "..ooo.." },
	},
	exposedCore = {
		colors = { o = "271837", t = "137a6b", g = "41df9b", l = "a5ffac", w = "f5ffda" },
		rows = {
			"...ooo...", ".ootgtoo.", ".ogllwgo.", "otlwllgto", "ogllgltgo",
			"otglgggto", ".ogtggto.", ".ootgtoo.", "...ooo...",
		},
	},
	spiralPetal = {
		colors = hunterPalette,
		rows = {
			".......ooo..", ".....oomfloo", "...oomlhhoo.", "..ovmlhfo...",
			".omffmfo....", "omfmmrbo....", "onmmmbo.....", ".onnno......",
		},
	},
	scythe = {
		colors = hunterPalette,
		rows = {
			"....ooooo....", "..oorphhhoo..", ".odchhhhpcbo.", "odcppcddbbnbo",
			"orpcdbooo..oo", "occbo........", "obno.........", ".oo..........",
		},
	},
	hunterFin = {
		colors = hunterPalette,
		rows = { "oo.........", "oppoo......", ".ohccoo....", "..oprccooo.", "...odrrrdbo", "....oobbbno", "......oooo." },
	},
	crag = {
		colors = { o = "111a30", b = "1a2941", c = "263952", l = "334b66", v = "42617a" },
		rows = { ".....oo.............", "....olvo....ooo.....", "...ovllbo..ocllo....", "..ovlccboooclvlo...o", ".ovllcbbclvllcborooo", "ovlcbbcccclccbbbbbbo", "ollcbcccblcbccbbbboo", "obbbbbbbbbbbbbbbbobo", ".oooooooooooooobboo.", ".............oooo..." },
	},
	reef = {
		colors = { o = "152e3b", b = "1d3947", c = "274755", l = "2e5460" },
		rows = { ".......ooo.......", "....ooobcboo.....", "...obllllcbooo...", ".oobcllccbcbbbo..", "obccclcccccbbbbo.", "obccbccbcbbbbbbbo", ".obbobbobbbboooo.", "..oooooooooo....." },
	},
	frond = {
		colors = { o = "1d3942", b = "245054", c = "326369", l = "3d7277" },
		rows = { "...ol...l..", "..olc..lc..", "..obb.lcc..", ".l..bcbb...", ".lc.bcb..l.", ".lcbccc.lc.", "..bbclbbc..", "...oclclb..", ".....bco...", "....obboo..", "...oooooo.." },
	},
}

function PixelArt.create(parent, name, flipY, rowLayers)
	local sprite = sprites[name] or MiniSprites[name] or AmoebaSprites[name] or Grove[name]
	local width = 0
	for _, row in ipairs(sprite.rows) do
		width = math.max(width, #row)
	end
	local height = #sprite.rows
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Parent = parent
	local colors = {}
	for key, value in pairs(sprite.colors) do
		colors[key] = Color3.fromHex(value)
	end
	for y, row in ipairs(sprite.rows) do
		local rowIndex = flipY and height - y or y - 1
		local layer = holder
		if rowLayers then
			-- The membrane controls the outside edges of each strip.
			row = row:match("^%.*(.-)%.*$")
			width = #row
			layer = Instance.new("Frame")
			layer.BackgroundTransparency = 1
			layer.Size = UDim2.fromScale(1, 1 / height)
			layer.Position = UDim2.fromScale(0, rowIndex / height)
			layer.Parent = holder
			rowLayers[y] = layer
		end
		local start = 1
		while start <= #row do
			local key = row:sub(start, start)
			local finish = start + 1
			while finish <= #row and row:sub(finish, finish) == key do
				finish += 1
			end
			if colors[key] then
				local stripe = Instance.new("Frame")
				stripe.BackgroundColor3 = colors[key]
				stripe.BorderSizePixel = 0
				stripe.Size = UDim2.fromScale((finish - start) / width, rowLayers and 1 or 1 / height)
				stripe.Position = UDim2.fromScale((start - 1) / width, rowLayers and 0 or rowIndex / height)
				stripe.Parent = layer
			end
			start = finish
		end
	end
	return holder
end

return PixelArt
