-- How a two-legged monster walks (owner, 2026-11-18: "all the humanoid mobs have the same movement animation - I
-- would like some variety"). Until then every biped swung its legs and arms by one sine, family to family differing
-- only in how wide. A family has a gait now, and a gait shapes the whole stride: when each leg goes and how high it
-- lifts, how the body bobs, rolls, leans and crouches, what the arms do with it. Both animators read it: the road's
-- monsters and bosses (MutantAnimation) and the farm's (ZombieVisuals). Four-legged and floating ones keep their own.
--   run      the plain one: legs opposite, arms against them
--   prowl    low and reaching: a deep crouch, long steps that linger at each end, arms held low
--   scuttle  quick little steps, two to the usual one, shoulders shivering
--   shamble  one leg leads, the other is dragged behind; the body tips over the dragging side
--   limp     a long step on the good leg, a quick one on the bad; it dips on the bad side
--   lope     both legs nearly together, a bounding gallop upright, the arms thrown forward with it
--   bound    hops: both legs at once, a real time in the air, arms up on each hop
--   stalk    tall and stiff: slow long strides, hardly a bob, the arms nearly still
--   glide    the feet barely move under it: it slides along, upright
--   stomp    knees high and feet slammed down, rocking wide from side to side, leaning back
--   sprint   flat out: long strides, a deep lean, arms pumping
local G = {}
G.Family = {
	Deer = "run", Stalker = "prowl", Verity = "scuttle", Parasite = "shamble", CaveDweller = "lope",
	SirenHead = "stalk", Cultist = "glide", Mimic = "bound", HoodedStranger = "glide", Slenderman = "stalk",
	Slendrina = "scuttle", Granny = "limp", Grandfather = "stomp", AssimilatedAdventurer = "sprint",
	BuckshotDealer = "glide",
	PaleWatcher = "stalk", PaleGrinner = "shamble", Longfinger = "prowl", -- (2026-11-18; the Crawler is four-legged, the Grin floats)
	Shackler = "stomp", Mannequin = "stalk", Doughboy = "bound", Twinfang = "lope", Riftling = "glide", Hollownaut = "shamble", Starmite = "scuttle", -- (2026-11-23)
}
function G.Of(family)
	return G.Family[family] or "run"
end
local sin, cos, abs, max = math.sin, math.cos, math.abs, math.max
-- One moment of the stride at phase p (radians; a full stride is 2*pi). Returns, in this order:
--   legL, legR    each hip's swing, as a share of the family's own leg swing (forward is positive)
--   liftL, liftR  how far each foot is lifted, as a share of the family's own lift
--   bob           the body's rise, as a share of the family's own bob
--   roll          side roll of the body, radians (on top of the family's sway)
--   lean          forward lean added, radians
--   crouch        how low it carries itself, 0 to 1
--   armL, armR    each arm's swing, as a share of the family's own arm swing
function G.Sample(style, p)
	local s, c = sin(p), cos(p)
	if style == "prowl" then
		local e = sin(p + 0.4 * sin(2 * p))
		return 1.3 * e, -1.3 * e, max(0, c) * 1.7, max(0, -c) * 1.7, 0.3 * abs(s), 0.07 * s, 0.22, 0.7, -0.35 * e, 0.35 * e
	elseif style == "scuttle" then
		local s2, c2 = sin(2 * p), cos(2 * p)
		return 0.55 * s2, -0.55 * s2, max(0, c2) * 0.6, max(0, -c2) * 0.6, 0.4 * abs(s2), 0.05 * sin(3 * p), 0.1, 0.2, -0.5 * s2, 0.5 * s2
	elseif style == "shamble" then
		return 1.05 * s, -0.35 * s - 0.3, max(0, c) * 1.1, 0, 0.7 * max(0, s), 0.13 * s - 0.05, 0.12, 0.15, -0.3 * s + 0.25, 0.2 * s + 0.35
	elseif style == "limp" then
		local e = sin(p + 0.7 * sin(p))
		return e, -0.55 * e, max(0, cos(p + 0.7 * sin(p))) * 1.2, max(0, -c) * 0.35, abs(e) * (e > 0 and 1 or 0.35), 0.1 * e + 0.05, 0.1, 0.1, -0.7 * e, 0.4 * e
	elseif style == "lope" then
		local a, b = s, sin(p - 0.75)
		local up = max(0, sin(p - 0.35))
		return 1.1 * a, 1.1 * b, max(0, c) * 1.3, max(0, cos(p - 0.75)) * 1.3, 1.6 * up, 0.04 * s, 0.25, 0.3, -1.1 * sin(p - 0.35), -1.1 * sin(p - 0.35)
	elseif style == "bound" then
		local up = max(0, s)
		return 0.75 * s, 0.75 * s, up * 0.9, up * 0.9, 2.2 * up, 0, 0.05 - 0.15 * up, 0.25 * max(0, -s), 1.2 * up, 1.2 * up
	elseif style == "stalk" then
		local e = (s >= 0 and 1 or -1) * abs(s) ^ 0.7
		return 1.35 * e, -1.35 * e, max(0, c) * 0.6, max(0, -c) * 0.6, 0.2 * abs(s), 0.03 * s, -0.04, 0, -0.18 * s, 0.18 * s
	elseif style == "glide" then
		return 0.3 * s, -0.3 * s, 0, 0, 0.1 * abs(s), 0.015 * s, 0.02, 0, -0.1 * s, 0.1 * s
	elseif style == "stomp" then
		return 0.9 * s, -0.9 * s, max(0, c) ^ 0.5 * 2.3, max(0, -c) ^ 0.5 * 2.3, abs(s) ^ 3 * 1.7, 0.16 * s, -0.08, 0, -0.55 * s, 0.55 * s
	elseif style == "sprint" then
		return 1.45 * s, -1.45 * s, max(0, c) * 1.4, max(0, -c) * 1.4, 0.8 * abs(s), 0.04 * s, 0.32, 0.1, -1.5 * s, 1.5 * s
	end
	return s, -s, max(0, c), max(0, -c), abs(s), 0, 0, 0, -s, s
end
return G
