-- Shared interval boundaries for visuals, spawning and location notifications.
-- Order and look follow the owner's reference: each location darker than the one before.
local P=require(script.Parent.RoadProgression)
-- The road reskin (owner, 2026-11-15; art/road-reskin-screenshot-concepts-v5): dark forest, backrooms, abandoned city,
-- abandoned village (a little darker than its first draft), Parasitown, abandoned cave (the blood mine, kept readable:
-- mid grey-brown stone, red only in accents).
local themes={
 {Name="roadDarkForest",Floor="3E4A35",Path="7A5838",Wall={"A49DB5","9890AA","AEA7BE"},Cap="6E6390",Fog="8FA090",Density=.1},
 {Name="roadBackrooms",Floor="C9B27A",Path="DCCB98",Wall={"D8C46A","CDB95E","E0CD78"},Cap="B39A3E",Fog="E8DCA0",Density=.06},
 {Name="roadCity",Floor="6E6E6C",Path="7A7A78",Wall={"B8B8B4","ACACA8","C2C2BE"},Cap="8E8E8A",Fog="B8BCC0",Density=.08},
 {Name="roadVillage",Floor="8C7A63",Path="A8957A",Wall={"C2B092","B5A385","CBBB9E"},Cap="7E6248",Fog="CDB394",Density=.08},
 {Name="roadParasitown",Floor="8E8C8C",Path="B3B1B1",Wall={"5A5456","4E484A","625C5E"},Cap="6E1E24",Fog="A08A8E",Density=.1},
 {Name="roadCave",Floor="6D5D62",Path="95868A",Wall={"7A6E72","6E6266","84787C"},Cap="5A4A4E",Fog="9C8A8F",Density=.1},
 -- The six locations of 2026-11-18 (art/road-concepts-expansion-v1, built from art/road-expansion-kit-v1): Kit is the
 -- prefix of the location's pieces in ReplicatedStorage.ArtModels (RoadArt lays its floor, facades, props and arena).
 {Name="roadPrison",Kit="SC",Floor="6F757D",Path="8A9098",Wall={"4A5058","424850","525860"},Cap="E0862E",Fog="9AA0A8",Density=.08},
 {Name="roadMall",Kit="TC",Floor="B3A698",Path="D9C9A8",Wall={"3E6E6A","366460","467672"},Cap="2E5C58",Fog="C8C0B4",Density=.06},
 {Name="roadPizzeria",Kit="PZ",Floor="8A6A58",Path="E3CFA3",Wall={"8E2F2F","822727","9A3737"},Cap="5E1E1E",Fog="C9A08A",Density=.07},
 {Name="roadZoo",Kit="ZO",Floor="B8905E",Path="DCC08A",Wall={"6E6A4A","646042","78744F"},Cap="4E5A34",Fog="CDB98A",Density=.07},
 {Name="roadRift",Kit="IR",Floor="6E6684",Path="9A90B0",Wall={"5A5272","504868","645C7C"},Cap="8E7AD0",Fog="8E86A8",Density=.1},
 {Name="roadSpace",Kit="DS",Floor="56627A",Path="6E7C96",Wall={"3A4458","323C50","424C60"},Cap="5AD0E8",Fog="2A3348",Density=.12},
}
for i,d in P.Districts do
 local t=themes[i];t.From=d.From;t.To=d.To;t.At=d.From+30;t.RecommendedSpeed=d.RecommendedSpeed
 t.Arena=d.Arena;t.ArenaFrom=d.ArenaFrom;t.ArenaTo=d.ArenaTo;t.Index=i
 t.Title="location"..d.Id
 t.Emoji=({DarkForest="🌑",Backrooms="💡",City="🏙️",Village="🏚️",Parasitown="🦠",Cave="⛏️",Prison="🔒",Mall="🛒",Pizzeria="🍕",Zoo="🦁",Rift="🌀",Space="🚀"})[d.Id]
end
return {StudTexture='rbxassetid://124290005827914',StudTile=4,Districts=themes}
