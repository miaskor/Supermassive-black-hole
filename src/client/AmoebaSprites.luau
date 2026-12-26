-- Each row ends on the centre pixel. The moving pupils, plates and
-- tentacles have their own pivots and are composed by ColonyVisual.
local ink = {
	k="0d081d", o="201130", d="35204d", b="62357c", c="9654b8", l="cd80df",
	p="ffafe5", h="ffebf2", m="a62565", r="e52c64", f="ff685d", a="ffa552",
	y="ffdf77", w="fff7c0", i="ffffff", v="523c89", u="7874e8", t="7cebea",
}
local function pair(rows)
	local out = {}
	for i, row in ipairs(rows) do out[i] = row .. row:sub(1, -2):reverse() end
	return { rows = out, colors = ink }
end
local function part(rows)
	return { rows = rows, colors = ink }
end

local sprites = {
	cyst = pair({
		"......ooo","....ooaya","..oofywyy",".oayfmaff","ofyfmobbm","oafmofyyf","ofbofyhww",
		"omboywkkk","odmoyakkk","obcfafrrr","olfmbmmff",".ocbmdoob","..ofccbbc","...oobcbb",".....oooo",
	}),
	splinter = part({
		".....oo......","...oofyo.....","..offaooo....",".obmffayyaoo.",
		"obccmaywyyyao","omfmdowwkkffo","obccmaayyyaao",".obmffafffoo.",
		"..offmoooo...","...obbo......",".....oo......",
	}),
	lobe = pair({
		"...ooo","..olpp",".olphh","olpppl","opllcc","olccbb","olccbv",".occcv","..occv","...bcc",
	}),
	gel = pair({
		"...........ooooo","........ooolppph","......oolphhhppp","....oolphppplcll",
		"...olpppllcclblp","..olhpclccbbcccl","..opllcclcbvvccb",".olpcblpbbvuuvbb",
		".opllcllcbvvvbbd","olpclbcbvbbdddoo","opllcbbvbdoolpll","olcclbudoolphhhh",
		"olcbuubdolpppppl","ocbvvbbolplcccll","ocbvcbdopcmmmmmm","olcbbbdocmrrraff",
		"opclcbbocmfffaay","ocllcbboccmffaaa","oblccvbolccmmfff","obcplcbbolccmmmm",
		".oclcbbvdoollccc",".obcbbvuvbdoooob","..obclcuuvvbbdoo","..obcclcvvbbvvbb",
		"...obblcbbbvvuvv","....obbbccbvvuuv",".....oobbccbvvbb",".......oobbbcbbb",".........ooooooo",
	}),
	iris = pair({
		"....ooo","..ooffa",".omfaay","omfayww","ofaywii","oaaywww","oayyyww",
		"oaffayy","omfffaa","obmrrff",".obmmrr","..oobmm","....ooo",
	}),
	reaperMask = pair({
		".......oo......oo","......olo.....olu",".....oplbo..oovuc","....oplcbooolucbd",
		"....olccdolubbdob","...oobbooucbdomfr","..olcdoobbdorrfay",".oplbooddomfaywii",
		".ocbdoobrkofaywkk","olbodkofrkoofayyy","olodkkofafkkkofff","ocborkkoyafkkoorr",
		"obboffrkofwafkkoo","odbofyyfkooffrkob","obdkofwyaaokkoobo","ocdokorfffrdoobcr",
		"olboobkoookobcrof","oblcbdooobcllfofa",".ocbbbmfffooffaff",".obbdomfwhwyywwww",
		"..oocdorwwiwiiwii","...obdomfwhokoowi","...olbdomyokkoohk","....ocbodokkrmkkk",
		"....obclodkrffrkk",".....obcdokorfrrr",".....oddoowkkofrr","......obomwihkyih",
		"......odobfywwiwf",".......obdomffffm","........oobmddbdd","..........oobbcol","............ooooo",
	}),
	blade = part({
		"..........ooooo",".......ooowwwo.",".....oowwiwyo..","....owiiwyo....","...owiwyo......",
		"..owiwyo.......",".owiwyo........",".owwyfo........","owyffmo........","oyafmoo........",
		"oafmbbo........","ofmblco........","ombclbo........","obbcco.........",".oodo..........",
	}),
	void = pair({
		".......oo.......ooo","......oro....ooorma",".....ofmo..oorffmoy","....oafbooomfaamoof",
		"...oaymoddbffmomroo","...offbobdbrmofrymo","..oorbdormmbofaywff",".orfdooffroorfmaarr",
		".oamoofayfofrmmoroo","ormobofwwyrmmokkkkk","ofobdombfroomokkkkk","oroofrrokkkokkkkkkk",
		"omofawrokkkkkkkkkkk","orofyrmkkkkkkkkkkkk","odrmookkkkkkkkkkkkk","omofrokkkkkkkkkkkkk",
		"ofafrokkkkkkkkkkkkk","oayfmokkkkkkkkkkkkk","ofrmokkkkkkkkkkkkkk","omdmokkkkkkkkkkkkkk",
		"ororookkkkkkkkkkkkk","ofayfokkkkkkkkkkkkk","orywfmkkkkkkkkkkkkk","omofrmokkkkkkkkkkkk",
		"odrofrmkkkkkkkkkkkk","oofmromokkkkkkkkkkk",".oaybormokkkkkkkkkk",".ofmofafmokkkkkkkkk",
		"..ororywfrkokkkkkkk","..oodorryfrrokkkkkk","...oobdorfffmoookok","....ordmomrooofrmom",
		"....oafroorroofayff",".....orfmodfffoffay","......ooboorrfmomff",".........oobmrroomr","...........ooooooof",
	}),
	fang = pair({ "...o", "..ow", "..oi", ".owi", ".owy", "owya", "oaar", "ofrm", ".oom" }),
	eyelet = pair({ "..ooo",".omff","omayy","ofywk","ofayk","omfay",".omrf","..ooo" }),
}
local reflected = {}
for i, row in ipairs(sprites.blade.rows) do reflected[i] = row:reverse() end
sprites.leftBlade = part(reflected)
return sprites
