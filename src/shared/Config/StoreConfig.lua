-- What is sold for Robux (owner, 2026-11-22: "let us start bringing in donations for Robux"; the list, the prices and
-- every word agreed on 2026-11-23). Id is the Roblox id of the game pass or the developer product: 0 until it is
-- created, and a thing with no id is neither shown nor sold. Price is what the buttons say; Roblox charges what the
-- product itself is set to, so the two are kept the same.
--   Passes    for ever. DoubleCoins: the farm earns Mult times as much (ZombieService.Bonus - so the heap left
--             offline, the kill rewards and the coin packs grow with it). DoubleTraining: the treadmill gives Mult
--             times the speed and the hearts (RoadRules.Rate).
--   Products  bought any number of times. Coins*: zombucks worth Seconds of the farm's income as it is at that
--             moment, never under Min. Revive: one rising in a boss fight (below), kept in stock if bought ahead.
--   The upgrade boards' own products (one upgrade without zombucks) are InterfaceConfig.Products.
-- Added on 2026-11-23 (owner: "a donation for faster grave growth?", "sell donation packs - offers limited in
-- time"; the forms, names, prices and words agreed the same day):
--   DoubleGrowth  a pass: graves grow in half the time (GraveService.Time).
--   GrowAll       every planted grave ripens at once. Not offered while nothing is growing; a receipt that still
--                 finds nothing growing is kept for the next graves planted (d.growCredit).
--   StarterPack, WeekendPack  packs: zombucks as a coin pack's (Seconds, Min), Revives risings, Case - one skin
--                 out of that skin case, spun at once. Offer says when a pack is sold: First - that many seconds
--                 from the player's first visit, once ever; Weekend - on Saturday and Sunday, once a weekend.
--                 Roblox has no timers of its own: the clock is ours (StoreRules.OfferEnd), and a pack off its
--                 offer is neither shown nor prompted.
-- Weekend: Epoch is a Saturday midnight UTC (1970-01-03) the weeks are counted from, Length the weekend's seconds,
-- Shift moves its start (3600*3 would start it at midnight Moscow time); Check - how often the server looks whether
-- an offer began or ended.
-- Revive: a fighter of a shut arena whose hearts run out is not sent to the gate at once - they lie where they fell
-- for Window seconds, nothing can hurt them, and a window offers to get up with full hearts (from stock, or bought
-- there and then: the wait is stretched to Prompt seconds while Roblox's purchase window is open). Up again,
-- nothing hurts them for Immune seconds. Giving up, or the time running out, sends them to the gate as before.
return {
 Passes={
  DoubleCoins={Id=2093844994,Price=199,Mult=2,Icon="hudZombucks"},
  DoubleTraining={Id=2094012944,Price=149,Mult=2,Icon="hudSpeed"},
  DoubleGrowth={Id=2092603309,Price=149,Mult=2,Icon="modal_grave_Golden"},
 },
 PassOrder={"DoubleCoins","DoubleTraining","DoubleGrowth"},
 Products={
  CoinsS={Id=3735058090,Price=29,Seconds=1800,Min=5000,Icon="hudZombucks"},
  CoinsM={Id=3735058135,Price=79,Seconds=10800,Min=30000,Icon="hudZombucks"},
  CoinsL={Id=3735058176,Price=199,Seconds=43200,Min=150000,Icon="hudZombucks"},
  Revive={Id=3735058214,Price=19,Icon="hudHeart",Revives=1},
  GrowAll={Id=3735188029,Price=29,Icon="modal_grave_Stone",Grow=true},
  StarterPack={Id=3735188068,Price=99,Icon="modal_skinCase",Seconds=21600,Min=60000,Revives=3,Case="SkinCase",Offer={First=172800}},
  WeekendPack={Id=3735188132,Price=149,Icon="hudZombucks",Seconds=43200,Min=150000,Revives=5,Offer={Weekend=true}},
 },
 ProductOrder={"StarterPack","WeekendPack","CoinsS","CoinsM","CoinsL","GrowAll","Revive"},
 Weekend={Epoch=172800,Length=172800,Shift=0,Check=20},
 Revive={Window=10,Prompt=90,Paid=20,Immune=3},
}
