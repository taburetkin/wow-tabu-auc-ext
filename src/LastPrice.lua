local addonName, ns = ...

ns.LastPrice = {}

local function Readable(value)
	if value == nil then
		return false
	end
	if issecretvalue ~= nil and issecretvalue(value) then
		return false
	end
	return true
end

-- A missing auction field is zero. A secret or a non-number is unknown.
local function FieldNumber(value, missing)
	if value == nil then
		return missing
	end
	if issecretvalue ~= nil and issecretvalue(value) then
		return nil
	end
	if type(value) ~= "number" then
		return nil
	end
	return value
end

function ns.LastPrice.Variant(itemLevel, itemSuffix, battlePetSpeciesID)
	return strjoin(":", tostringall(itemLevel or 0, itemSuffix or 0, battlePetSpeciesID or 0))
end

function ns.LastPrice.Identity(key)
	if type(key) ~= "table" or type(key.itemID) ~= "number" then
		return nil, nil
	end
	local level = key.itemLevel
	if level == nil then
		level = 0
	end
	local suffix = key.itemSuffix
	if suffix == nil then
		suffix = 0
	end
	local species = key.battlePetSpeciesID
	if species == nil then
		species = 0
	end
	if type(level) ~= "number" or type(suffix) ~= "number" or type(species) ~= "number" then
		return nil, nil
	end
	return key.itemID, ns.LastPrice.Variant(level, suffix, species)
end

function ns.LastPrice.RealmKey(name)
	if not Readable(name) or type(name) ~= "string" then
		return nil
	end
	local compact = name:gsub("[%s%-']", "")
	if compact == "" then
		return nil
	end
	if compact:match("^%w+$") == nil then
		compact = compact:gsub("%W", "")
	end
	if compact == "" or compact:match("^%w+$") == nil then
		return nil
	end
	return compact
end

local function FirstRealmName()
	local names = {}
	if GetNormalizedRealmName ~= nil then
		names[#names + 1] = GetNormalizedRealmName()
	end
	if GetRealmName ~= nil then
		names[#names + 1] = GetRealmName()
	end
	if C_AutoComplete ~= nil and C_AutoComplete.GetAutoCompleteRealms ~= nil then
		local realms = C_AutoComplete.GetAutoCompleteRealms()
		if type(realms) == "table" then
			names[#names + 1] = realms[1]
		end
	end
	for index = 1, #names do
		local key = ns.LastPrice.RealmKey(names[index])
		if key ~= nil then
			return key
		end
	end
	return nil
end

-- GetCurrentRegion() is 1-based, the same order AceDB uses.
local REGION_BY_ID = { "US", "KR", "EU", "TW", "CN" }

local function RuleActive(rule)
	if rule == nil or C_GameRules == nil or C_GameRules.IsGameRuleActive == nil then
		return false
	end
	local active = C_GameRules.IsGameRuleActive(rule)
	return Readable(active) and active == true
end

-- Forever has no realm list. One auction house is a region plus a ruleset.
local function RulesetKey()
	if Enum == nil or Enum.GameRule == nil then
		return nil
	end
	local rules = Enum.GameRule
	if RuleActive(rules.HardcoreRuleset) then
		return "Hardcore"
	end
	local rp = RuleActive(rules.RPRuleset)
	local pvp = RuleActive(rules.PvPRuleset)
	if rp and pvp then
		return "RPPvP"
	end
	if rp then
		return "RP"
	end
	if pvp then
		return "PvP"
	end
	if C_GameRules ~= nil and C_GameRules.IsGameRuleActive ~= nil then
		return "PvE"
	end
	return nil
end

local function RegionKey()
	if GetCurrentRegionName ~= nil then
		local named = ns.LastPrice.RealmKey(GetCurrentRegionName())
		if named ~= nil then
			return named
		end
	end
	if GetCurrentRegion == nil then
		return nil
	end
	local id = GetCurrentRegion()
	if not Readable(id) or type(id) ~= "number" then
		return nil
	end
	return REGION_BY_ID[id]
end

local FACTION_ALLIANCE = "Alliance"
local FACTION_HORDE = "Horde"

-- Alliance and Horde each have their own auction house. A neutral tag is not one of them.
local function PlayerFaction()
	if UnitFactionGroup == nil then
		return nil
	end
	local faction = UnitFactionGroup("player")
	if not Readable(faction) or type(faction) ~= "string" then
		return nil
	end
	if faction ~= FACTION_ALLIANCE and faction ~= FACTION_HORDE then
		return nil
	end
	return faction
end

function ns.LastPrice.CurrentRealm()
	local world = FirstRealmName()
	if world == nil then
		local region = RegionKey()
		local ruleset = RulesetKey()
		if region == nil or ruleset == nil then
			return nil
		end
		world = ns.LastPrice.RealmKey(region .. ruleset)
	end
	local faction = PlayerFaction()
	if world == nil or faction == nil then
		return nil
	end
	return ns.LastPrice.RealmKey(world .. faction)
end

function ns.LastPrice.ShouldRemember(note)
	if type(note) ~= "table" or note.remember ~= true or note.userEdited == true then
		return false
	end
	-- A search price for this item. The red suggestion is not a search result.
	if note.source ~= ns.Price.EXACT and note.source ~= ns.Price.TYPE and note.source ~= ns.Price.BLIZZARD and note.source ~= "share" then
		return false
	end
	if type(note.unit) ~= "number" or note.unit <= 0 then
		return false
	end
	if type(note.itemID) ~= "number" then
		return false
	end
	if type(note.variant) ~= "string" or note.variant == "" then
		return false
	end
	if ns.LastPrice.RealmKey(note.realm) == nil then
		return false
	end
	if type(note.time) ~= "number" then
		return false
	end
	return true
end

-- items[itemID] stays the bucket. quotes is one field, so later item data is a sibling, not a second table.
function ns.LastPrice.Remember(db, note)
	if not ns.LastPrice.ShouldRemember(note) or type(db) ~= "table" then
		return false
	end
	if type(db.items) ~= "table" then
		db.items = {}
	end
	local item = db.items[note.itemID]
	if type(item) ~= "table" then
		item = {}
		db.items[note.itemID] = item
	end
	if type(item.quotes) ~= "table" then
		item.quotes = {}
	end
	local realm = ns.LastPrice.RealmKey(note.realm)
	local bucket = item.quotes[realm]
	if type(bucket) ~= "table" or type(bucket.unit) == "number" then
		bucket = {}
		item.quotes[realm] = bucket
	end
	local existing = bucket[note.variant]
	if type(existing) == "table" and existing.unit == note.unit and type(existing.time) == "number" then
		return false
	end
	bucket[note.variant] = { unit = note.unit, time = note.time }
	return true
end

function ns.LastPrice.Lookup(db, itemID, variant, realm)
	if type(db) ~= "table" or type(db.items) ~= "table" then
		return nil
	end
	if type(itemID) ~= "number" or type(variant) ~= "string" then
		return nil
	end
	local key = ns.LastPrice.RealmKey(realm)
	if key == nil then
		key = ns.LastPrice.CurrentRealm()
	end
	if key == nil then
		return nil
	end
	local item = db.items[itemID]
	if type(item) ~= "table" or type(item.quotes) ~= "table" then
		return nil
	end
	local bucket = item.quotes[key]
	if type(bucket) ~= "table" or type(bucket.unit) == "number" then
		return nil
	end
	local quote = bucket[variant]
	if type(quote) ~= "table" then
		return nil
	end
	if type(quote.unit) ~= "number" or quote.unit <= 0 or type(quote.time) ~= "number" then
		return nil
	end
	return quote
end

function ns.LastPrice.Forget(db, itemID, variant, realm)
	if type(db) ~= "table" or type(db.items) ~= "table" then
		return false
	end
	if type(itemID) ~= "number" or type(variant) ~= "string" then
		return false
	end
	local key = ns.LastPrice.RealmKey(realm)
	if key == nil then
		key = ns.LastPrice.CurrentRealm()
	end
	if key == nil then
		return false
	end
	local item = db.items[itemID]
	if type(item) ~= "table" or type(item.quotes) ~= "table" then
		return false
	end
	local bucket = item.quotes[key]
	if type(bucket) ~= "table" or type(bucket.unit) == "number" then
		return false
	end
	if type(bucket[variant]) ~= "table" then
		return false
	end
	bucket[variant] = nil
	return true
end

local PRICE_CLEAN = "clean"
local PRICE_CUT = "cut"
local PRICE_CUT_COMMISSION = "cut-commission"
local PRICE_CUT_CLEAN = "cut-clean"
local PRICE_CLEAN_COMMISSION = "clean-commission"

function ns.LastPrice.CutPercent(shiftDown)
	if shiftDown == true then
		return 15
	end
	return 5
end

function ns.LastPrice.PriceStyle(style)
	if style == PRICE_CLEAN or style == PRICE_CUT or style == PRICE_CUT_COMMISSION or style == PRICE_CUT_CLEAN or style == PRICE_CLEAN_COMMISSION then
		return style
	end
	return PRICE_CUT
end

function ns.LastPrice.CommissionCopper(total, percent)
	if type(total) ~= "number" or total <= 0 then
		return nil
	end
	if type(percent) ~= "number" or percent < 0 then
		return nil
	end
	return math.floor(total * percent / 100)
end

function ns.LastPrice.NetCopper(unit, percent)
	local cut = ns.LastPrice.CommissionCopper(unit, percent)
	if cut == nil then
		return nil
	end
	return unit - cut
end

function ns.LastPrice.PriceParts(unit, count, percent)
	if type(unit) ~= "number" or unit <= 0 then
		return nil
	end
	local quantity = 1
	if type(count) == "number" and count >= 1 then
		quantity = math.floor(count)
	end
	local clean = quantity * unit
	local commission = ns.LastPrice.CommissionCopper(clean, percent)
	if commission == nil then
		return nil
	end
	local net = clean - commission
	if net <= 0 then
		return nil
	end
	return { clean = clean, net = net, commission = commission }
end

function ns.LastPrice.ShownParts(parts, style)
	if type(parts) ~= "table" then
		return nil, nil
	end
	if type(parts.clean) ~= "number" or type(parts.net) ~= "number" or type(parts.commission) ~= "number" then
		return nil, nil
	end
	style = ns.LastPrice.PriceStyle(style)
	if style == PRICE_CLEAN then
		return parts.clean, nil
	end
	if style == PRICE_CUT_COMMISSION then
		return parts.net, parts.commission
	end
	if style == PRICE_CUT_CLEAN then
		return parts.net, parts.clean
	end
	if style == PRICE_CLEAN_COMMISSION then
		return parts.clean, parts.commission
	end
	return parts.net, nil
end

function ns.LastPrice.AucLine(label, main, extra, age)
	if type(label) ~= "string" or type(main) ~= "string" or type(age) ~= "string" then
		return nil
	end
	if extra ~= nil then
		if type(extra) ~= "string" then
			return nil
		end
		return string.format("%s: %s (%s) (%s)", label, main, extra, age)
	end
	return string.format("%s: %s (%s)", label, main, age)
end

local SECONDS_PER_HOUR = 3600
local SECONDS_PER_DAY = 86400

local function FormatAgeCount(pattern, count)
	if type(pattern) ~= "string" then
		return nil
	end
	return string.format(pattern, count)
end

-- Under a day the player reads whole hours. A full day and more is "1d", "2d".
function ns.LastPrice.AgeText(stamp, now)
	if type(stamp) ~= "number" or type(now) ~= "number" then
		return nil
	end
	local elapsed = now - stamp
	if elapsed < 0 then
		elapsed = 0
	end
	if elapsed < SECONDS_PER_DAY then
		return FormatAgeCount(ns.L.AUC_PRICE_HOURS, math.floor(elapsed / SECONDS_PER_HOUR))
	end
	return FormatAgeCount(ns.L.AUC_PRICE_DAYS, math.floor(elapsed / SECONDS_PER_DAY))
end

local MIN_TRASH_PROFIT = 1
local MAX_TRASH_PROFIT = 100

-- Missing, or not a whole number of copper, means one copper above an equal price.
function ns.LastPrice.MinProfit()
	if type(TabuAucExtDB) ~= "table" or type(TabuAucExtDB.minTrashProfit) ~= "number" then
		return MIN_TRASH_PROFIT
	end
	local value = math.floor(TabuAucExtDB.minTrashProfit)
	if value < 0 then
		return 0
	end
	if value > MAX_TRASH_PROFIT then
		return MAX_TRASH_PROFIT
	end
	return value
end

-- nil: the vendor price, the cut, or the minimum cannot be read, so nothing is rewritten.
function ns.LastPrice.TrashVerdict(unit, vendor, percent, minimum)
	if type(vendor) ~= "number" or vendor <= 0 then
		return nil
	end
	local net = ns.LastPrice.NetCopper(unit, percent)
	if net == nil then
		return nil
	end
	if type(minimum) ~= "number" or minimum < 0 then
		return nil
	end
	local profit = net - vendor
	-- Equal is a loss: the deposit can disappear, and a vendor sale cannot.
	return profit < minimum or profit <= 0
end

-- The saved number is the auction unit price, not a baked yes or no.
-- A later change of the copper minimum judges this same number again.
-- quotes and any other fields on the item stay put.
function ns.LastPrice.WriteSeenUnit(db, itemID, variant, unit)
	if type(db) ~= "table" or type(itemID) ~= "number" then
		return false
	end
	if type(variant) ~= "string" or variant == "" then
		return false
	end
	if type(unit) ~= "number" or unit <= 0 then
		return false
	end
	if type(db.items) ~= "table" then
		db.items = {}
	end
	local item = db.items[itemID]
	if type(item) ~= "table" then
		item = {}
		db.items[itemID] = item
	end
	if type(item.trash) ~= "table" then
		item.trash = {}
	end
	if item.trash[variant] == unit then
		return false
	end
	item.trash[variant] = unit
	return true
end

function ns.LastPrice.ShouldShow(query)
	if type(query) ~= "table" or query.remember ~= true or query.show ~= true then
		return false
	end
	local quote = query.quote
	if type(quote) ~= "table" then
		return false
	end
	if type(quote.unit) ~= "number" or quote.unit <= 0 then
		return false
	end
	if type(quote.time) ~= "number" then
		return false
	end
	return true
end

local function PlainKey(key)
	if not Readable(key) or type(key) ~= "table" then
		return nil
	end
	local itemID = FieldNumber(key.itemID)
	local level = FieldNumber(key.itemLevel, 0)
	local suffix = FieldNumber(key.itemSuffix, 0)
	local species = FieldNumber(key.battlePetSpeciesID, 0)
	if itemID == nil or level == nil or suffix == nil or species == nil then
		return nil
	end
	return {
		itemID = itemID,
		itemLevel = level,
		itemSuffix = suffix,
		battlePetSpeciesID = species,
	}
end

local function ItemBucket(db, itemID)
	if type(db) ~= "table" or type(itemID) ~= "number" then
		return nil
	end
	if type(db.items) ~= "table" then
		db.items = {}
	end
	local item = db.items[itemID]
	if type(item) ~= "table" then
		item = {}
		db.items[itemID] = item
	end
	return item
end

-- true: the player marked this variant trash. false: the player took it out. nil: use the price.
local function PlayerMark(db, itemID, variant)
	if type(db) ~= "table" or type(db.items) ~= "table" then
		return nil
	end
	local item = db.items[itemID]
	if type(item) ~= "table" or type(item.mark) ~= "table" then
		return nil
	end
	local mark = item.mark[variant]
	if mark == true or mark == false then
		return mark
	end
	return nil
end

local function ExactUnit(item, variant)
	if type(item) ~= "table" then
		return nil, false
	end
	local legacyLoss = false
	if type(item.trash) == "table" then
		local stored = item.trash[variant]
		if type(stored) == "number" and stored > 0 then
			return stored, false
		end
		if stored == true then
			legacyLoss = true
		end
	end
	if type(item.quotes) == "table" then
		local realm = ns.LastPrice.CurrentRealm()
		local bucket = realm ~= nil and item.quotes[realm] or nil
		if type(bucket) == "table" and type(bucket.unit) ~= "number" then
			local quote = bucket[variant]
			if type(quote) == "table" and type(quote.unit) == "number" and quote.unit > 0 then
				return quote.unit, legacyLoss
			end
		end
	end
	return nil, legacyLoss
end

-- nil: the item key or the prices cannot be read. true and false are the verdict.
-- A stored true is an older loss mark from before the copper minimum existed.
-- A player mark wins over the price, and leaves the quote alone.
function ns.LastPrice.TrashFor(db, key, vendor, percent, minimum)
	local plain = PlainKey(key)
	local itemID, variant = ns.LastPrice.Identity(plain)
	if itemID == nil then
		return nil
	end
	local mark = PlayerMark(db, itemID, variant)
	if mark ~= nil then
		return mark
	end
	if type(minimum) ~= "number" then
		minimum = MIN_TRASH_PROFIT
	end
	local item = nil
	if type(db) == "table" and type(db.items) == "table" then
		item = db.items[itemID]
	end
	local unit, legacyLoss = ExactUnit(item, variant)
	if unit ~= nil then
		return ns.LastPrice.TrashVerdict(unit, vendor, percent, minimum)
	end
	if legacyLoss then
		return true
	end
	return false
end

-- nil: the item cannot be judged, and no override was cleared.
-- A click with no override stores the opposite of the price.
-- The same click again drops that override, and the price decides.
function ns.LastPrice.ToggleTrash(db, key, vendor, percent, minimum)
	local plain = PlainKey(key)
	local itemID, variant = ns.LastPrice.Identity(plain)
	if itemID == nil then
		return nil
	end
	local mark = PlayerMark(db, itemID, variant)
	if mark ~= nil then
		db.items[itemID].mark[variant] = nil
		return ns.LastPrice.TrashFor(db, key, vendor, percent, minimum)
	end
	local verdict = ns.LastPrice.TrashFor(db, key, vendor, percent, minimum)
	if verdict == nil then
		return nil
	end
	local item = ItemBucket(db, itemID)
	if item == nil then
		return nil
	end
	if type(item.mark) ~= "table" then
		item.mark = {}
	end
	item.mark[variant] = not verdict
	return not verdict
end

-- A goblin listing is not a faction price. Trash and the remembered quote stay as they were.
local function FactionListing()
	return ns.HouseCutPercent ~= nil and ns.TrashCutPercent ~= nil and ns.HouseCutPercent() == ns.TrashCutPercent()
end

function ns.LastPrice.MarkQuoted(db, fresh, choice, vendor, percent)
	if not FactionListing() or percent ~= ns.TrashCutPercent() then
		return false
	end
	if type(choice) ~= "table" then
		return false
	end
	if choice.source ~= ns.Price.EXACT and choice.source ~= ns.Price.BLIZZARD then
		return false
	end
	if not Readable(choice.amount) or not Readable(choice.source) then
		return false
	end
	if not Readable(vendor) or not Readable(percent) then
		return false
	end
	local plain = PlainKey(fresh)
	local itemID, variant = ns.LastPrice.Identity(plain)
	if itemID == nil then
		return false
	end
	if ns.LastPrice.TrashVerdict(choice.amount, vendor, percent, ns.LastPrice.MinProfit()) == nil then
		return false
	end
	return ns.LastPrice.WriteSeenUnit(db, itemID, variant, choice.amount)
end

-- Blizzard refreshes on its own next update. Rebuilding here would run on our stack.
function ns.LastPrice.RefreshShownTooltip()
	if GameTooltip == nil or GameTooltip.IsShown == nil or not GameTooltip:IsShown() then
		return
	end
	local owner = GameTooltip.GetOwner ~= nil and GameTooltip:GetOwner() or nil
	if owner ~= nil and owner.GetBagID ~= nil and owner.GetID ~= nil and GameTooltip.SetBagItem ~= nil then
		local bag = owner:GetBagID()
		local slot = owner:GetID()
		if type(bag) == "number" and type(slot) == "number" then
			GameTooltip:SetBagItem(bag, slot)
			return
		end
	end
	if GameTooltip.RefreshDataNextUpdate ~= nil then
		GameTooltip:RefreshDataNextUpdate()
	end
end

function ns.LastPrice.Note(fresh, choice)
	if ns.CaptureAuctionFaction ~= nil then
		ns.CaptureAuctionFaction()
	end
	if not FactionListing() then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 faction")
		return
	end
	if type(fresh) ~= "table" or type(choice) ~= "table" then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 shape")
		return
	end
	if type(TabuAucExtDB) ~= "table" or TabuAucExtDB.rememberLastPrice ~= true then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 remember")
		return
	end
	if not Readable(choice.amount) or not Readable(choice.source) then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 unreadable")
		return
	end
	local key = PlainKey(fresh)
	local itemID, variant = ns.LastPrice.Identity(key)
	if itemID == nil then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 identity")
		return
	end
	local wrote = ns.LastPrice.Remember(TabuAucExtDB, {
		remember = true,
		source = choice.source,
		unit = choice.amount,
		itemID = itemID,
		variant = variant,
		realm = ns.LastPrice.CurrentRealm(),
		time = time(),
	})
	if wrote then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 wrote " .. tostring(itemID))
		ns.LastPrice.RefreshShownTooltip()
		if ns.PriceShare ~= nil and ns.PriceShare.Offer ~= nil then
			ns.PriceShare.Offer(itemID, variant, choice.amount)
		end
		return
	end
	ns.PriceShare.Print(ns.PriceShare.DEBUG, "D2 same " .. tostring(itemID))
end

local function LocationIsValid(location)
	if location == nil or type(location.HasAnyLocation) ~= "function" or not location:HasAnyLocation() then
		return false
	end
	if type(location.IsValid) ~= "function" then
		return false
	end
	return location:IsValid()
end

local function TooltipLocation(tooltipData)
	if tooltipData.guid == nil or C_Item == nil or C_Item.GetItemLocation == nil then
		return nil
	end
	local location = C_Item.GetItemLocation(tooltipData.guid)
	if not LocationIsValid(location) then
		return nil
	end
	return location
end

local function KeyFromLocation(location)
	if location == nil or C_AuctionHouse == nil or C_AuctionHouse.GetItemKeyFromItem == nil then
		return nil
	end
	local key = C_AuctionHouse.GetItemKeyFromItem(location)
	if not Readable(key) then
		return nil
	end
	return PlainKey(key)
end

local function BagID(location)
	if location == nil or location.IsBagAndSlot == nil or location.GetBagAndSlot == nil then
		return nil
	end
	local inBag = location:IsBagAndSlot()
	if not Readable(inBag) or inBag ~= true then
		return nil
	end
	local bag = location:GetBagAndSlot()
	if not Readable(bag) or type(bag) ~= "number" then
		return nil
	end
	return bag
end

local function DisplayedLink(tooltip, tooltipData)
	if TooltipUtil ~= nil and TooltipUtil.GetDisplayedItem ~= nil then
		local link = select(2, TooltipUtil.GetDisplayedItem(tooltip))
		if Readable(link) and type(link) == "string" then
			return link
		end
	end
	if Readable(tooltipData.hyperlink) and type(tooltipData.hyperlink) == "string" then
		return tooltipData.hyperlink
	end
	return nil
end

-- The auction item key includes this level when the link has no suffix. The tooltip has to use the same level to find the saved quote.
local function ItemLevel(link, suffix)
	if C_Item ~= nil and C_Item.GetDetailedItemLevelInfo ~= nil then
		local detailed = C_Item.GetDetailedItemLevelInfo(link)
		if Readable(detailed) and type(detailed) == "number" then
			return detailed
		end
	end
	if suffix ~= 0 then
		return nil
	end
	return 0
end

local function KeyFromLink(link)
	if type(link) ~= "string" then
		return nil
	end
	local itemID, suffix = link:match("item:(%d+):%d*:%d*:%d*:%d*:%d*:(%-?%d*)")
	itemID = tonumber(itemID)
	suffix = tonumber(suffix) or 0
	if itemID == nil then
		return nil
	end
	local level = ItemLevel(link, suffix)
	if level == nil then
		return nil
	end
	return {
		itemID = itemID,
		itemLevel = level,
		itemSuffix = suffix,
		battlePetSpeciesID = 0,
	}
end

local function AddAucPriceLine(tooltip, main, extra, day)
	if GameTooltip_AddHighlightLine == nil or MoneyFormatterUtil == nil or GameTooltipMoneyFormat == nil then
		return
	end
	local money = MoneyFormatterUtil.FormatMoney(main, GameTooltipMoneyFormat)
	local aside = nil
	if extra ~= nil then
		aside = MoneyFormatterUtil.FormatMoney(extra, GameTooltipMoneyFormat)
	end
	local line = ns.LastPrice.AucLine(ns.L.AUC_PRICE, money, aside, day)
	if line == nil then
		return
	end
	GameTooltip_AddHighlightLine(tooltip, line)
end

function ns.LastPrice.ShowEnabled()
	return type(TabuAucExtDB) == "table"
		and TabuAucExtDB.rememberLastPrice == true
		and TabuAucExtDB.showLastPrice == true
end

local function AddMarkLine(tooltip, mark)
	local text = nil
	if mark == true then
		text = ns.L.MARK_TRASH
	elseif mark == false then
		text = ns.L.MARK_NOT_TRASH
	end
	if text == nil or GameTooltip_AddErrorLine == nil then
		return
	end
	GameTooltip_AddErrorLine(tooltip, text)
end

local function AddClickHint(tooltip, bagID)
	if ns.BagSell == nil or ns.BagSell.HintForBag == nil or GameTooltip_AddInstructionLine == nil then
		return
	end
	local text = ns.BagSell.HintForBag(bagID)
	if type(text) ~= "string" or text == "" then
		return
	end
	GameTooltip_AddInstructionLine(tooltip, text)
end

local hoveredKey = nil

local function AddForgetHint(tooltip)
	if ns.PriceShare == nil or ns.PriceShare.Development == nil or ns.PriceShare.Development() ~= true then
		return
	end
	if ns.L == nil or type(ns.L.FORGET_PRICE_HINT) ~= "string" or GameTooltip_AddInstructionLine == nil then
		return
	end
	GameTooltip_AddInstructionLine(tooltip, ns.L.FORGET_PRICE_HINT)
end

function ns.LastPrice.OnTooltip(tooltip, tooltipData)
	if tooltip == nil or tooltipData == nil then
		return
	end
	local location = TooltipLocation(tooltipData)
	local key = KeyFromLocation(location)
	if key == nil then
		key = KeyFromLink(DisplayedLink(tooltip, tooltipData))
	end
	if tooltip == GameTooltip then
		hoveredKey = key
	end
	local itemID, variant = ns.LastPrice.Identity(key)
	local hints = ns.BagSell == nil or ns.BagSell.Sellable == nil or ns.BagSell.Sellable(location) ~= false
	if itemID ~= nil then
		local quote = ns.LastPrice.Lookup(TabuAucExtDB, itemID, variant)
		local remembered = ns.LastPrice.ShouldShow({ remember = true, show = true, quote = quote })
		if ns.LastPrice.ShowEnabled() and remembered then
			local shiftDown = false
			if IsShiftKeyDown ~= nil then
				local down = IsShiftKeyDown()
				if Readable(down) and down == true then
					shiftDown = true
				end
			end
			local full = TabuAucExtDB.showFullAuctionPrice == true
			local quantity = 1
			if full and ns.UnitPrice ~= nil and ns.UnitPrice.StackCount ~= nil then
				local stack = ns.UnitPrice.StackCount(tooltip, tooltipData)
				if type(stack) == "number" and stack >= 1 then
					quantity = stack
				end
			end
			local parts = ns.LastPrice.PriceParts(quote.unit, quantity, ns.LastPrice.CutPercent(shiftDown))
			local main, extra = ns.LastPrice.ShownParts(parts, ns.LastPrice.PriceStyle(TabuAucExtDB.aucPriceStyle))
			local age = ns.LastPrice.AgeText(quote.time, time())
			if main ~= nil and age ~= nil then
				AddAucPriceLine(tooltip, main, extra, age)
			end
		end
		AddMarkLine(tooltip, PlayerMark(TabuAucExtDB, itemID, variant))
		if hints and remembered then
			AddForgetHint(tooltip)
		end
	end
	if hints then
		AddClickHint(tooltip, BagID(location))
	end
end

local tooltipHooked = false

-- Registered after the unit-price line, so the tooltip reads Sell Price, Unit Price, Auc price, the manual mark, then the click.
function ns.LastPrice.HookTooltip()
	if tooltipHooked then
		return
	end
	if TooltipDataProcessor == nil or TooltipDataProcessor.AddTooltipPostCall == nil or Enum == nil or Enum.TooltipDataType == nil then
		return
	end
	tooltipHooked = true
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ns.LastPrice.OnTooltip)
end

local shiftDown = false
local chordDown = false

local function ModifiersDown()
	if IsControlKeyDown == nil or IsAltKeyDown == nil then
		return false
	end
	local ctrl = IsControlKeyDown()
	local alt = IsAltKeyDown()
	if not Readable(ctrl) or not Readable(alt) then
		return false
	end
	return ctrl == true and alt == true
end

local function ForgetHovered()
	if ns.PriceShare == nil or ns.PriceShare.Development == nil or ns.PriceShare.Development() ~= true then
		return
	end
	local itemID, variant = ns.LastPrice.Identity(hoveredKey)
	if itemID == nil then
		return
	end
	local realm = ns.LastPrice.CurrentRealm()
	local forgot = ns.LastPrice.Forget(TabuAucExtDB, itemID, variant, realm)
	local cleared = ns.PriceShare.ForgetSent ~= nil and ns.PriceShare.ForgetSent(TabuAucExtDB, realm, itemID, variant) == true
	if forgot or cleared then
		ns.LastPrice.RefreshShownTooltip()
	end
end

local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function()
	if IsShiftKeyDown ~= nil then
		local down = IsShiftKeyDown()
		if Readable(down) then
			if down ~= true then
				down = false
			end
			if down ~= shiftDown then
				shiftDown = down
				ns.LastPrice.RefreshShownTooltip()
			end
		end
	end
	local shown = GameTooltip ~= nil and GameTooltip.IsShown ~= nil and GameTooltip:IsShown()
	if not shown then
		hoveredKey = nil
	end
	local chord = ModifiersDown()
	if chord and not chordDown and shown then
		ForgetHovered()
	end
	chordDown = chord
end)

function ns.LastPrice.AddOptions(category)
	if category == nil or Settings == nil or Settings.RegisterAddOnSetting == nil or Settings.CreateCheckbox == nil then
		return
	end
	if type(TabuAucExtDB) ~= "table" then
		TabuAucExtDB = {}
	end
	if type(TabuAucExtDB.rememberLastPrice) ~= "boolean" then
		TabuAucExtDB.rememberLastPrice = true
	end
	if type(TabuAucExtDB.showLastPrice) ~= "boolean" then
		TabuAucExtDB.showLastPrice = true
	end
	if type(TabuAucExtDB.showFullAuctionPrice) ~= "boolean" then
		TabuAucExtDB.showFullAuctionPrice = false
	end
	if ns.LastPrice.PriceStyle(TabuAucExtDB.aucPriceStyle) ~= TabuAucExtDB.aucPriceStyle then
		TabuAucExtDB.aucPriceStyle = PRICE_CUT
	end
	if type(TabuAucExtDB.minTrashProfit) ~= "number" then
		TabuAucExtDB.minTrashProfit = MIN_TRASH_PROFIT
	end
	local remember = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_rememberLastPrice",
		"rememberLastPrice",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.REMEMBER_PRICE_OPTION,
		true
	)
	local show = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_showLastPrice",
		"showLastPrice",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.SHOW_PRICE_OPTION,
		true
	)
	remember:SetValueChangedCallback(function()
		if ns.PriceShare ~= nil and ns.PriceShare.Sync ~= nil then
			ns.PriceShare.Sync()
		end
	end)
	local parent = Settings.CreateCheckbox(category, remember, ns.L.REMEMBER_PRICE_OPTION_TIP)
	local child = Settings.CreateCheckbox(category, show, ns.L.SHOW_PRICE_OPTION_TIP)
	child:SetParentInitializer(parent, function()
		return remember:GetValue()
	end)
	if Settings.CreateDropdown ~= nil and Settings.CreateControlTextContainer ~= nil and Settings.VarType ~= nil and Settings.VarType.String ~= nil then
		local style = Settings.RegisterAddOnSetting(
			category,
			addonName .. "_aucPriceStyle",
			"aucPriceStyle",
			TabuAucExtDB,
			Settings.VarType.String,
			ns.L.AUC_PRICE_STYLE_OPTION,
			PRICE_CUT
		)
		local function StyleOptions()
			local container = Settings.CreateControlTextContainer()
			container:Add(PRICE_CLEAN, ns.L.AUC_PRICE_STYLE_CLEAN)
			container:Add(PRICE_CUT, ns.L.AUC_PRICE_STYLE_CUT)
			container:Add(PRICE_CUT_COMMISSION, ns.L.AUC_PRICE_STYLE_CUT_COMMISSION)
			container:Add(PRICE_CUT_CLEAN, ns.L.AUC_PRICE_STYLE_CUT_CLEAN)
			container:Add(PRICE_CLEAN_COMMISSION, ns.L.AUC_PRICE_STYLE_CLEAN_COMMISSION)
			return container:GetData()
		end
		local styleMenu = Settings.CreateDropdown(category, style, StyleOptions, ns.L.AUC_PRICE_STYLE_OPTION_TIP)
		styleMenu:SetParentInitializer(child, function()
			return remember:GetValue() and show:GetValue()
		end)
		style:SetValueChangedCallback(function()
			ns.LastPrice.RefreshShownTooltip()
		end)
	end
	local full = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_showFullAuctionPrice",
		"showFullAuctionPrice",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.SHOW_FULL_PRICE_OPTION,
		false
	)
	local fullBox = Settings.CreateCheckbox(category, full, ns.L.SHOW_FULL_PRICE_OPTION_TIP)
	fullBox:SetParentInitializer(child, function()
		return remember:GetValue() and show:GetValue()
	end)
	full:SetValueChangedCallback(function()
		ns.LastPrice.RefreshShownTooltip()
	end)
	if Settings.CreateSlider == nil or Settings.CreateSliderOptions == nil or Settings.VarType == nil or Settings.VarType.Number == nil then
		return
	end
	local profit = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_minTrashProfit",
		"minTrashProfit",
		TabuAucExtDB,
		Settings.VarType.Number,
		ns.L.TRASH_PROFIT_OPTION,
		MIN_TRASH_PROFIT
	)
	local options = Settings.CreateSliderOptions(0, 100, 1)
	Settings.CreateSlider(category, profit, options, ns.L.TRASH_PROFIT_OPTION_TIP)
	profit:SetValueChangedCallback(function()
		if ns.BagSell ~= nil and ns.BagSell.RefreshOpenBags ~= nil then
			ns.BagSell.RefreshOpenBags()
		end
	end)
end
