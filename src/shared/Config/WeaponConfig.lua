return {
 Version=11, Order={"Deagle","Uzi","AK","MP5","M4","Pump","M249","AWP","Double","Magnum","Groza","SCAR","Minigun"}, ActionInterval=.15,
 -- How fast a gun may fire, as the server counts it (owner, 2026-11-23: "30 to 50 percent of the bullets go nowhere,
 -- or it does not shoot at all"). Shots leave the client evenly but arrive in bunches - the network, and a server
 -- busy with a pack of monsters - and the server refused every shot that came sooner after the last than the gun's
 -- rate allows (15 ms of grace), and before that any request within 35 ms of the last: measured in Studio, 58 of
 -- 145 shots of an AK thrown away, each already drawn and counted off the magazine on the client; an upgraded pair
 -- of M4s fires every 28 ms and lost every second shot whatever the network. Now a gun's shots are counted on a
 -- schedule: each moves the time of the next on by one interval, and a shot is taken if it comes no more than
 -- RateSlack seconds ahead of that - so a bunch goes through and the rate over any stretch stays the gun's own.
 -- RequestsPerSecond: more fire requests than that in a second are not looked at (a flood).
 RateSlack=.25, RequestsPerSecond=120,
 AutoAimAngle=55, AimWarmup=.15, UpperBodyYaw=1.2, -- radians the torso twists toward a target before the whole body turns
 PoseHold=1.2, TargetScan=.08, TracerSeconds=.09, AimLimit=1000000,
 -- A shot is counted as its shooter saw it (owner, 2026-11-23: "with monsters close 30 to 50 percent of the bullets
 -- go nowhere, or it does not shoot at all"). The server knows a runner's place a tenth to a quarter of a second
 -- late - 10 to 27 studs at 107 studs a second, with guns that reach 32 to 46 - so a ray drawn from where the
 -- server had the shooter flew past a monster at their side, started inside it, or found it "out of range". Now the
 -- client names the monster it shot at and where it stood itself; the server takes that picture if it is near
 -- enough its own - the shooter within Origin studs + Seconds of their run, the monster within Target studs +
 -- Seconds of its own (Dash studs a second for one mid-charge) - and counts every pellet against the monster's
 -- hitbox where the shooter saw it (Pad studs wider), the map's walls still in the way. Anything else, and the
 -- pellets that miss, go by the server's own picture as before.
 -- CloseAim: within that many studs the gun fires whichever way the body faces (a monster circling at arm's length
 -- turned faster than the body could, and the gun kept silent).
 Lag={Origin=8,Target=8,Seconds=.5,Dash=200,Pad=.5},CloseAim=12,
 GuardWeapons={Pajama="Deagle",Gardener="Deagle",Postman="Deagle",Skater="Deagle",Pirate="AK",Cowboy="AK",Knight="M4",DJ="M4",King="M4",Astronaut="M4",Dragon="AWP"},
 Deagle={Price=0,Damage=20,Pellets=1,FireRate=2.5,Range=32,Spread=1,Magazine=7,Reload=1.3,Automatic=false,Recoil=.65,Muzzle=Vector3.new(0,.15,-1.17),Color=Color3.fromHex("B9C5CE")},
 AK={Price=25000,Damage=7,Pellets=1,FireRate=9,Range=42,Spread=3,Magazine=30,Reload=2,Automatic=true,Recoil=.35,Muzzle=Vector3.new(0,.13,-1.77),Color=Color3.fromHex("956B45")},
 M4={Price=150000,Damage=8,Pellets=1,FireRate=11,Range=46,Spread=2,Magazine=30,Reload=1.8,Automatic=true,Recoil=.3,Muzzle=Vector3.new(0,.15,-1.77),Color=Color3.fromHex("536A65")},
 -- (2026-11-23, owner: "the second gun to open: the Uzi instead of the double barrel" - the two changed places in
 -- Order and Unlock, and their strength with them: the Uzi is the first automatic, between the Deagle and the AK
 -- (about 37 damage a second through a whole magazine and its reload; it was 70); the double barrel, now the gun
 -- of location 7, hits as hard as that place asks - 128 a shot, about 73 a second kept up)
 Double={ArtAsset="GunDouble",Price=10000,Damage=16,Pellets=8,FireRate=1.8,Range=24,Spread=8,Magazine=2,Reload=2.4,Automatic=false,Recoil=1.1,Muzzle=Vector3.new(0,.192,-2.293),Color=Color3.fromHex("AE8155")},
 MP5={ArtAsset="GunMP5",Price=75000,Damage=6,Pellets=1,FireRate=12,Range=34,Spread=3.5,Magazine=30,Reload=1.65,Automatic=true,Recoil=.25,Muzzle=Vector3.new(0,.174,-1.747),Color=Color3.fromHex("76889C")},
 Pump={ArtAsset="GunPump",Price=350000,Damage=14,Pellets=8,FireRate=1.05,Range=29,Spread=6,Magazine=6,Reload=2.8,Automatic=false,Recoil=1.2,Muzzle=Vector3.new(0,.204,-2.352),Color=Color3.fromHex("B97A4A")},
 M249={ArtAsset="GunM249",Price=650000,Damage=10,Pellets=1,FireRate=10,Range=43,Spread=4,Magazine=100,Reload=4.2,Automatic=true,Recoil=.5,Muzzle=Vector3.new(0,.205,-2.322),Color=Color3.fromHex("939861")},
 -- Guns are no longer bought (owner, 2026-11-13: "not for money, but for hunting the ruins' monsters"): each one comes
 -- free once you have killed Kills monsters in the location numbered Location (RoadProgression). Price is unused.
 -- The tutorial's last step (owner, 2026-11-15): the gunsmith hands this one over for free, before its kills.
 TutorialGun="Uzi",
 Unlock={Uzi={Location=1,Kills=15},AK={Location=2,Kills=25},MP5={Location=3,Kills=35},M4={Location=4,Kills=45},Pump={Location=5,Kills=55},M249={Location=6,Kills=70},AWP={Location=6,Kills=150},
  Double={Location=7,Kills=80},Magnum={Location=8,Kills=90},Groza={Location=9,Kills=100},SCAR={Location=10,Kills=110},Minigun={Location=12,Kills=150}},
 -- Five more guns (owner, 2026-11-18: "new weapons" - art/weapon-models-01), earned in the six new locations
 -- (7-12). Their models are ReplicatedStorage.ArtModels Gun<Id> (art/roblox-import-v1/guns).
 Uzi={ArtAsset="GunUzi",Price=0,Damage=5,Pellets=1,FireRate=12,Range=30,Spread=4,Magazine=28,Reload=1.4,Automatic=true,Recoil=.22,Muzzle=Vector3.new(0,.2,-1.85),Color=Color3.fromHex("7C8A9C")},
 Magnum={ArtAsset="GunMagnum",Price=0,Damage=75,Pellets=1,FireRate=1.7,Range=52,Spread=.8,Magazine=6,Reload=2.2,Automatic=false,Recoil=1.3,Muzzle=Vector3.new(0,.24,-1.66),Color=Color3.fromHex("C9CED6")},
 Groza={ArtAsset="GunGroza",Price=0,Damage=15,Pellets=1,FireRate=10,Range=46,Spread=2.5,Magazine=30,Reload=1.9,Automatic=true,Recoil=.35,Muzzle=Vector3.new(0,.16,-1.6),Color=Color3.fromHex("8A5A4A")},
 SCAR={ArtAsset="GunSCAR",Price=0,Damage=20,Pellets=1,FireRate=9,Range=52,Spread=1.8,Magazine=30,Reload=2,Automatic=true,Recoil=.4,Muzzle=Vector3.new(0,.14,-2.25),Color=Color3.fromHex("C2A075")},
 Minigun={ArtAsset="GunMinigun",Price=0,Damage=12,Pellets=1,FireRate=22,Range=46,Spread=5,Magazine=200,Reload=5,Automatic=true,Recoil=.2,Muzzle=Vector3.new(0,.04,-2.71),Color=Color3.fromHex("9AA57A")},
 -- Paired guns - the second lap (owner, 2026-11-18: "the chance to take 2 weapons; let it be cyclic: first you
 -- open the main list of guns, then you can open the paired gun"; asked what it means: "two of the same gun").
 -- Once every gun of Order is owned, the list starts over for the pairs: the starting gun's pair comes at once, every
 -- other with its own Unlock kills counted anew from that moment (d.dualKills, WeaponRules.EarnedDual). A pair is one
 -- gun in each hand firing in turn: FireRate and Magazine times these, the reload that much longer. It shares its
 -- gun's upgrades and skin.
 -- 2026-11-23 (owner: "bring back the chance to take 2 weapons, it seems to have got lost"): it had not, but it lay
 -- behind all thirteen guns, the last of them in location 12. Now a gun's pair comes together with the gun Ahead
 -- places further down the list (the Deagle's with the Pump, the Uzi's with the M249 ...), if the gun itself is
 -- owned; only the last Ahead guns, which have no such gun, keep the second lap. The gunsmith shows the pair of
 -- every gun you own, with what it still takes. WeaponRules.DualNeed, EarnedDual.
 Dual={FireRate=2,Magazine=2,Reload=1.25,Ahead=5},
 AWP={Price=1000000,Damage=90,Pellets=1,FireRate=.7,Range=75,Spread=.3,Magazine=5,Reload=3,Automatic=false,Recoil=1.2,Muzzle=Vector3.new(0,.18,-2.32),Color=Color3.fromHex("4D704C")},
}
