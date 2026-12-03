-- The Robux store (Config.StoreConfig, StoreRules): which passes a player owns, the purchase prompts, the receipts.
-- Money is only ever given here, on Roblox's own word: a pass by UserOwnsGamePassAsync and the purchase-finished
-- event, a product by ProcessReceipt (InterfaceService hands every receipt here first; the upgrade boards' are its own).
local RS=game:GetService("ReplicatedStorage");local MPS=game:GetService("MarketplaceService");local Players=game:GetService("Players")
local C=require(RS.Shared.Config.StoreConfig);local Rules=require(RS.Shared.StoreRules)
local D=require(script.Parent.DataService)
local St={Busy={},Times={},Shift=0}
local rem
local function notice(p,key,args) rem.Notice:FireClient(p,key,args) end
-- The store's clock: os.time (Shift: Studio's /storetime moves it, to look at a pack's offer on any day).
function St.Now() return os.time()+St.Shift end
-- What the client draws by: the passes owned, the risings in stock, until when each time-limited pack is on offer
-- (Offer_<Key>: the moment by the server's clock, which the client counts down to; nil - not on offer).
function St.Push(p)
 local d=D.Profiles[p];if not d then return end
 for key in C.Passes do local has=Rules.Has(d,key);if p:GetAttribute("Pass_"..key)~=has then p:SetAttribute("Pass_"..key,has) end end
 if p:GetAttribute("Revives")~=(d.revives or 0) then p:SetAttribute("Revives",d.revives or 0) end
 local now=St.Now()
 for key,product in C.Products do
  if product.Offer then
   local ends=Rules.OfferEnd(d,key,now);if ends then ends-=St.Shift end
   if p:GetAttribute("Offer_"..key)~=ends then p:SetAttribute("Offer_"..key,ends) end
  end
 end
end
local function refresh(p)
 St.Push(p)
 require(script.Parent.InterfaceService).Refresh(p)
 if St.PushState then St.PushState(p) end
end
St.Refresh=refresh
-- On joining: ask Roblox which passes are owned (it may have been bought on the site, or refunded).
function St.Join(p)
 local d=D.Profiles[p];if not d then return end
 St.Push(p)
 task.spawn(function()
  for key,pass in C.Passes do
   if pass.Id>0 then
    local ok,owns=pcall(MPS.UserOwnsGamePassAsync,MPS,p.UserId,pass.Id)
    if ok and p.Parent and D.Profiles[p]==d then d.passes[key]=owns==true or nil end
   end
  end
  if p.Parent and D.Profiles[p]==d then refresh(p) end
 end)
end
local function passOf(id) for key,pass in C.Passes do if pass.Id>0 and pass.Id==id then return key end end end
local function productOf(id) for key,product in C.Products do if product.Id>0 and product.Id==id then return key end end end
-- What a paid purchase gives, once per purchase id (Rules.Grant), with all that the world shows for it: the
-- zombucks flying in, the graves ripening, the pack's skin case spinning. nil: it was given before.
function St.Give(p,d,purchaseId,key)
 local got=Rules.Grant(d,purchaseId,key,require(script.Parent.ZombieService).Income(d,true),St.Now(),math.random())
 if not got then return nil end
 local Analytics=require(script.Parent.AnalyticsTracker)
 if got.coins then
  Analytics.Economy(p,got.coins,d.coins,"Store"..key)
  local plot=require(script.Parent.PlotService).Assigned[p]
  if plot then RS.Remotes.EconomyFX:FireClient(p,got.coins,"income",plot.Base.Position) end
 end
 if got.grow then require(script.Parent.GraveService).GrowAll(p,d) end
 if got.case then
  if got.case.refund>0 then Analytics.Economy(p,got.case.refund,d.coins,"StoreCaseRefund") end
  require(script.Parent.WeaponService).Push(p)
  RS.Remotes.SkinCaseOpened:FireClient(p,got.case)
 end
 notice(p,"storeThanks")
 return got
end
-- A product's receipt. nil: not a store product (the caller's own); otherwise the decision.
function St.Receipt(receipt)
 local key=productOf(receipt.ProductId);if not key then return nil end
 local decision=Enum.ProductPurchaseDecision
 local p=Players:GetPlayerByUserId(receipt.PlayerId);local d=p and D.Profiles[p]
 if not d or St.Busy[p] then return decision.NotProcessedYet end
 St.Busy[p]=true
 local ok,saved=pcall(function()
  St.Give(p,d,receipt.PurchaseId,key)
  -- (a failed save keeps the grant in memory; the receipt comes again and saves it without giving twice)
  return D.Save(p)==true
 end)
 St.Busy[p]=nil
 if key=="Revive" then require(script.Parent.RoadService).ReviveBought(p) end
 if p.Parent then refresh(p) end
 return ok and saved and decision.PurchaseGranted or decision.NotProcessedYet
end
function St.Action(p,op,key)
 local d=D.Profiles[p];if not d then return false end
 if op=="pass" then
  local pass=C.Passes[key];if not pass or pass.Id<=0 or Rules.Has(d,key) then return false end
  MPS:PromptGamePassPurchase(p,pass.Id);return true
 elseif op=="product" then
  local product=C.Products[key];if not product or product.Id<=0 then return false end
  -- (a pack whose time is up or that was bought already; "Grow All Now" with nothing growing: nothing is asked for)
  if not Rules.OnSale(d,key,St.Now()) then St.Push(p);return false end
  if product.Grow and require(script.Parent.GraveService).Growing(d)==0 then return false end
  if key=="Revive" then require(script.Parent.RoadService).RevivePrompted(p) end
  MPS:PromptProductPurchase(p,product.Id);return true
 elseif op=="revive" then return require(script.Parent.RoadService).Revive(p)
 elseif op=="giveUp" then return require(script.Parent.RoadService).GiveUp(p) end
 return false
end
-- Whether a rising can be had at all: the product exists (or this is Studio, where /revives stands in for it).
function St.RevivesSold() return C.Products.Revive.Id>0 or game:GetService("RunService"):IsStudio() end
function St.Init(pushState)
 rem=RS.Remotes;St.PushState=pushState
 local action=Instance.new("RemoteEvent");action.Name="StoreAction";action.Parent=rem
 action.OnServerEvent:Connect(function(p,op,key,...)
  if select("#",...)>0 or type(op)~="string" or #op>12 or (key~=nil and (type(key)~="string" or #key>24)) then return end
  local now=os.clock();if now-(St.Times[p] or -math.huge)<.3 then return end;St.Times[p]=now
  St.Action(p,op,key)
 end)
 MPS.PromptGamePassPurchaseFinished:Connect(function(p,id,bought)
  local key=passOf(id);local d=D.Profiles[p]
  if not key or not d or not bought then return end
  d.passes[key]=true;notice(p,"storeThanks");refresh(p)
  -- (x2 Grave Growth: the graves show their new time at once)
  if key=="DoubleGrowth" then require(script.Parent.GraveService).Render(p,d) end
 end)
 MPS.PromptProductPurchaseFinished:Connect(function(userId,id,bought)
  local p=Players:GetPlayerByUserId(userId)
  if p and productOf(id)=="Revive" then require(script.Parent.RoadService).RevivePromptClosed(p,bought==true) end
 end)
 Players.PlayerRemoving:Connect(function(p) St.Busy[p]=nil;St.Times[p]=nil end)
 -- the packs' offers begin and end by the clock (a weekend starts while people play)
 task.spawn(function() while true do task.wait(C.Weekend.Check);for _,p in Players:GetPlayers() do St.Push(p) end end end)
end
return St
