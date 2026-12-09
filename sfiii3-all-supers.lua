-- sfiii3-all-supers.lua
-- Street Fighter III 3rd Strike (sfiii3 / sfiii3nr1): use all three Super Arts in one match.
--
-- Loads the bundled fbneo-training-mode script (every training feature still works), then adds:
--   * the button strength picks the Super Art: Light = SA I, Medium = SA II, Heavy = SA III
--     (do the super's normal command with its normal P or K button, e.g. Ryu QCF QCF + MP = Shin Shoryuken)
--   * supers cost no meter: you still need one stock to start one, but it is refunded
--   * no juggle limit: a falling opponent can always be juggled again (air resets are left alone)
--   * super cancels (every character): cancel a super into another super with that super's command once the
--     super's screen freeze is over, on the ground
--   * EX cancels (every character with EX moves): cancel a super (after its freeze) or an EX move into an EX move,
--     on the ground, with the normal EX meter cost
--
-- Run it like the training script: Game > Lua Scripting > New Lua Script Window > Browse > this file > Run.
-- Lua hotkeys: 5 = toggle All Supers, 6 = toggle free supers, 7 = toggle the All Supers HUD,
--              8 = toggle the juggle limit, 9 = toggle super cancels, 0 = toggle EX cancels.

-- loadfile, not dofile: the training script waits frames while loading, and dofile cannot yield
assert(loadfile("fbneo-training-mode.lua"))()

if dirname ~= "sfiii3" then
	print("sfiii3-all-supers: this add-on is for Street Fighter III 3rd Strike, training mode loaded without it")
	return
end

ALLSUPERS_VERSION = "v1.0"

ALLSUPERS = { -- global so other scripts can read or change these
	enabled = true,
	freesupers = true,
	hud = true,
	nojugglelimit = true,
	supercancel = true,
	excancel = true,
}
local allsupers = ALLSUPERS

-- per player RAM (verified on sfiii3nr1)
-- sastruct: per player Super Art block, +0x0E ground super id (this picks the super), +0x0F second super id,
--           +0x11 air super id, +0x14 install flag, +0x29..+0x2B install timer settings
-- gauge:    per player gauge block, +0x0B super active flag, +0x1E install flag
-- object:   player object, +0x3C3 juggle counter (0xFF once a juggle is refused), +0x3C2/+0x3C6 can't-be-hit-
--           while-falling marks, +0x3C7 = 6 during an air reset
local players = {
	{ name = "P1", char = 0x02011387, selected = 0x0201138B, sastruct = 0x02069590, stock = 0x020695BF, gauge = 0x020286A0, object = 0x02068C6C },
	{ name = "P2", char = 0x02011388, selected = 0x0201138C, sastruct = 0x020695BC, stock = 0x020695EB, gauge = 0x020286D4, object = 0x02069104 },
}

-- what the game writes into the Super Art block for each character and SA at round start:
-- {+0x0E ground id, +0x0F second id, +0x11 air id, +0x14 install, +0x29, +0x2A, +0x2B, gauge +0x1E, +0x23 gauge length}
local saprofiles = {
	[0] = {{0x14,0x18,0x00,0x03,0x01,0x00,0x00,0x00,0x80}, {0x15,0x18,0x00,0x03,0x01,0x00,0x00,0x00,0x80}, {0x16,0x18,0x00,0x03,0x01,0x00,0x00,0x00,0x80}}, -- Gill
	[1] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x80}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x60}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}}, -- Alex
	[2] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x70}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x80}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x60}}, -- Ryu
	[3] = {{0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x58}, {0x14,0x00,0x00,0x01,0x00,0x40,0x00,0x01,0x48}}, -- Yun
	[4] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x60}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x70}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}}, -- Dudley
	[5] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x58}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x48}}, -- Necro
	[6] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x80}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x70}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x58}}, -- Hugo
	[7] = {{0x00,0x00,0x26,0x00,0x01,0x00,0x00,0x00,0x58}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}, {0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}}, -- Ibuki
	[8] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x80}}, -- Elena
	[9] = {{0x16,0x00,0x00,0x01,0x00,0x40,0x00,0x01,0x68}, {0x15,0x18,0x00,0x00,0x01,0x00,0x00,0x00,0x58}, {0x14,0x00,0x00,0x01,0x00,0x33,0x33,0x01,0x70}}, -- Oro
	[10] = {{0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x14,0x00,0x00,0x01,0x00,0x33,0x33,0x01,0x40}}, -- Yang
	[11] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x70}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}}, -- Ken
	[12] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x48}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x60}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}}, -- Sean
	[13] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x58}}, -- Urien
	[14] = {{0x14,0x18,0x26,0x00,0x01,0x00,0x00,0x00,0x70}, {0x15,0x18,0x00,0x00,0x01,0x00,0x00,0x00,0x70}, {0x16,0x18,0x27,0x00,0x01,0x00,0x00,0x00,0x70}}, -- Akuma
	[15] = {{0x14,0x18,0x26,0x00,0x01,0x00,0x00,0x00,0x70}, {0x15,0x18,0x00,0x00,0x01,0x00,0x00,0x00,0x70}, {0x16,0x18,0x27,0x00,0x01,0x00,0x00,0x00,0x70}}, -- Shin Akuma
	[16] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x58}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x48}}, -- Chun-Li
	[17] = {{0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}, {0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x58}, {0x15,0x00,0x00,0x01,0x00,0x2A,0xAA,0x01,0x60}}, -- Makoto
	[18] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x60}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}, {0x16,0x00,0x00,0x01,0x00,0x2A,0xAA,0x01,0x70}}, -- Q
	[19] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x60}, {0x00,0x00,0x26,0x00,0x01,0x00,0x00,0x00,0x70}, {0x15,0x00,0x00,0x01,0x00,0x19,0x99,0x01,0x80}}, -- Twelve
	[20] = {{0x14,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x68}, {0x16,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x78}, {0x15,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x50}}, -- Remy
}

local strengths = { -- button -> Super Art (1-based)
	["Weak Punch"] = 1, ["Weak Kick"] = 1,
	["Medium Punch"] = 2, ["Medium Kick"] = 2,
	["Strong Punch"] = 3, ["Strong Kick"] = 3,
}

local sanames = {"SA I", "SA II", "SA III"}

for _, p in ipairs(players) do
	p.armed = nil -- SA the player last picked with a button (1-3), nil = the one chosen on the select screen
	p.previous = {}
	p.laststock = nil
end

local armSuperArt = function(p, sa)
	local profile = saprofiles[rb(p.char)]
	if not profile then return end
	local v = profile[sa]
	local s = p.sastruct
	wb(s+0x0E, v[1]) wb(s+0x0F, v[2]) wb(s+0x11, v[3])
	wb(s+0x14, v[4]) wb(s+0x29, v[5]) wb(s+0x2A, v[6]) wb(s+0x2B, v[7])
	wb(p.gauge+0x1E, v[8])
	p.armed = sa
end

-- the inputs the game will actually see this frame, after the training script's swap/replay/delay/freeze
local finalInput = function(name, button)
	if inputs.properties.enableinputset and inputs.setinputs then
		local v = inputs.setinputs[name.." "..button]
		if v ~= nil then return v end
	end
	local t = name == "P1" and inputs.p1 or inputs.p2
	return t[button]
end

-- runs before the frame is emulated: the super id must be in place on the frame the button goes down
local pickSuperArt = function()
	if not allsupers.enabled or REPLAY then return end
	for _, p in ipairs(players) do
		local pick = 0
		for button, sa in pairs(strengths) do
			local down = finalInput(p.name, button)
			if down and not p.previous[button] and sa > pick then pick = sa end
			p.previous[button] = down
		end
		if pick > 0 then armSuperArt(p, pick) end
	end
end

-- runs after the frame (after trackMoves): refund a stock spent by a super. Only during a super: gauge +0x0B stays
-- set after the first super/EX, so it would also refund EX moves that break a stock.
local freeSupers = function()
	for _, p in ipairs(players) do
		local stock = rb(p.stock)
		local superactive = p.inmove == "super"
		if allsupers.freesupers and not REPLAY and p.laststock and stock < p.laststock and (superactive or p.wasactive and p.inmove ~= "ex") then
			wb(p.stock, p.laststock)
			stock = p.laststock
		end
		p.laststock = stock
		p.wasactive = superactive
	end
end

-- runs before and after each frame: when the game refuses a juggle it marks the falling player as unhittable;
-- clear that mark so the hit lands. The juggle counter itself is left alone because it also scales damage.
local removeJuggleLimit = function()
	if not allsupers.nojugglelimit or REPLAY then return end
	for _, p in ipairs(players) do
		local o = p.object
		if rb(o+0x3C3) == 0xFF and rb(o+0x3C7) ~= 0x06 then
			wb(o+0x3C2, 0)
			wb(o+0x3C6, 0)
		end
	end
end

-- super cancels: for each character, the button that finishes each Super Art's command after QCF QCF
-- ("P" punch, "K" kick), as verified in game. Missing = that super can't be cancelled into:
-- Alex SA I (360) and Hugo SA I (720) aren't QCF QCF, and Ibuki SA I / Twelve SA II are air supers
-- (cancels only happen on the ground).
local QCFQCF = {6, 3, 2, 6, 3, 2}
local cancelmoves = {
	[0] = {"P", "P", "P"}, -- Gill
	[1] = {nil, "P", "P"}, -- Alex
	[2] = {"P", "P", "P"}, -- Ryu
	[3] = {"P", "P", "P"}, -- Yun
	[4] = {"P", "P", "P"}, -- Dudley
	[5] = {"P", "P", "P"}, -- Necro
	[6] = {nil, "K", "P"}, -- Hugo
	[7] = {nil, "P", "P"}, -- Ibuki
	[8] = {"K", "K", "P"}, -- Elena
	[9] = {"P", "P", "P"}, -- Oro
	[10] = {"P", "K", "P"}, -- Yang
	[11] = {"P", "K", "K"}, -- Ken
	[12] = {"P", "P", "P"}, -- Sean
	[13] = {"P", "P", "P"}, -- Urien
	[14] = {"P", "P", "K"}, -- Akuma
	[15] = {"P", "P", "K"}, -- Shin Akuma
	[16] = {"P", "K", "K"}, -- Chun-Li
	[17] = {"P", "K", "P"}, -- Makoto
	[18] = {"P", "P", "P"}, -- Q
	[19] = {"P", nil, "P"}, -- Twelve
	[20] = {"P", "K", "K"}, -- Remy
}
allsupers.cancelmoves = cancelmoves
local BUTTONS = {
	{"Weak Punch", 1, "P"}, {"Medium Punch", 2, "P"}, {"Strong Punch", 3, "P"},
	{"Weak Kick", 1, "K"}, {"Medium Kick", 2, "K"}, {"Strong Kick", 3, "K"},
}

-- the player's "busy" state (+0x027 = 4 while attacking, with +0x029/+0x02B and copies at +0x037..+0x03B);
-- these idle values let the game read a new command even though a super is running
local cancelreset = {[0x027] = 0, [0x029] = 1, [0x02B] = 1, [0x037] = 0, [0x039] = 1, [0x03B] = 1}
local superfreeze = 0x02015732 -- 1 during a super's screen freeze

-- numpad direction of the inputs the game will see, from the player's side (+0x0A = 1 while facing right)
local direction = function(p)
	local forward, back = finalInput(p.name, "Right"), finalInput(p.name, "Left")
	if rb(p.object+0x0A) == 0 then forward, back = back, forward end
	local d = 5
	if finalInput(p.name, "Down") then d = 2 elseif finalInput(p.name, "Up") then d = 8 end
	if forward then d = d + 1 elseif back then d = d - 1 end
	return d
end

local hasMotion = function(dirs, motion)
	local step = 1
	for i = #dirs, 1, -1 do
		if dirs[i] == motion[step] then
			step = step + 1
			if step > #motion then return true end
		end
	end
	return false
end

-- EX cancels: per character, the EX specials as {motion (numpad, facing right, in input order), button type}. The add-on only
-- opens the window; the game reads the command itself, so a motion here just has to be a superset of the real one.
-- charge = 4 / 2: hold back / down for CHARGE frames first (the motion is then the release direction).
-- fireball = true: not while the player's own projectile is on screen (the game refuses a second one and does
-- a normal instead). Found by trying every motion with PP / KK from idle on every character:
-- Gill, Akuma and Shin Akuma have no EX moves. Mash moves (Chun-Li's Hyakuretsukyaku etc.) aren't covered.
local QCF, QCB, DP, RDP, HCF, HCB = {2, 3, 6}, {2, 1, 4}, {6, 2, 3}, {4, 2, 1}, {4, 1, 2, 3, 6}, {6, 3, 2, 1, 4}
local exmoves = {
	[1] = {{QCF, "P"}, {DP, "K"}, {{6}, "K", charge = 4}, {{8}, "K", charge = 2}}, -- Alex
	[2] = {{QCF, "P", fireball = true}, {DP, "P"}, {QCB, "K"}, {HCF, "K"}}, -- Ryu
	[3] = {{QCF, "P"}, {DP, "P"}, {DP, "K"}}, -- Yun
	[4] = {{DP, "P"}, {HCF, "P"}, {HCB, "P"}, {HCB, "K"}}, -- Dudley
	[5] = {{QCB, "P"}, {QCB, "K"}, {HCF, "P"}}, -- Necro
	[6] = {{QCF, "K"}, {QCB, "P"}}, -- Hugo
	[7] = {{QCF, "P"}, {QCB, "K"}, {DP, "K"}, {RDP, "K"}}, -- Ibuki
	[8] = {{QCB, "K"}, {DP, "K"}, {RDP, "K"}, {HCF, "K"}, {HCB, "P"}}, -- Elena
	[9] = {{QCF, "K"}, {{6}, "P", charge = 4, fireball = true}, {{8}, "P", charge = 2}}, -- Oro
	[10] = {{QCF, "P"}, {QCF, "K"}}, -- Yang
	[11] = {{QCF, "P", fireball = true}, {QCB, "K"}, {DP, "P"}}, -- Ken
	[12] = {{QCF, "K"}, {QCB, "K"}, {DP, "P"}, {HCF, "P"}}, -- Sean
	[13] = {{QCF, "P", fireball = true}, {{6}, "K", charge = 4}, {{8}, "P", charge = 2}, {{8}, "K", charge = 2}}, -- Urien
	[16] = {{HCF, "P", fireball = true}, {HCB, "K"}, {{8}, "K", charge = 2}}, -- Chun-Li
	[17] = {{QCF, "P"}, {QCB, "P"}, {DP, "P"}}, -- Makoto
	[18] = {{QCB, "P"}, {{6}, "P", charge = 4}, {{6}, "K", charge = 4}}, -- Q
	[19] = {{QCF, "P", fireball = true}, {QCB, "P"}}, -- Twelve
	[20] = {{QCB, "K"}, {{6}, "P", charge = 4, fireball = true}, {{6}, "K", charge = 4, fireball = true}, {{8}, "K", charge = 2}}, -- Remy
}
allsupers.exmoves = exmoves
local EXCOST = 0x28 -- every character's EX costs 40 meter units
local CHARGE = 40 -- frames of back / down before a charge move's release (gate only, the game checks its own)
local CHARGEWINDOW = 10 -- frames after letting go of a charge in which the release still counts
local RELEASE = {[6] = {[3] = true, [6] = true, [9] = true}, [8] = {[7] = true, [8] = true, [9] = true}}
-- hasMotion wants the motion newest first
for _, list in pairs(exmoves) do
	for _, m in ipairs(list) do
		local r = {}
		for i = #m[1], 1, -1 do r[#r+1] = m[1][i] end
		m.reversed = r
	end
end
allsupers.players = players -- for tests
local EXWINDOW = 15 -- frames a special's motion stays valid

-- total meter in fill units: stocks * gauge length + fill (SA struct +0x25)
local meterTotal = function(p)
	return rb(p.stock) * rb(p.sastruct+0x23) + rb(p.sastruct+0x25)
end

-- does the player own a live projectile? Game objects: list 3 (head index at 0x02068A96 + 6, next index at
-- +0x1C, -1 = end), slots of 0x800 bytes from 0x02028990; +0x2A0 ~= 0 = has hitboxes, +0x3B8 = owner's object
local ownProjectile = function(p)
	local index, n = memory.readwordsigned(0x02068A96 + 6), 0
	while index ~= -1 and n < 64 do
		local base = 0x02028990 + index * 0x800
		if memory.readdword(base + 0x3B8) == p.object and memory.readdword(base + 0x2A0) ~= 0 then return true end
		index = memory.readwordsigned(base + 0x1C)
		n = n + 1
	end
	return false
end

-- the last EXWINDOW directions
local recentDirs = function(dirs)
	local t = {}
	for i = math.max(1, #dirs - EXWINDOW + 1), #dirs do t[#t+1] = dirs[i] end
	return t
end

-- runs before the frame: when a super or EX command is finished during a super (after its screen freeze) or
-- during an EX move, put the player back in the idle state for this frame so the game starts the new move from
-- its own motion buffer
local superCancel = function()
	for _, p in ipairs(players) do
		local o = p.object
		local char = rb(p.char)
		local moves = cancelmoves[char]
		local ex = exmoves[char]
		p.dirs = p.dirs or {}
		local dir = direction(p)
		p.dirs[#p.dirs+1] = dir
		if #p.dirs > 30 then table.remove(p.dirs, 1) end
		-- charge: frames held back (1/4/7) or down (1/2/3), and how long ago a full charge was last held
		p.held = p.held or {[4] = 0, [2] = 0}
		p.charged = p.charged or {[4] = 99, [2] = 99}
		for c, set in pairs({[4] = {[1] = true, [4] = true, [7] = true}, [2] = {[1] = true, [2] = true, [3] = true}}) do
			if set[dir] then p.held[c] = p.held[c] + 1 else p.held[c] = 0 end
			if p.held[c] >= CHARGE then p.charged[c] = 0 else p.charged[c] = p.charged[c] + 1 end
		end
		p.cancelprev = p.cancelprev or {}
		-- a new press of a button that finishes one of this character's supers (the strength picks which one),
		-- or a new press that makes two punches / two kicks held together (EX)
		local pressed, held, new = false, {P = 0, K = 0}, {}
		for _, b in ipairs(BUTTONS) do
			local down = finalInput(p.name, b[1])
			local types = moves and moves[b[2]]
			if down and not p.cancelprev[b[1]] then
				if types and types:find(b[3], 1, true) then pressed = true end
				new[b[3]] = true
			end
			if down then held[b[3]] = held[b[3]] + 1 end
			p.cancelprev[b[1]] = down
		end
		local super = pressed and hasMotion(p.dirs, QCFQCF)
		local exp = false
		if ex and allsupers.excancel and meterTotal(p) >= EXCOST then
			local dirs = recentDirs(p.dirs)
			for _, m in ipairs(ex) do
				local motion
				if m.charge then -- a full charge within the window, then the release direction (or its diagonals) since
					local since = p.charged[m.charge]
					if since <= CHARGEWINDOW then
						local release = RELEASE[m[1][1]]
						for i = #p.dirs - since, #p.dirs do
							if release[p.dirs[i]] then motion = true end
						end
					end
				else
					motion = hasMotion(dirs, m.reversed)
				end
				if new[m[2]] and held[m[2]] >= 2 and motion and not (m.fireball and ownProjectile(p)) then
					exp = true
				end
			end
		end
		p.cancelsaved = nil
		-- what the player is doing now (trackMoves); gauge +0x0B can't tell, it stays set after the first super/EX
		local insuper = p.inmove == "super" and rb(superfreeze) == 0
		local inex = p.inmove == "ex"
		-- grounded only (+0x68 = height, signed: some ground moves dip just below 0, e.g. Sean's EX Tackle): in the
		-- air the game can't start a ground move, it drops into the walk
		-- animation instead and the player hangs in mid-air
		if not REPLAY and (super and insuper and allsupers.supercancel or exp and (insuper or inex)) and rb(o+0x027) == 4
				and memory.readwordsigned(o+0x68) <= 0 then
			p.cancelsaved = {}
			for offset, value in pairs(cancelreset) do
				p.cancelsaved[offset] = rb(o+offset)
				wb(o+offset, value)
			end
		end
	end
end

-- runs after the frame: if the game did not start a new move, put the running super back as it was
local superCancelCheck = function()
	for _, p in ipairs(players) do
		if p.cancelsaved then
			if rb(p.object+0x027) ~= 4 then
				for offset, value in pairs(p.cancelsaved) do wb(p.object+offset, value) end
			else
				p.cancelage = 0 -- a new move started
			end
			p.cancelsaved = nil
		end
	end
end

-- runs after the frame: what move the player is in until they stop attacking (+0x027 ~= 4):
-- "super" when a screen freeze starts while attacking, "ex" when meter is spent within 3 frames of a new
-- animation (+0x202; the meter goes 1 frame after the EX animation starts). A super pays its stock at the end
-- of its freeze, so a running super only becomes "ex" right after the add-on cancelled it.
local trackMoves = function()
	local freeze = rb(superfreeze)
	for _, p in ipairs(players) do
		local total = meterTotal(p)
		local anim = memory.readword(p.object+0x202)
		p.animage = anim ~= p.lastanim and 0 or (p.animage or 99) + 1
		p.cancelage = (p.cancelage or 99) + 1
		if rb(p.object+0x027) ~= 4 then
			p.inmove = nil
		elseif freeze == 1 and p.lastfreeze == 0 then
			p.inmove = "super"
		elseif p.lastmeter and total < p.lastmeter and freeze == 0 and p.animage <= 3
				and (p.inmove ~= "super" or p.cancelage <= 3) then
			p.inmove = "ex"
		end
		p.lastmeter, p.lastanim, p.lastfreeze = total, anim, freeze
	end
end

-- runs after the frame: an install super (Genei Jin, Seiei Enbu, Tanden Renki...) times itself with the
-- gauge length of the selected SA, so rescale its timer to the length it has as its own SA
local installTimers = function()
	if not allsupers.enabled or REPLAY then return end
	for _, p in ipairs(players) do
		local timer = rb(p.sastruct+0x25)
		local profile = p.armed and saprofiles[rb(p.char)]
		local v = profile and profile[p.armed]
		if v and v[4] ~= 0 and timer ~= 0 and (p.lasttimer or 0) == 0 then
			local rescaled = timer - rb(p.sastruct+0x23) + v[9]
			if rescaled < 1 then rescaled = 1 end
			if rescaled ~= timer then wb(p.sastruct+0x25, rescaled) timer = rescaled end
		end
		p.lasttimer = timer
	end
end

local drawAllSupersHUD = function()
	if not allsupers.hud or not allsupers.enabled then return end
	if interactivegui and interactivegui.enabled then return end
	for i, p in ipairs(players) do
		if p.armed then -- the game resets the super to the selected SA at round start / state load
			local profile = saprofiles[rb(p.char)]
			local v = profile and profile[p.armed]
			if not v or rb(p.sastruct+0x0E) ~= v[1] or rb(p.sastruct+0x11) ~= v[3] then p.armed = nil end
		end
		local sa = p.armed or (rb(p.selected) + 1)
		local text = p.name.." "..(sanames[sa] or "?")..(allsupers.freesupers and " FREE" or "")
		gui.text(i == 1 and 40 or 290, 192, text, 0xFFD040FF)
	end
end

local toggle = function(key, label)
	return function()
		allsupers[key] = not allsupers[key]
		print("All Supers: "..label.." "..(allsupers[key] and "on" or "off"))
	end
end
input.registerhotkey(5, toggle("enabled", "strength picks Super Art"))
input.registerhotkey(6, toggle("freesupers", "free supers"))
input.registerhotkey(7, toggle("hud", "HUD"))
input.registerhotkey(8, toggle("nojugglelimit", "no juggle limit"))
input.registerhotkey(9, toggle("supercancel", "super cancels"))
pcall(input.registerhotkey, 10, toggle("excancel", "EX cancels")) -- not every build has hotkey 10

-- slot the picker in just before the training script applies inputs (setInputs is always last)
local before = registers.registerbefore
table.insert(before, #before, pickSuperArt)
table.insert(before, #before, removeJuggleLimit)
table.insert(before, #before, superCancel)
table.insert(registers.registerafter, superCancelCheck)
table.insert(registers.registerafter, trackMoves)
table.insert(registers.registerafter, freeSupers)
table.insert(registers.registerafter, installTimers)
table.insert(registers.registerafter, removeJuggleLimit)
table.insert(registers.guiregister, drawAllSupersHUD)

print()
print("All Supers "..ALLSUPERS_VERSION..": Light = SA I, Medium = SA II, Heavy = SA III, supers cost no meter, no juggle limit, super cancels, EX cancels")
print("Lua hotkeys: 5 toggle All Supers, 6 toggle free supers, 7 toggle HUD, 8 toggle juggle limit, 9 toggle super cancels, 0 toggle EX cancels")
