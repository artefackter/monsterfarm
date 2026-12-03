-- The Robux store's rules with no world attached (Config.StoreConfig): what a profile owns, what a purchase gives,
-- which time-limited packs are on offer to it.
local C=require(script.Parent.Config.StoreConfig)
local S={}
local function number(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
-- d.passes = {Key=true}: the passes owned, as Roblox last said (StoreService asks again on every join; the saved
-- answer stands in while it cannot be asked). d.revives: risings in stock. d.receipts (InterfaceRules): every
-- purchase already given, by Roblox's purchase id - a receipt comes again until it is answered, and gives once.
-- d.firstJoin: when the profile was first seen (os.time) - the Starter Pack's clock runs from it. d.offers = {Key=
-- true | the week's number}: the time-limited packs bought already (S.OfferEnd). d.growCredit: "Grow All Now" bought
-- with nothing left growing - the next graves planted are ripe (GraveService).
function S.Migrate(d)
 local old=type(d.passes)=="table" and d.passes or {};local clean={}
 for key in C.Passes do if old[key]==true then clean[key]=true end end
 d.passes=clean
 d.revives=number(d.revives) and math.clamp(math.floor(d.revives),0,999) or 0
 d.receipts=type(d.receipts)=="table" and d.receipts or {}
 d.firstJoin=number(d.firstJoin) and d.firstJoin>0 and math.floor(d.firstJoin) or os.time()
 local offers=type(d.offers)=="table" and d.offers or {};local kept={}
 for key,product in C.Products do if product.Offer and (offers[key]==true or number(offers[key])) then kept[key]=offers[key] end end
 d.offers=kept
 d.growCredit=number(d.growCredit) and math.clamp(math.floor(d.growCredit),0,99) or 0
 return d
end
function S.Has(d,key) return type(d)=="table" and type(d.passes)=="table" and d.passes[key]==true end
-- What a pass multiplies by for this profile: its Mult, or 1 without it.
function S.Mult(d,key) return S.Has(d,key) and C.Passes[key].Mult or 1 end
-- Zombucks in a coin pack for a farm earning `income` a second.
function S.Coins(key,income)
 local p=C.Products[key];if not p or not p.Seconds then return 0 end
 return math.max(p.Min,math.floor((number(income) and math.max(0,income) or 0)*p.Seconds))
end
-- The week's number at `now` (os.time) and, on its weekend, when that ends; nil on the other days.
function S.Week(now)
 local W=C.Weekend;local t=now+W.Shift-W.Epoch
 local week=math.floor(t/604800);local into=t-week*604800
 return week,into<W.Length and now+W.Length-into or nil
end
-- Until when (os.time) a time-limited product is on offer to this profile; nil when it is not (never was, its time is
-- up, bought already).
function S.OfferEnd(d,key,now)
 local product=C.Products[key];local offer=product and product.Offer;if not offer then return nil end
 local bought=type(d.offers)=="table" and d.offers[key]
 if offer.First then
  if bought then return nil end
  local ends=(number(d.firstJoin) and d.firstJoin or now)+offer.First
  return ends>now and ends or nil
 end
 local week,ends=S.Week(now)
 if not ends or bought==week then return nil end
 return ends
end
-- Whether the product can be bought at `now`: any one always, a time-limited one while it is on offer.
function S.OnSale(d,key,now)
 local product=C.Products[key];if not product then return false end
 return not product.Offer or S.OfferEnd(d,key,now)~=nil
end
-- One skin out of a case by its weights, for nothing (a pack's): owned from now on; one owned already pays the
-- case's Refund back in zombucks, as a bought case does. roll: 0..1.
function S.Case(d,name,roll)
 local case=require(script.Parent.Config.SkinCaseConfig)[name];if type(case)~="table" or type(case.Skins)~="table" then return nil end
 local owned=require(script.Parent.WeaponSkins).Init(d);local total=0;for _,e in ipairs(case.Skins) do total+=e.Weight end
 local r=(number(roll) and math.clamp(roll,0,1) or math.random())*total;local won=case.Skins[#case.Skins]
 for _,e in ipairs(case.Skins) do r-=e.Weight;if r<=0 then won=e;break end end
 local duplicate=owned[won.Skin]==true;local refund=duplicate and math.floor(case.Price*case.Refund) or 0
 owned[won.Skin]=true;d.coins=(d.coins or 0)+refund
 return {case=name,skin=won.Skin,tier=won.Tier,duplicate=duplicate,refund=refund,gift=true}
end
-- Gives what the product is, once per purchase id. Returns what it gave - {coins=n, revives=n, case={...}, grow=true}
-- - or nil when it was given before (or is not a store product). A time-limited pack is marked as bought (a receipt
-- that comes after its time is up still gives: it was paid for). "grow" is the caller's to carry out (GraveService).
function S.Grant(d,purchaseId,key,income,now,roll)
 local product=C.Products[key]
 if type(purchaseId)~="string" or purchaseId=="" or not product or d.receipts[purchaseId] then return nil end
 d.receipts[purchaseId]=key
 local got={}
 if product.Seconds then got.coins=S.Coins(key,income);d.coins=(d.coins or 0)+got.coins end
 if product.Revives then got.revives=product.Revives;d.revives=(d.revives or 0)+product.Revives end
 if product.Case then got.case=S.Case(d,product.Case,roll) end
 if product.Grow then got.grow=true end
 if product.Offer then
  d.offers=type(d.offers)=="table" and d.offers or {}
  d.offers[key]=product.Offer.First and true or (S.Week(number(now) and now or os.time()))
 end
 return got
end
return S
