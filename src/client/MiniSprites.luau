-- The last column of each half is the centre line.
local shell = {
	o="190f2b", d="361936", b="653059", c="ac4863", l="f7796d", h="ffb47d",
	r="d32c3f", f="ff5529", a="ffad2e", w="ffedac", i="fffbd9", k="100b21",
}
local mire = {
	o="11122c", d="242040", b="503169", c="96458a", l="f677b3", h="ffe1cd",
	t="195553", v="20816a", g="54bc69", a="b1eb54", w="efff8d", i="ffffed", k="08081a",
	r="a3215b", f="ff435b",
}

local function mirror(colors, half)
	local rows = {}
	for i, line in ipairs(half) do
		rows[i] = line .. line:sub(1, -2):reverse()
	end
	return { colors = colors, rows = rows }
end

local sprites = {
	spiked = mirror(shell, {
		"..........ooo", ".......ooohwh", ".....oochwooa", "....olwhcboob",
		"...olhlcbochl", "..ohhcbbolwhc", "..olbbdolhlcb", ".ocbdooccbbdd",
		".obolhbodoooo", "obolwcooffaaa", "odchboorawwii", "oclcdorawwwww",
		"ohhbodfaawwww", "ocbdoofaaaaaw", "obochorffaaaf", ".ochlcoorrffr",
		".obhcbbdooooo", "..obboohlcccb", "..oodcholhhll", "...oblhcodbbc",
		"....obcbboodd", ".....oodbbolh", ".......ooocbc", "..........ooo",
	}),
	thorn = mirror(shell, {
		"....o","...ow","...ow","..owh","..owh",".owhl",".ohlc","ohhcb","olcbd","obddo",".ooo.",
	}),
	-- Upper skull and mandible separate when the jaws open.
	skull = mirror(shell, {
		"....oo........oo", "....oho.....oofa", "...owlo...oobofa", "...owcbooolcbofr",
		"....ohlbolhlcorb", "....obbochcbbocb", "..oooodbcbdfrodb", ".oahlloddoofaooo",
		".ohcbbodroohfodo", "oobddoorfoofrobo", "ohlooordaworodbo", "obcodkofawforoco",
		".obokkoooffoodlo", ".odkkrroooooboco", "ohlokfwafrkoodbo", "ocbdokfwwafrkkdo",
		".odbckkofwwfrokd", ".oocbboookrrkkod", "..obohlcdoooorrk", "...oohwhchllcbor",
		"....owiwbowhcohl", "....owihoodwoowh", ".....owo..oo..ow", ".....oh.......oo",
	}),
	mandible = mirror(shell, {
		"...ow...........", "...owh..o....o..", "...owioowo..ow..", "...ohlkowioowhow",
		"..obccokwhkowkoo", "..ochlboofrrrfrr", "...olhhcobccllhh", "....oblhlboobbbc",
		".....oobcchlcdoo", ".......oobbbcbol", ".........ooodboc", "............oooo",
	}),
	hook = { colors = shell, rows = {
		"......oooooo","....oowwwho.","...owiihco..","..owihbo....",".owihbo.....",".owhlbo.....",
		"owhlcbo.....","ohhcbdo.....","ohcbbro.....","olcbrfo.....","obbrfao.....",".odrrbo.....","..oooo......",
	}},
	acidic = mirror(mire, {
		".........ooooo","......ooogaaaw","....oogaawwiii","...ogawwiwwaag",
		"..ogwiwaaggggv","..oawaggvvvtvv",".ogwaggvtvggag",".oawgvggtvgwwg",
		"ogwggvavttvgav","oawgvaagvttvvt","ogagvgvttooooo","oggvvvttoowwaa",
		"ogvgvttoawwiww","ovggvttogawwww","ogvvtvtoogaaww","oavgvtvtdooggg",
		".oggvvggvdoooo",".ogvvgwwagtvvv","..ovvgagvvgagg","..otggvvtvgwaw",
		"...ovatvttvgag","....ottvootvvv",".....ooo..oott","............oo",
	}),
	abomination = mirror(mire, {
		".....oo....oooooo", "....oago.ooaggwwa", "...ogwaoogwwaatvg", "...ovgoldvaagtobo",
		"..oogvobctggvoblb", ".oagootlgvttobcbd", ".owattvgooldobdrr", "ogagvobbclcbdrffr",
		"ovgtoowgobdoofwif", "ogvobowwgoodkofaf", "ovobcdoggvkkoorro", ".oblodkookkdooooo",
		"ovgobokawwkobrrff", "ogvoboogaaorfhwhw", "oavdoobooorfhwiwi", "ogtobclborfhhoihi",
		".otocoobofwwokhhk", ".oogowgkrhhkkkook", "..ovowakfwokkkrro", "..ovdogkfhkkkrffr",
		"..ogvbokfhkkkofrr", ".ovagvokfwokkkooo", ".ogtvdbkrwhokkkoo", ".otovoborhhkkhkoo",
		"..oovtobofwwowhow", "...ogvoborhhwiiwi", "...ovoobdorbwhhwh", "....o..obborfflff",
		"........obccbooro", ".........oobcbodb", "...........ooobcb", "..............ooo",
	}),
}

local reflected = {}
for i, row in ipairs(sprites.hook.rows) do reflected[i] = row:reverse() end
sprites.rightHook = { colors = shell, rows = reflected }
return sprites
