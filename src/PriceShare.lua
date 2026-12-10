local addonName, ns = ...

ns.PriceShare = {}

-- CurseForge substitutes the TOC version only in a published zip.
-- The working copy keeps @project-version@ and announces this number instead.
ns.PriceShare.LAST_PUBLISHED = "1.5.2"
ns.PriceShare.PREFIX = "TabuAucExt"
ns.PriceShare.CHANNEL = "tabuaucext"

local PREFIX = ns.PriceShare.PREFIX
local CHANNEL = ns.PriceShare.CHANNEL
local QUIET = 600
local HEARD_LIMIT = 20
local queue = {}
local waiting = false
local registered = false
local joinAsked = false
local heardCount = 0
local heardSecond = nil

local function Readable(value)
	if value == nil then
		return false
	end
	if issecretvalue ~= nil and issecretvalue(value) then
		return false
	end
	return true
end

local function Parts(text)
	if type(text) ~= "string" then
		return nil
	end
	local major, minor, patch = text:match("^(%d+)%.(%d+)%.(%d+)$")
	if major == nil then
		return nil
	end
	return tonumber(major), tonumber(minor), tonumber(patch)
end

function ns.PriceShare.Compare(left, right)
	local a1, a2, a3 = Parts(left)
	local b1, b2, b3 = Parts(right)
	if a1 == nil or b1 == nil then
		return nil
	end
	if a1 ~= b1 then
		if a1 < b1 then
			return -1
		end
		return 1
	end
	if a2 ~= b2 then
		if a2 < b2 then
			return -1
		end
		return 1
	end
	if a3 ~= b3 then
		if a3 < b3 then
			return -1
		end
		return 1
	end
	return 0
end

function ns.PriceShare.ReleaseVersion(metadata)
	if ns.PriceShare.Compare(metadata, metadata) == 0 then
		return metadata
	end
	return ns.PriceShare.LAST_PUBLISHED
end

function ns.PriceShare.IsDevelopment(metadata)
	if type(metadata) ~= "string" or metadata == "" then
		return false
	end
	return ns.PriceShare.Compare(metadata, metadata) ~= 0
end

function ns.PriceShare.HeardLine(formatText, version, player, item, price)
	if type(formatText) ~= "string" or type(version) ~= "string" or version == "" then
		return nil
	end
	if type(player) ~= "string" or player == "" or type(item) ~= "string" or item == "" then
		return nil
	end
	if type(price) ~= "string" or price == "" then
		return nil
	end
	local values = { version, player, item, price }
	local index = 0
	local line, count = formatText:gsub("%%s", function()
		index = index + 1
		local value = values[index]
		if type(value) ~= "string" then
			return ""
		end
		return (value:gsub("%%", "%%%%"))
	end)
	if count ~= 4 then
		return nil
	end
	return line
end

function ns.PriceShare.Parse(text)
	if type(text) ~= "string" then
		return nil
	end
	local format, version, tail = text:match("^(%d+) (%d+%.%d+%.%d+)(.*)$")
	if format ~= "1" or ns.PriceShare.Compare(version, version) ~= 0 then
		return nil
	end
	if tail ~= nil and tail ~= "" then
		local itemText, variant, unitText, realm = tail:match("^ (%d+) (-?%d+:-?%d+:-?%d+) (%d+) (%w+)$")
		local itemID = tonumber(itemText)
		local unit = tonumber(unitText)
		if itemID ~= nil and itemID > 0 and variant ~= nil and unit ~= nil and unit > 0 and realm ~= nil then
			return { version = version, itemID = itemID, variant = variant, unit = unit, realm = realm }
		end
	end
	return { version = version }
end

function ns.PriceShare.Message(version, itemID, variant, unit, realm)
	if ns.PriceShare.Compare(version, version) ~= 0 then
		return nil
	end
	if type(itemID) ~= "number" or itemID <= 0 or itemID ~= math.floor(itemID) then
		return nil
	end
	if type(variant) ~= "string" or variant:match("^-?%d+:-?%d+:-?%d+$") == nil then
		return nil
	end
	if type(unit) ~= "number" or unit <= 0 or unit ~= math.floor(unit) then
		return nil
	end
	if ns.LastPrice == nil or ns.LastPrice.RealmKey(realm) == nil then
		return nil
	end
	return string.format("1 %s %d %s %d %s", version, itemID, variant, unit, ns.LastPrice.RealmKey(realm))
end

function ns.PriceShare.ShouldAnnounce(remote, localVersion, announced)
	if ns.PriceShare.Compare(remote, localVersion) ~= 1 then
		return false
	end
	if ns.PriceShare.Compare(announced, announced) ~= 0 then
		return true
	end
	return ns.PriceShare.Compare(remote, announced) == 1
end

function ns.PriceShare.Due(sentAt, now)
	if type(now) ~= "number" then
		return false
	end
	if type(sentAt) ~= "number" then
		return true
	end
	return now - sentAt >= QUIET
end

local function Slot(itemID, variant)
	return tostring(itemID) .. "\n" .. variant
end

function ns.PriceShare.MarkSent(db, realm, itemID, variant, now)
	if type(db) ~= "table" or ns.LastPrice == nil or type(now) ~= "number" then
		return false
	end
	if type(itemID) ~= "number" or type(variant) ~= "string" then
		return false
	end
	local key = ns.LastPrice.RealmKey(realm)
	if key == nil then
		return false
	end
	if type(db.broadcast) ~= "table" then
		db.broadcast = {}
	end
	if type(db.broadcast[key]) ~= "table" then
		db.broadcast[key] = {}
	end
	local bucket = db.broadcast[key]
	for stampKey, stamp in pairs(bucket) do
		if type(stamp) ~= "number" or now - stamp >= QUIET then
			bucket[stampKey] = nil
		end
	end
	bucket[Slot(itemID, variant)] = now
	return true
end

function ns.PriceShare.SentAt(db, realm, itemID, variant)
	if type(db) ~= "table" or type(db.broadcast) ~= "table" or ns.LastPrice == nil then
		return nil
	end
	local key = ns.LastPrice.RealmKey(realm)
	if key == nil or type(db.broadcast[key]) ~= "table" then
		return nil
	end
	local stamp = db.broadcast[key][Slot(itemID, variant)]
	if type(stamp) ~= "number" then
		return nil
	end
	return stamp
end

function ns.PriceShare.AllowHear(now, count, second)
	if type(now) ~= "number" then
		return count, second, false
	end
	local window = math.floor(now)
	if second ~= window then
		return 1, window, true
	end
	if type(count) ~= "number" or count >= HEARD_LIMIT then
		return count, second, false
	end
	return count + 1, second, true
end

function ns.PriceShare.Notice(db, remote, localVersion)
	if type(db) ~= "table" or ns.PriceShare.ShouldAnnounce(remote, localVersion, db.announcedAddonVersion) ~= true then
		return false
	end
	if ns.L ~= nil and type(ns.L.OUTDATED_ADDON) == "string" then
		print(ns.L.OUTDATED_ADDON)
	end
	db.announcedAddonVersion = remote
	return true
end

local function Metadata()
	if C_AddOns == nil or C_AddOns.GetAddOnMetadata == nil then
		return nil
	end
	local value = C_AddOns.GetAddOnMetadata(addonName, "Version")
	if not Readable(value) then
		return nil
	end
	return value
end

local function Enabled()
	return type(TabuAucExtDB) == "table" and TabuAucExtDB.rememberLastPrice == true
end

local function ChannelID()
	if GetChannelName == nil then
		return nil
	end
	local id = GetChannelName(CHANNEL)
	if not Readable(id) or type(id) ~= "number" or id <= 0 then
		return nil
	end
	return id
end

local function Join()
	if ChannelID() ~= nil or joinAsked then
		return
	end
	joinAsked = true
	if JoinPermanentChannel ~= nil then
		JoinPermanentChannel(CHANNEL)
		return
	end
	if JoinChannelByName ~= nil then
		JoinChannelByName(CHANNEL)
	end
end

local function Leave()
	joinAsked = false
	if ChannelID() == nil or LeaveChannelByName == nil then
		return
	end
	LeaveChannelByName(CHANNEL)
end

local function Register()
	if registered or C_ChatInfo == nil or C_ChatInfo.RegisterAddonMessagePrefix == nil then
		return
	end
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	registered = true
end

local function Sent(result)
	local results = Enum ~= nil and Enum.SendAddonMessageResult or nil
	if results ~= nil and result == results.Success then
		return true
	end
	return result == 0
end

-- Forever 1.60.1 does not allow addon messages in a custom chat channel.
-- Sending stays off until the client allows it again.
local function SendingPermitted()
	return false
end

local function Schedule()
	if waiting or C_Timer == nil or C_Timer.After == nil then
		return
	end
	waiting = true
	C_Timer.After(1, function()
		waiting = false
		ns.PriceShare.Flush()
	end)
end

function ns.PriceShare.Flush()
	if not Enabled() then
		queue = {}
		Leave()
		return
	end
	local id = ChannelID()
	if id == nil then
		if next(queue) == nil then
			return
		end
		joinAsked = false
		Join()
		Schedule()
		return
	end
	if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then
		Schedule()
		return
	end
	local key, entry = next(queue)
	if key == nil or type(entry) ~= "table" then
		return
	end
	if not SendingPermitted() then
		return
	end
	local text = entry.text
	local result = C_ChatInfo.SendAddonMessage(PREFIX, text, "CHANNEL", tostring(id))
	if not Sent(result) then
		Schedule()
		return
	end
	queue[key] = nil
	ns.PriceShare.MarkSent(TabuAucExtDB, entry.realm, entry.itemID, entry.variant, time())
	if next(queue) ~= nil then
		Schedule()
	end
end

function ns.PriceShare.Sync()
	if not Enabled() then
		queue = {}
		Leave()
		return
	end
	Register()
	if ChannelID() == nil then
		joinAsked = false
		Join()
	end
	ns.PriceShare.Flush()
end

function ns.PriceShare.Offer(itemID, variant, unit)
	if not Enabled() then
		return false
	end
	local realm = ns.LastPrice ~= nil and ns.LastPrice.CurrentRealm() or nil
	local now = time()
	if not ns.PriceShare.Due(ns.PriceShare.SentAt(TabuAucExtDB, realm, itemID, variant), now) then
		return false
	end
	local text = ns.PriceShare.Message(ns.PriceShare.ReleaseVersion(Metadata()), itemID, variant, unit, realm)
	if text == nil then
		return false
	end
	queue[Slot(itemID, variant)] = {
		text = text,
		itemID = itemID,
		variant = variant,
		realm = realm,
	}
	ns.PriceShare.Flush()
	return true
end

local function RefreshShownTooltip()
	if GameTooltip == nil or GameTooltip.IsShown == nil or not GameTooltip:IsShown() then
		return
	end
	if GameTooltip.RefreshDataNextUpdate == nil then
		return
	end
	GameTooltip:RefreshDataNextUpdate()
end

local function ShortName(sender)
	if not Readable(sender) or type(sender) ~= "string" or sender == "" then
		return nil
	end
	if Ambiguate == nil then
		return sender
	end
	local short = Ambiguate(sender, "none")
	if not Readable(short) or type(short) ~= "string" or short == "" then
		return nil
	end
	return short
end

local function IsSelf(sender)
	if UnitName == nil then
		return false
	end
	local short = ShortName(sender)
	if short == nil then
		return false
	end
	local player = UnitName("player")
	if not Readable(player) or type(player) ~= "string" or player == "" then
		return false
	end
	return short == player
end

local pendingHeard = {}

local function CoinText(copper)
	if type(copper) ~= "number" or copper <= 0 or copper ~= math.floor(copper) then
		return nil
	end
	if GetCoinTextureString ~= nil then
		local text = GetCoinTextureString(copper, 12)
		if Readable(text) and type(text) == "string" and text ~= "" then
			return text
		end
	end
	return tostring(copper)
end

local function KnownItemName(itemID)
	if C_Item == nil or C_Item.GetItemNameByID == nil then
		return nil
	end
	local name = C_Item.GetItemNameByID(itemID)
	if not Readable(name) or type(name) ~= "string" or name == "" then
		return nil
	end
	return name
end

local function PrintHeard(version, player, item, price)
	if ns.PriceShare.IsDevelopment(Metadata()) ~= true or ns.L == nil then
		return
	end
	local line = ns.PriceShare.HeardLine(ns.L.SHARE_HEARD, version, player, item, price)
	if line ~= nil then
		print(line)
	end
end

function ns.PriceShare.Report(metadata, version, sender, itemID, unit)
	if ns.PriceShare.IsDevelopment(metadata) ~= true then
		return
	end
	local player = ShortName(sender)
	local price = CoinText(unit)
	if player == nil or price == nil or type(itemID) ~= "number" then
		return
	end
	local name = KnownItemName(itemID)
	if name ~= nil then
		PrintHeard(version, player, name, price)
		return
	end
	pendingHeard[#pendingHeard + 1] = {
		version = version,
		player = player,
		itemID = itemID,
		price = price,
	}
	if C_Item ~= nil and C_Item.RequestLoadItemDataByID ~= nil then
		C_Item.RequestLoadItemDataByID(itemID)
		return
	end
	pendingHeard[#pendingHeard] = nil
	PrintHeard(version, player, "#" .. itemID, price)
end

function ns.PriceShare.OnItemData(itemID, success)
	if type(itemID) ~= "number" then
		return
	end
	local name = nil
	if success == true then
		name = KnownItemName(itemID)
	end
	if name == nil then
		name = "#" .. itemID
	end
	local kept = {}
	for index = 1, #pendingHeard do
		local row = pendingHeard[index]
		if row.itemID == itemID then
			PrintHeard(row.version, row.player, name, row.price)
		else
			kept[#kept + 1] = row
		end
	end
	pendingHeard = kept
end

function ns.PriceShare.OnAddonMessage(prefix, text, _, sender)
	if not Readable(prefix) or prefix ~= PREFIX or not Readable(text) or type(text) ~= "string" then
		return
	end
	if IsSelf(sender) then
		return
	end
	local now = time()
	local allowed
	heardCount, heardSecond, allowed = ns.PriceShare.AllowHear(now, heardCount, heardSecond)
	if allowed ~= true then
		return
	end
	local parsed = ns.PriceShare.Parse(text)
	if parsed == nil or type(TabuAucExtDB) ~= "table" then
		return
	end
	if parsed.itemID ~= nil then
		ns.PriceShare.Report(Metadata(), parsed.version, sender, parsed.itemID, parsed.unit)
	end
	ns.PriceShare.Notice(TabuAucExtDB, parsed.version, ns.PriceShare.ReleaseVersion(Metadata()))
	if parsed.itemID == nil or TabuAucExtDB.rememberLastPrice ~= true or ns.LastPrice == nil then
		return
	end
	if ns.LastPrice.RealmKey(parsed.realm) == nil or ns.LastPrice.RealmKey(parsed.realm) ~= ns.LastPrice.CurrentRealm() then
		return
	end
	local wrote = ns.LastPrice.Remember(TabuAucExtDB, {
		remember = true,
		source = "share",
		unit = parsed.unit,
		itemID = parsed.itemID,
		variant = parsed.variant,
		realm = parsed.realm,
		time = now,
	})
	ns.PriceShare.MarkSent(TabuAucExtDB, parsed.realm, parsed.itemID, parsed.variant, now)
	queue[Slot(parsed.itemID, parsed.variant)] = nil
	if wrote then
		RefreshShownTooltip()
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "CHAT_MSG_ADDON" then
		ns.PriceShare.OnAddonMessage(...)
		return
	end
	if event == "ITEM_DATA_LOAD_RESULT" then
		ns.PriceShare.OnItemData(...)
		return
	end
	ns.PriceShare.Sync()
end)
