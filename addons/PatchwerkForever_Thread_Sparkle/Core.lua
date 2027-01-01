-- Sparkle (Thread): its settings and the slash command.
local ADDON, ns = ...
if not ns.linked then return end

ns.TITLE = 'Patchwerk Forever: Sparkle (Thread)'
ns.BINDING = 'Ignore / Unignore Sparkle Object'     -- the key binding's name, as the game shows it

---------------------------------------------------------------------------
-- Settings: kept in PatchwerkForever_Thread_SparkleDB.settings
---------------------------------------------------------------------------
-- One entry a setting, in the order they are shown. The base makes the pages from this list and
-- says what each kind of entry becomes (its Tools.lua). page: the page it is on (none: the first,
-- "Sparkle (Thread)"). parent: grayed out while that tick box is off. percent: the slider's value
-- is shown as a percentage.
local EFFECTS = {
	{ 'star', 'Star' }, { 'glow', 'Soft Glow' }, { 'ring', 'Pulsing Ring' }, { 'beam', 'Light Beam' },
	{ 'swirl', 'Swirl' }, { 'brackets', 'Brackets' },
	{ 'glints', 'Subtle: Glints' }, { 'fireflies', 'Subtle: Fireflies' }, { 'shimmer', 'Subtle: Faint Shimmer' },
	{ 'ripple', 'Subtle: Ground Ripple' }, { 'wisp', 'Subtle: Wisp' },
	{ 'leaves', 'Themed: Falling Leaves' }, { 'embers', 'Themed: Embers' }, { 'coins', 'Themed: Coin Glints' },
	{ 'rays', 'Themed: Sun Rays' },
	{ 'petals', 'Blossom' },
	{ 'crystals', 'Crystals' },
	{ 'runes', 'Runes' },
	{ 'bubbles', 'Bubbles' },
	{ 'arrow', 'Bouncing Arrow' },
	{ 'stardust', 'Stardust' },
	{ 'none', 'None (Name Only)' },
}
-- (the waypoint's place on screen comes from C_Navigation, which patch 1.60.2 closes to addons)
ns.WAYPOINT_CLOSED = 'from patch 1.60.2 the game no longer tells addons where its waypoint marker is on screen'
function ns.WaypointClosed()
	local nav = rawget(_G, 'C_Navigation')
	return ns.waypointRefused == true or type(nav) ~= 'table' or type(nav.GetFrame) ~= 'function'
end
-- the kinds of thing that can sparkle: key, its heading, its color and its effect to begin with, whether
-- it has a Show tick box of its own on the Appearance page (corpses have theirs on the first page), and
-- other starting values where they differ ('loot' is a chest; 'questcorpse' a corpse with loot for you
-- that belongs to one of your quests; 'corpse' any other with loot for you; 'skin' one you can skin;
-- 'waypoint' the game's own marker on the quest you track or your map pin)
ns.KINDS = {
	{ 'herb', 'Herbs', 'ff73ff73', 'star', true },
	{ 'ore', 'Ore', 'ffff9e33', 'star', true },
	{ 'loot', 'Chests', 'ff80ccff', 'glow', true },
	{ 'quest', 'Quest Objects', 'ffffd933', 'ring', true },
	{ 'questcorpse', 'Quest Corpses', 'ffffb84d', 'ring', true },
	{ 'corpse', 'Corpses With Loot', 'ffff7373', 'glow', false },
	{ 'skin', 'Skinnable Corpses', 'ffcc99ff', 'star', false },
	{ 'bobber', 'Fishing Bobber', 'ff7fe0d0', 'ripple', true, { size = 90, height = -20 } },
	{ 'other', 'Other Objects', 'ffebebf5', 'glow', true },
	{ 'waypoint', 'Waypoint', 'ff66ddff', 'beam', true, { size = 140, height = 0 } },
}
-- (on a patch that has closed it to begin with, the waypoint is no kind at all: no settings to no effect)
if ns.WaypointClosed() then ns.KINDS[#ns.KINDS] = nil end
local COLOR_MODES = { { 'kind', 'By Object Type' }, { 'fixed', 'Single Color' } }
-- the sounds an alert can play: the game's own (by its names for them, in SOUNDKIT), none of them copied
ns.SOUNDS = {
	{ 'none', 'None' }, { 'ping', 'Map Ping' }, { 'chime', 'Whisper Chime' }, { 'coins', 'Coins' },
	{ 'page', 'Page Turn' }, { 'chain', 'Chain' },
	{ 'ready', 'Ready Check' }, { 'warning', 'Raid Warning' }, { 'quest', 'Quest Complete' }, { 'clock', 'Alarm Clock' },
	{ 'toast', 'Notification' },
}
-- Whether the base can put a list on a page (base 2.9.0, its API 6): without it the lists are left out
-- and the chat commands do their work.
local LISTS = type(ns.Base) == 'table' and (tonumber(ns.Base.API) or 0) >= 6

ns.settings = {
	{ key = 'sparkle', default = true, name = 'Enable Sparkles',
		desc = 'Show a sparkle on the nearest herb, ore node, chest, quest object or corpse with loot as you approach it. While enabled, two game settings are turned on to give objects a nameplate (and a third with Sparkle With Keyboard And Mouse); they are put back when you disable this or log out.' },
	{ key = 'sparkleKeyboard', default = true, name = 'Sparkle With Keyboard And Mouse', parent = 'sparkle',
		desc = 'Turn on the game\'s Enable Interact Key (Options > Controls) while sparkles are enabled. Without it the game only picks an object for a gamepad, so nothing sparkles with keyboard and mouse. It is put back when you disable this or log out. Gamepad play is not changed.' },
	{ key = 'sparkleAll', default = false, name = 'Include All Interactable Objects', parent = 'sparkle',
		desc = 'Also show sparkles on mailboxes, doors, anvils and similar objects.' },
	{ key = 'sparkleCorpse', default = true, name = 'Sparkle On Corpses With Loot', parent = 'sparkle',
		desc = 'Show a sparkle on a corpse that has loot for you, when the game\'s interact key targets it.' },
	{ key = 'sparkleSkin', default = true, name = 'Sparkle On Skinnable Corpses', parent = 'sparkle',
		desc = 'Show a sparkle on a corpse you can skin, when the game\'s interact key targets it. Only for a character who has Skinning.' },
	{ key = 'sparkleCannot', default = 'show', name = 'Herbs And Ore I Cannot Gather', parent = 'sparkle',
		choices = { { 'show', 'Show' }, { 'dim', 'Dim' }, { 'hide', 'Hide' } },
		desc = 'Show, dim or hide the sparkle and name on herbs and ore your character cannot gather: without Herbalism or Mining, or with too little skill in it.' },
	{ key = 'sparkleGray', default = 'show', name = 'Herbs And Ore That Teach Nothing', parent = 'sparkle',
		choices = { { 'show', 'Show' }, { 'dim', 'Dim' } },
		desc = 'Show or dim the sparkle on herbs and ore that are gray to you: gathering them no longer raises your skill.' },
	{ key = 'sparkleReach', default = 'game', name = 'Sparkle Distance', parent = 'sparkle',
		choices = { { 'game', 'Game Default' }, { '15', '15 Yards' }, { '20', '20 Yards' }, { '30', '30 Yards' }, { '40', '40 Yards' } },
		desc = 'How far away the game picks an object for the interact key, and so how far away a sparkle can show. Only ever raises the game\'s own setting (SoftTargetInteractRange), which is put back when you disable this or log out. You still have to walk up to an object to use it, and the game may cap the distance.' },
	{ key = 'sparkleNear', default = true, name = 'Brighter When Near', parent = 'sparkle',
		desc = 'The sparkle grows brighter as you come nearer: faint at the far edge of Sparkle Distance, full brightness up close. For herbs and ore this needs Patchwerk Forever: Routes (Thread), which knows where the nodes you have gathered are; for the waypoint the game gives the distance.' },
	{ key = 'sparkleNight', default = false, name = 'Dimmer At Night', parent = 'sparkle',
		desc = 'Show sparkles at two thirds of their brightness while it is night in the game, when the world is dark around them.' },
	{ key = 'sparkleGathering', default = true, name = 'Fade While Gathering', parent = 'sparkle',
		desc = 'Fade the sparkle and name while you gather from, open or loot the object, so it does not cover what you are doing.' },
	{ key = 'sparkleCombat', default = false, name = 'Hide In Combat', parent = 'sparkle',
		desc = 'Hide sparkles and names while you are in combat.' },
	{ key = 'sparkleMounted', default = false, name = 'Hide While Mounted', parent = 'sparkle',
		desc = 'Hide sparkles and names while you ride.' },
	{ key = 'sparkleInstance', default = false, name = 'Hide In Instances', parent = 'sparkle',
		desc = 'Hide sparkles and names in dungeons, raids and battlegrounds.' },
	{ header = true, name = 'Motion' },
	{ key = 'sparkleBurst', default = true, name = 'Burst When Gathered', parent = 'sparkle',
		desc = 'A short burst of light in the object\'s color when you have gathered, opened or skinned it.' },
	{ key = 'sparkleRing', default = false, name = 'Show Gathering Progress', parent = 'sparkle',
		desc = 'A ring around the object that closes while you gather from it, and has closed when you are done.' },
	{ key = 'sparkleZoom', default = false, name = 'Scale With Camera', parent = 'sparkle',
		desc = 'The sparkle is smaller when your camera is far out and larger when it is close, as the world around it is. Its Size is for a camera 15 yards out.' },
	{ key = 'sparkleStill', default = false, name = 'Reduce Motion', parent = 'sparkle',
		desc = 'Show every sparkle at rest: its light without its movement. There is no burst when you gather. Sparkles still fade in and out.' },
	{ button = 'Apply', name = 'Apply Subtle Preset', click = function() ns.SparkleSubtle() end,
		desc = 'Set every object type to a subtle effect: glints on herbs, ore and skinnable corpses, a faint shimmer on chests and corpses with loot, a ground ripple on quest objects and quest corpses, fireflies on the rest, a light beam on the waypoint. Only the effect changes; your colors and sizes are kept.' },
	{ button = 'Apply', name = 'Apply Themed Preset', click = function() ns.SparkleThemed() end,
		desc = 'Set every object type to an effect drawn for it: falling leaves on herbs and skinnable corpses, embers on ore, coin glints on chests and corpses with loot, sun rays on quest objects and quest corpses, bubbles on the fishing bobber, a soft glow on the rest, a light beam on the waypoint. Only the effect changes; your colors and sizes are kept.' },
	{ button = 'Apply', name = 'Apply Bright Preset', click = function() ns.SparkleBright() end,
		desc = 'For when you keep walking past things: big and bright effects on every object type, and a bouncing arrow on chests and corpses with loot. The effect, size and brightness change; your colors are kept.' },

	-- the name written over the object
	{ page = 'Sparkle: Names', voice = 'Patchwerk likes to know what a thing is before he picks it up.' },
	{ page = 'Sparkle: Names', key = 'sparkleName', default = true, name = 'Show Object Name',
		desc = 'Show the name of the object next to it.' },
	{ page = 'Sparkle: Names', key = 'nameDetail', default = 'all', name = 'Second Line', parent = 'sparkleName',
		choices = { { 'all', 'Everything' }, { 'need', 'Only What Stops You' }, { 'off', 'Off' } },
		desc = 'A smaller line under the name: the skill an herb or ore needs, in the color of what it would teach you, and more about what you point at. Only What Stops You: only what keeps you from taking it.' },
	{ page = 'Sparkle: Names', key = 'nameKind', default = false, name = 'Show Object Type', parent = 'sparkleName',
		desc = 'Begin the second line with what kind of thing it is, in words: Herb, Ore, Chest. For when the color does not tell you.' },
	{ page = 'Sparkle: Names', key = 'nameSize', default = 13, min = 8, max = 32, step = 1, name = 'Font Size', parent = 'sparkleName',
		desc = 'Font size of the name.' },
	{ page = 'Sparkle: Names', key = 'nameFont', default = 'game', name = 'Font', parent = 'sparkleName',
		choices = { { 'game', 'Default' }, { 'friz', 'Friz Quadrata' }, { 'arial', 'Arial Narrow' },
			{ 'morpheus', 'Morpheus' }, { 'skurri', 'Skurri' } },
		desc = 'Font of the name. In Russian, Korean and Chinese the game\'s own font is used, since these have no letters for them.' },
	{ page = 'Sparkle: Names', key = 'nameOutline', default = 'thin', name = 'Outline', parent = 'sparkleName',
		choices = { { 'none', 'None' }, { 'thin', 'Thin' }, { 'thick', 'Thick' } },
		desc = 'Outline around the text, for readability.' },
	{ page = 'Sparkle: Names', key = 'nameShade', default = false, name = 'Name Backdrop', parent = 'sparkleName',
		desc = 'A soft dark patch behind the name and its second line, so they read on snow, sand and bright grass.' },
	{ page = 'Sparkle: Names', key = 'nameColour', default = 'kind', name = 'Color Mode', parent = 'sparkleName',
		choices = { COLOR_MODES[1], { 'skill', 'By Skill' }, COLOR_MODES[2] },
		desc = 'By Object Type: green for herbs, orange for ore, and so on. By Skill: herbs, ore and skinnable corpses in the color of what they would teach you (red, orange, yellow, green, gray), the rest by type. Single Color: one color for all.' },
	{ page = 'Sparkle: Names', key = 'nameFixed', colour = true, default = 'ffffffff', name = 'Name Color', parent = 'sparkleName',
		desc = 'Color of all names when Color Mode is set to Single Color.' },
	{ page = 'Sparkle: Names', key = 'namePlace', default = 'below', name = 'Position', parent = 'sparkleName',
		choices = { { 'below', 'Below Icon' }, { 'above', 'Above Icon' } },
		desc = 'Where the name appears.' },
	{ page = 'Sparkle: Names', key = 'nameOffset', default = 14, min = 0, max = 80, step = 2, name = 'Offset', parent = 'sparkleName',
		desc = 'Distance of the name from the nameplate (Below Icon) or from the game\'s icon (Above Icon).' },
	{ page = 'Sparkle: Names', button = 'Test', name = 'Preview Name', click = function() ns.SparkleTest('herb') end,
		desc = 'Preview the name on a sparkle for a few seconds. The preview also follows the settings as you change them.' },
}
-- each kind of object: how its sparkle looks (one page for all of them, a heading for each kind)
ns.APPEARANCE = 'Sparkle: Appearance'
ns.settings[#ns.settings + 1] = { page = ns.APPEARANCE, voice = 'Every shiny thing gets a shine of its own. Patchwerk is fair.' }
ns.settings[#ns.settings + 1] = { page = ns.APPEARANCE, button = 'Preview', name = 'Preview All Types', click = function() ns.SparkleTestAll() end,
	desc = 'Preview every object type\'s sparkle side by side for a few seconds, so you can compare them.' }
ns.settings[#ns.settings + 1] = { page = ns.APPEARANCE, button = 'Apply', name = 'Color Blind Friendly Colors', click = function() ns.SparkleColours() end,
	desc = 'Give every object type a color that stays apart from the others with any kind of color blindness. Press it again to put your colors back.' }
-- (what each kind is called in a sentence: "a sparkle on herbs")
local SAID = { herb = 'herbs', ore = 'ore', loot = 'chests', quest = 'quest objects', questcorpse = 'corpses with loot for one of your quests',
	other = 'other objects (and, with Include All Interactable Objects, mailboxes, doors and the like)',
	bobber = 'your fishing bobber while the line is out',
	waypoint = 'the game\'s waypoint marker, on the quest you track or your map pin' }
for _, kind in ipairs(ns.KINDS) do
	local k, start = kind[1], kind[6] or {}
	local add = function(def) def.page = ns.APPEARANCE; ns.settings[#ns.settings + 1] = def end
	local show = kind[5] and ('look.' .. k .. '.show') or nil
	add({ header = true, name = kind[2] })
	if show then
		add({ key = show, default = true, name = 'Show',
			desc = 'Show a sparkle and name on ' .. (SAID[k] or k) .. '.'
		})
	end
	add({ key = 'look.' .. k .. '.effect', default = kind[4], name = 'Effect', choices = EFFECTS, parent = show,
		desc = 'Sparkle effect.' })
	add({ key = 'look.' .. k .. '.colour', colour = true, default = kind[3], name = 'Color', parent = show,
		desc = 'Color of the sparkle (and of the name, when names are colored by object type).' })
	add({ key = 'look.' .. k .. '.size', default = start.size or 110, min = 40, max = 260, step = 10, name = 'Size', parent = show,
		desc = 'Size of the sparkle.' })
	add({ key = 'look.' .. k .. '.bright', default = 100, min = 20, max = 100, step = 5, name = 'Brightness', percent = true, parent = show,
		desc = 'Brightness of the sparkle.' })
	add({ key = 'look.' .. k .. '.height', default = start.height or -40, min = -160, max = 100, step = 5, name = 'Vertical Offset', parent = show,
		desc = k == 'waypoint' and 'Position of the sparkle above (positive) or below (negative) the game\'s waypoint marker.'
			or 'Position of the sparkle above (positive) or below (negative) the nameplate, which floats a little above the object.' })
	add({ key = 'look.' .. k .. '.speed', default = 100, min = 25, max = 300, step = 25, name = 'Animation Speed', percent = true, parent = show,
		desc = 'How fast the sparkle moves.' })
	add({ key = 'look.' .. k .. '.sound', default = 'none', name = 'Alert Sound', choices = ns.SOUNDS, parent = show,
		desc = 'A sound the game plays when this kind of sparkle appears, once for each object (the same object again only after half a minute). Rumble On Gamepad is on Sparkle: Alerts.' })
	add({ button = 'Test', name = 'Preview Sparkle', click = function() ns.SparkleTest(k) end,
		desc = 'Preview this sparkle for a few seconds, beside the options window when there is room, and play its alert sound. The preview also follows the settings as you change them.' })
	add({ button = 'Copy', name = 'Use This Look For All', click = function() ns.SparkleCopyLook(k) end,
		desc = 'Give every other object type this effect, size, brightness, vertical offset and animation speed. Each type keeps its own color, alert sound and Show setting, and the waypoint its own vertical offset.' })
end

-- whole sets of looks, kept and brought back (Looks.lua)
do
	local page = 'Sparkle: Saved Looks'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk has three coats. Every coat is his favorite.' })
	for i = 1, 3 do
		add({ button = 'Save', name = ('Save Look %d'):format(i), click = function() ns.LookSave(i) end,
			desc = ('Keep every object type\'s effect, color, size, brightness, vertical offset and animation speed as look %d, in place of what was there.'):format(i) })
		add({ button = 'Use', name = ('Use Look %d'):format(i), click = function() ns.LookUse(i) end,
			desc = ('Give every object type the look kept as look %d. Alert sounds and Show settings stay as they are.'):format(i) })
	end
	add({ button = 'Share', name = 'Share Your Looks', click = function() ns.LookShare() end,
		desc = 'Show the looks you have now as a line of text to copy and give to somebody else.' })
	add({ button = 'Paste', name = 'Use Shared Looks', click = function() ns.LookPaste() end,
		desc = 'Paste the line of text somebody gave you and wear their looks. Save your own first if you want them back.' })
end

-- alerts: rumble (the sounds are set for each kind on the Appearance page), threat (Threat.lua) and
-- fishing (Fish.lua)
do
	local page = 'Sparkle: Alerts'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk feels a shiny thing in his hands before he sees it.' })
	add({ key = 'cueRumble', default = false, name = 'Rumble On Gamepad',
		desc = 'Rumble the gamepad when a sparkle appears, once for each object. Only while a gamepad is in use.' })
	add({ key = 'cueRumbleFor', default = 'alert', name = 'Rumble For', parent = 'cueRumble',
		choices = { { 'alert', 'Types With An Alert Sound' }, { 'all', 'Every Sparkle' } },
		desc = 'Types With An Alert Sound: only the object types whose Alert Sound (Sparkle: Appearance) is not None. Every Sparkle: all of them.' })
	add({ key = 'cueRumbleStrength', default = 50, min = 10, max = 100, step = 10, name = 'Rumble Strength', parent = 'cueRumble', percent = true,
		desc = 'How strong the rumble is.' })
	add({ button = 'Test', name = 'Preview Rumble', click = function() ns.CueTest() end,
		desc = 'Rumble the gamepad once, as a sparkle would.' })
	add({ key = 'cueVolume', default = 100, min = 10, max = 100, step = 10, name = 'Alert Volume', percent = true,
		desc = 'How loud the alert sounds are, as a share of the game\'s sound effects.' })
	add({ key = 'cueSpeak', default = 'off', name = 'Say The Name',
		choices = { { 'off', 'Off' }, { 'alert', 'Types With An Alert Sound' }, { 'all', 'Every Sparkle' } },
		desc = 'The game\'s text to speech says the object\'s name when its sparkle appears, once for each object.' })
	add({ key = 'cuePattern', default = false, name = 'Different Rumble For Each Type', parent = 'cueRumble',
		desc = 'So you know without looking: a long soft rumble for herbs, two short for ore, three short for chests, one long for quests, one short for the rest.' })
	add({ key = 'cueAgain', default = '30', name = 'Alert Again After',
		choices = { { '10', '10 Seconds' }, { '30', '30 Seconds' }, { '60', '1 Minute' }, { '300', '5 Minutes' } },
		desc = 'How long the same object keeps quiet after an alert, so that walking back and forth past it does not ring each time.' })
	add({ key = 'cueCombat', default = false, name = 'No Alerts In Combat',
		desc = 'No sound, rumble or voice for a sparkle while you are in combat. (Threat alerts have their own settings below.)' })
	add({ key = 'cueTake', default = false, name = 'Only For What I Can Take',
		desc = 'No alert for a locked chest, or for herbs and ore that need a profession or more skill than you have.' })
	add({ key = 'cueRare', default = 'none', name = 'Rare Find Sound', choices = ns.SOUNDS,
		desc = 'A sound for the herbs and veins that are seldom there: Black Lotus, Ghost Mushroom, Silver, Gold and Truesilver. It is played in place of the type\'s own, every time, whatever else is set above.' })
	add({ key = 'cueFlash', default = 'off', name = 'Flash The Screen Edge',
		choices = { { 'off', 'Off' }, { 'alert', 'Types With An Alert Sound' }, { 'all', 'Every Sparkle' } },
		desc = 'A soft light at the edges of the screen, in the object type\'s color, when a sparkle appears. An alert for playing without sound.' })
	add({ header = true, name = 'Threat' })
	add({ key = 'threatRumble', default = false, name = 'Rumble When I Pull Threat',
		desc = 'Rumble the gamepad twice, short, when an enemy turns to attack you: you took it from your tank, or it came for you first. Several at once rumble once. Only while a gamepad is in use.' })
	add({ key = 'threatStrength', default = 80, min = 10, max = 100, step = 10, name = 'Threat Rumble Strength', parent = 'threatRumble', percent = true,
		desc = 'How strong the threat rumble is.' })
	add({ key = 'threatSound', default = 'none', name = 'Threat Alert Sound', choices = ns.SOUNDS,
		desc = 'A sound the game plays when an enemy turns to attack you, with or without a gamepad.' })
	add({ key = 'threatWhen', default = 'group', name = 'Alert For Threat',
		choices = { { 'group', 'In A Group, Not As A Tank' }, { 'always', 'Always' } },
		desc = 'In A Group, Not As A Tank: only in a party or raid, and not while your group role is Tank, where pulling threat is a warning. Always: solo too, each time an enemy comes for you.' })
	add({ key = 'threatSoon', default = false, name = 'Rumble Before I Pull Threat',
		desc = 'One light rumble when you have more threat on an enemy than the one it is attacking, and are about to pull it. Only in a group, and not as a tank.' })
	add({ key = 'threatName', default = false, name = 'Show The Enemy\'s Name',
		desc = 'Say on the screen which enemy has turned on you, for a moment.' })
	add({ key = 'threatLost', default = false, name = 'Alert When I Lose Threat As A Tank',
		desc = 'The same alert the other way round: while your group role is Tank, when an enemy that was attacking you turns to somebody else.' })
	add({ key = 'threatFlash', default = false, name = 'Flash The Screen Edge Red',
		desc = 'A soft red light at the edges of the screen with the threat alert, once.' })
	add({ key = 'threatWeak', default = false, name = 'Ignore Weak Enemies',
		desc = 'No threat alert for an enemy ten or more levels below you, unless it is an elite.' })
	add({ button = 'Test', name = 'Preview Threat Alert', click = function() ns.ThreatTest() end,
		desc = 'Play the threat alert once: the sound, and the rumble.' })
	add({ header = true, name = 'Fishing' })
	add({ key = 'fishLoud', default = false, name = 'Louder Splash While Fishing',
		desc = 'While you fish, turn sound effects up and music and ambience down, so the splash of a bite is easy to hear. They are put back after the cast; a volume you change while fishing is kept. (The game does not tell addons when a fish bites, so the bite itself cannot be shown or rumbled.)' })
	add({ key = 'fishEffects', default = 100, min = 50, max = 100, step = 10, name = 'Sound Effects Volume', parent = 'fishLoud', percent = true,
		desc = 'The game\'s sound effects volume while you fish. Only ever raised: a higher volume of your own is kept. Sound effects are turned on while you fish if they are off.' })
	add({ key = 'fishBackground', default = 0, min = 0, max = 100, step = 10, name = 'Music And Ambience Volume', parent = 'fishLoud', percent = true,
		desc = 'Music and ambience while you fish, as a share of their own volume. 0% silences them.' })
	add({ key = 'fishSpeech', default = false, name = 'Turn Speech Down Too', parent = 'fishLoud',
		desc = 'Turn the voices of people and creatures down with the music and ambience while you fish.' })
	add({ key = 'fishLure', default = true, name = 'Lure Reminder',
		desc = 'A line in chat as you cast, when your lure is about to run out or has run out.' })
	add({ key = 'fishRumble', default = false, name = 'Rumble When The Bobber Lands',
		desc = 'Rumble the gamepad once when your bobber lands within reach of the interact key, as strong as Rumble Strength. Only while a gamepad is in use.' })
end

-- the ignore list, with a Remove button for each object on it
do
	local page = 'Sparkle: Ignore List'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk has seen enough mailboxes for one lifetime.' })
	if LISTS then
		add({ list = function() return ns.IgnoreRows() end, name = 'Ignored Objects',
			empty = 'Nothing is ignored. To ignore an object, walk up to it and press the "' .. ns.BINDING .. '" key binding, or type /sparkle ignore.',
			desc = 'Objects and corpses that never sparkle.' })
	end
	add({ button = 'Clear', name = 'Clear Ignore List', click = function() ns.IgnoreClearAsk() end,
		desc = 'Ignored objects never sparkle. To ignore one, walk up to it and press the "' .. ns.BINDING .. '" key binding, or type /sparkle ignore. This button clears the whole list, after asking.' })
end

-- chests and nodes you came near and did not take (Passed.lua)
do
	local page = 'Sparkle: Passed'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk walked past a chest once. Patchwerk does not walk past chests now.' })
	add({ key = 'passed', default = true, name = 'Remember What I Pass',
		desc = 'Remember the chests, herbs and ore that sparkled and that you walked away from without opening or gathering them, and where you were. Nothing leaves your computer.' })
	add({ key = 'passedKinds', default = 'all', name = 'What To Remember', parent = 'passed',
		choices = { { 'all', 'Chests, Herbs And Ore' }, { 'chests', 'Chests Only' }, { 'can', 'Only What I Can Take' } },
		desc = 'Chests Only: herbs and ore you pass are not listed. Only What I Can Take: nothing that is locked or needs more skill than you have. What is listed already stays.' })
	add({ key = 'passedKeep', default = '7', name = 'Keep For', parent = 'passed',
		choices = { { '1', '1 Day' }, { '3', '3 Days' }, { '7', '7 Days' }, { '30', '30 Days' } },
		desc = 'How long what you passed stays on the list.' })
	add({ key = 'passedRoutes', default = true, name = 'Share Herb And Ore Spots With Routes', parent = 'passed',
		desc = 'Give the herbs and ore you pass to Patchwerk Forever: Routes (Thread), so they show on its maps with the ones you have gathered and a gathering run can go to them. The spot is where you stood, a few yards from the node. Needs Routes (Thread) 1.4.0 and Patchwerk Forever 2.9.0 or later.' })
	if LISTS then
		add({ list = function() return ns.PassedRows() end, name = 'Passed',
			empty = 'Nothing passed yet. Chests, herbs and ore that sparkle and that you walk away from are listed here, nearest first.',
			desc = 'What you passed, nearest first. Add To Route puts it on My Route, which Routes (Thread) leads you along and Tracker (Thread) lists.' })
	end
	add({ button = 'Add', name = 'Add All Nearby To My Route', click = function() ns.PassedAll() end,
		desc = 'Put what you passed within 1000 yards on My Route, each time the nearest next, 15 places at most. What you could not take is left out.' })
	add({ button = 'Forget', name = 'Forget Everything Passed', click = function() ns.PassedClear() end,
		desc = 'Empty the list of what you passed.' })
end
-- what you gathered (Tally.lua)
do
	local page = 'Sparkle: Gathered'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk can count to many. Patchwerk has gathered many.' })
	add({ key = 'tally', default = true, name = 'Count What I Gather',
		desc = 'Count the herbs, ore, chests, quest objects, skins and corpses you take, for each of your characters. Nothing leaves your computer.' })
	add({ key = 'tallyFirst', default = true, name = 'Celebrate Firsts', parent = 'tally',
		desc = 'The first time you gather a new kind of herb, ore or chest the burst of light is larger, and a line in chat says so.' })
	if LISTS then
		add({ list = function() return ns.TallyRows() end, name = 'Gathered',
			empty = 'Nothing gathered yet. What you take is counted here, the most first.',
			desc = 'What this character has gathered, the most first.' })
	end
	add({ button = 'Empty', name = 'Empty The Tally', click = function() ns.TallyClearAsk() end,
		desc = 'Begin this character\'s tally again from nothing, after asking. Your other characters keep theirs.' })
end
-- the sparkle fading where it comes over your character
do
	local page = 'Sparkle: Behind My Character'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk is wide. Things hide behind Patchwerk.' })
	add({ key = 'sparkleBehind', default = false, name = 'Fade Behind Character',
		desc = 'Fade the sparkle and name when they overlap your character on screen. Addons cannot draw behind your character, so this approximates it from the camera distance; the sliders below adjust it and the button previews it.' })
	add({ key = 'sparkleBehindLeft', default = 0, min = 0, max = 80, step = 5, name = 'Minimum Opacity', parent = 'sparkleBehind', percent = true,
		desc = 'Opacity of the sparkle when it is directly over your character. 0% hides it.' })
	add({ key = 'sparkleBehindSize', default = 100, min = 40, max = 300, step = 10, name = 'Character Height', parent = 'sparkleBehind', percent = true,
		desc = 'Assumed on-screen height of your character. Increase it for a tall character.' })
	add({ key = 'sparkleBehindMount', default = 160, min = 40, max = 400, step = 10, name = 'Character Height On Mount', parent = 'sparkleBehind', percent = true,
		desc = 'Assumed on-screen height of your character while mounted, used in place of Character Height.' })
	add({ key = 'sparkleBehindWide', default = 50, min = 20, max = 200, step = 10, name = 'Character Width', parent = 'sparkleBehind', percent = true,
		desc = 'Assumed width of your character, in percent of its height.' })
	add({ key = 'sparkleBehindAcross', default = 0, min = -40, max = 40, step = 1, name = 'Horizontal Offset', parent = 'sparkleBehind', percent = true,
		desc = 'Move the fade area left (negative) or right, in percent of screen width. For cameras that keep your character off-center.' })
	add({ key = 'sparkleBehindUp', default = 0, min = -40, max = 40, step = 1, name = 'Vertical Offset', parent = 'sparkleBehind', percent = true,
		desc = 'Move the fade area down (negative) or up, in percent of screen height.' })
	add({ button = 'Show', name = 'Preview Area', click = function() ns.SparkleBehindShow() end,
		desc = 'Show the fade area as an oval. It stays for ten seconds after your last change and for ten seconds after you close the options, so you can compare it with your character. It follows the camera as you zoom.' })
end

-- the wisp that carries what you pick up into your bag (Wisp.lua)
do
	local page = 'Sparkle: Loot Wisps'
	local add = function(def) def.page = page; ns.settings[#ns.settings + 1] = def end
	add({ voice = 'Patchwerk picks a thing up. A little light takes it home to the bag.' })
	add({ key = 'wisp', default = true, name = 'Show Loot Wisps',
		desc = 'When an item goes into your bags, a small wisp of light flies from where it came from to that bag\'s button, and the bag glows as it lands.' })
	add({ key = 'wispWhen', default = 'loot', name = 'Show For', parent = 'wisp',
		choices = { { 'loot', 'Looting And Gathering' }, { 'all', 'Every Item' } },
		desc = 'Looting And Gathering: only items you loot, gather or pick up from an object. Every Item: also items you buy, take from the mail or the bank, trade for or get as a quest reward.' })
	add({ key = 'wispIcon', default = true, name = 'Carry Item Icon', parent = 'wisp',
		desc = 'Show the item\'s icon riding along with the wisp.' })
	add({ key = 'wispCombat', default = false, name = 'Hide In Combat', parent = 'wisp',
		desc = 'Show no wisps while you are in combat.' })
	add({ key = 'wispSize', default = 70, min = 30, max = 160, step = 5, name = 'Size', parent = 'wisp',
		desc = 'Size of the wisp.' })
	add({ key = 'wispSpeed', default = 100, min = 50, max = 250, step = 10, name = 'Speed', parent = 'wisp', percent = true,
		desc = 'How fast the wisp flies. At 100% it takes a little under a second.' })
	add({ key = 'wispColour', default = 'kind', name = 'Color Mode', parent = 'wisp',
		choices = { COLOR_MODES[1], { 'quality', 'By Item Quality' }, COLOR_MODES[2] },
		desc = 'By Object Type: like the sparkle of the object or corpse it came from (green from an herb, orange from ore, and so on). By Item Quality: the item\'s quality color (green, blue, purple), and quest items in the Quest Objects color. Single Color: one color for all. An item whose origin or quality is not known uses the single color.' })
	add({ key = 'wispFixed', colour = true, default = 'ffffe680', name = 'Wisp Color', parent = 'wisp',
		desc = 'Color of the wisp when Color Mode is Single Color, or when the item\'s origin or quality is not known.' })
	add({ key = 'wispRare', default = true, name = 'Celebrate Rare Loot', parent = 'wisp',
		desc = 'A Rare item or better flies with a bigger wisp, and the bag flares as it lands.' })
	add({ key = 'wispJunk', default = false, name = 'Skip Poor Items', parent = 'wisp',
		desc = 'No wisp for gray items.' })
	add({ key = 'wispName', default = false, name = 'Show Item Name', parent = 'wisp',
		desc = 'The item\'s name rises over your bag as its wisp lands, in the color of its quality.' })
	add({ key = 'wispRoom', default = true, name = 'Warn When Bags Are Nearly Full', parent = 'wisp',
		desc = 'With three or fewer free slots left, how many is said over your bag as a wisp lands.' })
	add({ key = 'wispRareSound', default = 'none', name = 'Rare Loot Sound', choices = ns.SOUNDS, parent = 'wisp',
		desc = 'A sound the game plays when a Rare item or better flies to your bag.' })
	add({ key = 'wispTail', default = 'specks', name = 'Tail', parent = 'wisp',
		choices = { { 'specks', 'Specks' }, { 'stardust', 'Stardust' }, { 'none', 'None' } },
		desc = 'What the wisp leaves behind it: a few specks, a wider trail of twinkling stars, or nothing.' })
	add({ key = 'wispStraight', default = false, name = 'Fly Straight', parent = 'wisp',
		desc = 'The wisp flies to the bag in a straight line, not in a curve. (With Reduce Motion on the first page nothing flies: only the bag glows.)' })
	add({ key = 'wispTo', default = 'bag', name = 'Land At', parent = 'wisp',
		choices = { { 'bag', 'The Bag\'s Button' }, { 'right', 'Bottom Right Corner' }, { 'middle', 'Bottom Middle' }, { 'left', 'Bottom Left Corner' } },
		desc = 'Where wisps land. For an interface without a bag bar, or with one somewhere else.' })
	add({ key = 'wispMoney', default = true, name = 'Coins Fly To Your Bag', parent = 'wisp',
		desc = 'Money you loot flies to your backpack as a small gold wisp.' })
	add({ key = 'wispQuest', default = true, name = 'Quest Items Fly To The Tracker', parent = 'wisp',
		desc = 'A quest item you loot flies to its quest in the quest tracker (Tracker (Thread)\'s, or the game\'s) in place of your bag, and the quest\'s line lights up as its count goes up.' })
	add({ button = 'Test', name = 'Preview Wisp', click = function() ns.WispTest() end,
		desc = 'Send a wisp from the middle of the screen to your backpack.' })
end

---------------------------------------------------------------------------
-- /sparkle
---------------------------------------------------------------------------
local function Help()
	ns.Print('Sparkle commands (/sparkle or /pfs):')
	ns.Print('  /sparkle on, /sparkle off: turn sparkles on or off')
	ns.Print('  /sparkle status: show the targeted object or corpse, and why it does or does not sparkle')
	ns.Print('  /sparkle check: nothing sparkles? This goes through everything that could be in the way')
	ns.Print('  /sparkle ignore: add the targeted object to the ignore list')
	ns.Print('  /sparkle undo: take the last ignore back')
	ns.Print('  /sparkle list: show the ignore list')
	ns.Print('  /sparkle clear: clear the ignore list')
	ns.Print('  /sparkle wisp: preview a loot wisp, and say whether they are shown')
	ns.Print('  /sparkle passed: list the chests, herbs and ore you passed, nearest first')
	ns.Print('  /sparkle passed route: add the nearest chest you passed to My Route')
	ns.Print('  /sparkle passed all: add everything you passed nearby to My Route')
	ns.Print('  /sparkle look 1: use saved look 1, 2 or 3 (/sparkle look save 1 keeps the looks you have now)')
	ns.Print('  /sparkle today: what you gathered since you logged in')
	ns.Print('  /sparkle debug: show the game settings, professions and tooltip Sparkle reads, for a bug report')
	ns.Print('  /sparkle config: open the options')
end

SLASH_PATCHWERKFOREVER_SPARKLE1 = '/sparkle'
SLASH_PATCHWERKFOREVER_SPARKLE2 = '/pfs'
SlashCmdList.PATCHWERKFOREVER_SPARKLE = function(text)
	local word, rest = (text or ''):lower():match('^%s*(%S*)%s*(.-)%s*$')
	if word == 'ignore' and rest ~= '' then
		word = rest                                   -- (/sparkle ignore undo, as it was under the route planner)
	end
	-- ('say' and 'sparkle' are the older words for status)
	if word == 'on' or word == 'off' then
		ns.Try('sparkle', ns.SparkleSwitch, word == 'on')
	elseif word == 'status' or word == 'say' or word == 'sparkle' then
		ns.Try('sparkle', ns.SparkleSay)
	elseif word == 'check' then
		ns.Try('sparkle', ns.SparkleCheck)
	elseif word == 'debug' then
		ns.Try('sparkle', ns.SparkleDebug)
	elseif word == 'ignore' then
		ns.Try('ignore', ns.IgnoreThis)
	elseif word == 'undo' then
		ns.Try('ignore', ns.IgnoreUndo)
	elseif word == 'list' then
		ns.Try('ignore', ns.IgnoreSay)
	elseif word == 'clear' then
		ns.Try('ignore', ns.IgnoreClear)
	elseif word == 'wisp' or word == 'wisps' then
		ns.Try('the loot wisp', ns.WispSay)
	elseif word == 'look' or word == 'looks' then
		local save, slot = rest:match('^(save)%s+(%d)$')
		slot = tonumber(slot or rest:match('^(%d)$'))
		if not slot or slot < 1 or slot > 3 then
			ns.Print('Type /sparkle look 1, 2 or 3 to use a saved look, or /sparkle look save 1, 2 or 3 to keep the looks you have now.')
		else
			ns.Try('the saved looks', save and ns.LookSave or ns.LookUse, slot)
		end
	elseif word == 'today' or word == 'tally' then
		ns.Try('the tally', ns.TallySay)
	elseif word == 'passed' then
		if rest == 'all' then
			ns.Try('what you passed', ns.PassedAll)
		elseif rest == 'route' then
			ns.Try('what you passed', ns.PassedRoute)
		elseif rest == 'clear' or rest == 'forget' then
			ns.Try('what you passed', ns.PassedClear)
		else
			ns.Try('what you passed', ns.PassedSay)
		end
	elseif word == 'config' or word == 'settings' or word == 'options' then
		if not ns.OpenSettings() then
			ns.Print(InCombatLockdown() and 'Options cannot be opened in combat.'
				or 'Options are under Options > AddOns > Patchwerk Forever > Sparkle (Thread).')
		end
	else
		Help()
	end
end

-- For key and gamepad bindings (Bindings.xml). The binding adds the targeted object to the ignore
-- list, or takes it off again when it is already there.
BINDING_HEADER_PATCHWERKFOREVER_SPARKLE = ns.TITLE
BINDING_NAME_PATCHWERKFOREVER_SPARKLE_IGNORE = ns.BINDING
BINDING_NAME_PATCHWERKFOREVER_SPARKLE_SWITCH = 'Turn Sparkles On Or Off'
function PatchwerkForever_Thread_Sparkle_Switch() ns.Try('sparkle', ns.SparkleSwitch) end
BINDING_NAME_PATCHWERKFOREVER_SPARKLE_ROUTE = 'Nearest Passed Chest To My Route'
function PatchwerkForever_Thread_Sparkle_Route() ns.Try('what you passed', ns.PassedRoute) end
BINDING_NAME_PATCHWERKFOREVER_SPARKLE_SAY = 'Say What Is In Front Of Me'
function PatchwerkForever_Thread_Sparkle_Say() ns.Try('sparkle', ns.SparkleTell) end
function PatchwerkForever_Thread_Sparkle_Ignore() ns.Try('ignore', ns.IgnoreToggle) end
