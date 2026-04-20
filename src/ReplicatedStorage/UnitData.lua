-- UnitData.lua  (ModuleScript — ReplicatedStorage)
-- ============================================================
-- HOW TO ADD A NEW TOP-LEVEL UNIT (battalion / regiment / etc.)
--
--   1. Add a new key to the table below.  The key is the display
--      name shown on the map marker label — keep it short.
--   2. Required fields:
--        name      string  — full display name
--        type      string  — must match a key in CFG.typeIcon
--                            (Infantry | Armored | Artillery |
--                             Reconnaissance | Aviation | Support)
--        faction   string  — must match a key in CFG.factionColor
--                            (NATO | CSAT | AAF)
--        commander string  — CO name shown in the ORBAT
--        mapX      number  — 0..1 fraction of map width
--        mapY      number  — 0..1 fraction of map height
--        children  table   — array of subordinate units (see below)
--
-- HOW TO ADD A CHILD UNIT (company / platoon / squad / vehicle)
--
--   Inside any unit's "children" array, add a table with:
--        name      string
--        type      string
--        commander string
--        children  table   — nest as deeply as you need; leave {} for leaves
--
--   Children do NOT need mapX / mapY (they inherit their parent's marker).
-- ============================================================

local UnitData = {

	-- --------------------------------------------------------
	-- NATO FORCES
	-- --------------------------------------------------------

	["1st Infantry Battalion"] = {
		name      = "1st Infantry Battalion",
		type      = "Infantry",
		faction   = "NATO",
		commander = "Lt. Col. Harris",
		mapX      = 0.25,
		mapY      = 0.35,
		children  = {
			{
				name      = "Alpha Company",
				type      = "Infantry",
				commander = "Cpt. Rhodes",
				children  = {
					{
						name      = "1st Platoon",
						type      = "Infantry",
						commander = "Lt. Marsh",
						children  = {
							{ name = "1-1 Squad", type = "Infantry", commander = "Sgt. Cole", children = {} },
							{ name = "1-2 Squad", type = "Infantry", commander = "Sgt. Webb", children = {} },
							{ name = "1-3 Squad", type = "Infantry", commander = "Sgt. Park", children = {} },
						},
					},
					{
						name      = "2nd Platoon",
						type      = "Infantry",
						commander = "Lt. Burns",
						children  = {
							{ name = "2-1 Squad", type = "Infantry", commander = "Sgt. Tran", children = {} },
							{ name = "2-2 Squad", type = "Infantry", commander = "Sgt. Diaz", children = {} },
						},
					},
				},
			},
			{
				name      = "Bravo Company",
				type      = "Infantry",
				commander = "Cpt. Lane",
				children  = {
					{
						name      = "3rd Platoon",
						type      = "Infantry",
						commander = "Lt. Fox",
						children  = {
							{ name = "3-1 Squad", type = "Infantry", commander = "Sgt. Kim",  children = {} },
							{ name = "3-2 Squad", type = "Infantry", commander = "Sgt. Neal", children = {} },
						},
					},
					{
						name      = "4th Platoon",
						type      = "Infantry",
						commander = "Lt. Stone",
						children  = {
							{ name = "4-1 Squad", type = "Infantry", commander = "Sgt. Hunt", children = {} },
							{ name = "4-2 Squad", type = "Infantry", commander = "Sgt. Ross", children = {} },
						},
					},
				},
			},
			{
				name      = "HQ Company",
				type      = "Infantry",
				commander = "Cpt. Mills",
				children  = {
					{
						name      = "Mortar Platoon",
						type      = "Artillery",
						commander = "Lt. Gray",
						children  = {
							{ name = "Mortar Team 1", type = "Artillery", commander = "Sgt. Ford", children = {} },
							{ name = "Mortar Team 2", type = "Artillery", commander = "Sgt. Nash", children = {} },
						},
					},
				},
			},
		},
	},

	["2nd Armor Regiment"] = {
		name      = "2nd Armor Regiment",
		type      = "Armored",
		faction   = "NATO",
		commander = "Col. Taylor",
		mapX      = 0.45,
		mapY      = 0.28,
		children  = {
			{
				name      = "1st Tank Company",
				type      = "Armored",
				commander = "Cpt. Voss",
				children  = {
					{
						name      = "Tank Platoon Alpha",
						type      = "Armored",
						commander = "Lt. Cruz",
						children  = {
							{ name = "Tank 1-1", type = "Armored", commander = "Sgt. Bell", children = {} },
							{ name = "Tank 1-2", type = "Armored", commander = "Sgt. Dunn", children = {} },
							{ name = "Tank 1-3", type = "Armored", commander = "Sgt. Page", children = {} },
						},
					},
					{
						name      = "Tank Platoon Bravo",
						type      = "Armored",
						commander = "Lt. Ward",
						children  = {
							{ name = "Tank 2-1", type = "Armored", commander = "Sgt. Holt", children = {} },
							{ name = "Tank 2-2", type = "Armored", commander = "Sgt. Dean", children = {} },
						},
					},
				},
			},
			{
				name      = "Mech Infantry Company",
				type      = "Infantry",
				commander = "Cpt. Reyes",
				children  = {
					{
						name      = "Mech Platoon 1",
						type      = "Infantry",
						commander = "Lt. Shaw",
						children  = {
							{ name = "Bradley 1-1", type = "Armored", commander = "Sgt. Knox", children = {} },
							{ name = "Bradley 1-2", type = "Armored", commander = "Sgt. Rice", children = {} },
						},
					},
				},
			},
		},
	},

	["Air Wing Alpha"] = {
		name      = "Air Wing Alpha",
		type      = "Aviation",
		faction   = "NATO",
		commander = "Col. Kerry",
		mapX      = 0.35,
		mapY      = 0.62,
		children  = {
			{
				name      = "Attack Squadron",
				type      = "Aviation",
				commander = "Maj. Quinn",
				children  = {
					{
						name      = "Attack Flight 1",
						type      = "Aviation",
						commander = "Cpt. Hale",
						children  = {
							{ name = "Apache 1-1", type = "Aviation", commander = "Lt. Marsh", children = {} },
							{ name = "Apache 1-2", type = "Aviation", commander = "Lt. Cross", children = {} },
						},
					},
				},
			},
			{
				name      = "Transport Squadron",
				type      = "Aviation",
				commander = "Maj. Finn",
				children  = {
					{
						name      = "Transport Flight 1",
						type      = "Aviation",
						commander = "Cpt. Wade",
						children  = {
							{ name = "Blackhawk 1-1", type = "Aviation", commander = "Lt. Blake", children = {} },
							{ name = "Blackhawk 1-2", type = "Aviation", commander = "Lt. Price", children = {} },
							{ name = "Blackhawk 1-3", type = "Aviation", commander = "Lt. James", children = {} },
						},
					},
				},
			},
		},
	},

	-- --------------------------------------------------------
	-- CSAT FORCES
	-- --------------------------------------------------------

	["3rd Artillery Group"] = {
		name      = "3rd Artillery Group",
		type      = "Artillery",
		faction   = "CSAT",
		commander = "Maj. Volkov",
		mapX      = 0.65,
		mapY      = 0.55,
		children  = {
			{
				name      = "Fire Battery Alpha",
				type      = "Artillery",
				commander = "Cpt. Orlov",
				children  = {
					{
						name      = "Gun Platoon 1",
						type      = "Artillery",
						commander = "Lt. Petrov",
						children  = {
							{ name = "Gun Section 1", type = "Artillery", commander = "Sgt. Ivanov", children = {} },
							{ name = "Gun Section 2", type = "Artillery", commander = "Sgt. Kozlov", children = {} },
						},
					},
				},
			},
			{
				name      = "Fire Battery Bravo",
				type      = "Artillery",
				commander = "Cpt. Lebedev",
				children  = {
					{
						name      = "Gun Platoon 2",
						type      = "Artillery",
						commander = "Lt. Sokolov",
						children  = {
							{ name = "Gun Section 3", type = "Artillery", commander = "Sgt. Popov",   children = {} },
							{ name = "Gun Section 4", type = "Artillery", commander = "Sgt. Morozov", children = {} },
						},
					},
				},
			},
		},
	},

	["Recon Detachment Zeta"] = {
		name      = "Recon Detachment Zeta",
		type      = "Reconnaissance",
		faction   = "CSAT",
		commander = "Cpt. Nabiev",
		mapX      = 0.72,
		mapY      = 0.38,
		children  = {
			{
				name      = "Scout Platoon",
				type      = "Reconnaissance",
				commander = "Lt. Karim",
				children  = {
					{
						name      = "Scout Team Alpha",
						type      = "Reconnaissance",
						commander = "Sgt. Tahir",
						children  = {
							{ name = "Scout Pair 1", type = "Reconnaissance", commander = "Cpl. Aziz", children = {} },
							{ name = "Scout Pair 2", type = "Reconnaissance", commander = "Cpl. Reza", children = {} },
						},
					},
					{
						name      = "Sniper Team",
						type      = "Reconnaissance",
						commander = "Sgt. Yusuf",
						children  = {
							{ name = "Sniper Pair 1", type = "Reconnaissance", commander = "Cpl. Daud", children = {} },
						},
					},
				},
			},
		},
	},
}

return UnitData
