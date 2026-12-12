local addonName, ns = ...

ns.PriceShare = {}

-- CurseForge substitutes the TOC version only in a published zip.
-- The working copy keeps @project-version@ and announces this number instead.
ns.PriceShare.LAST_PUBLISHED = "1.5.3"
ns.PriceShare.PREFIX = "TabuAucExt"
ns.PriceShare.CHANNEL = "tabuaucext"
ns.PriceShare.INFO = 1
ns.PriceShare.DEBUG = 2

local PREFIX = ns.PriceShare.PREFIX
local CHANNEL = ns.PriceShare.CHANNEL
local QUIET = 300
local RESERVED_CHANNELS = 4
local HEARD_LIMIT = 20
local queue = {}
local waiting = false
local registered = false
local joinAsked = false
local joinNoted = false
local joinFailedNoted = false
local joinedID = nil
local heardCount = 0
local heardSecond = nil
local verbosity
local AnnounceSent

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

local function FillLine(formatText, values)
	if type(formatText) ~= "string" or type(values) ~= "table" then
		return nil
	end
	for index = 1, #values do
		if type(values[index]) ~= "string" or values[index] == "" then
			return nil
		end
	end
	local index = 0
	local line, count = formatText:gsub("%%s", function()
		index = index + 1
		return (values[index]:gsub("%%", "%%%%"))
	end)
	if count ~= #values then
		return nil
	end
	return line
end

function ns.PriceShare.HeardLine(formatText, version, player, item, price)
	return FillLine(formatText, { player, version, item, price })
end

function ns.PriceShare.SentLine(formatText, item, price)
	return FillLine(formatText, { item, price })
end

function ns.PriceShare.Parse(text)
	if type(text) ~= "string" then
		return nil
	end
	local format, version, tail = text:match("^(%d+)|(%d+%.%d+%.%d+)(.*)$")
	if format ~= "1" or ns.PriceShare.Compare(version, version) ~= 0 then
		return nil
	end
	if tail ~= nil and tail ~= "" then
		local itemText, variant, unitText, realm = tail:match("^|(%d+)|(%-?%d+:%-?%d+:%-?%d+)|(%d+)|(%w+)$")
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
	if type(variant) ~= "string" or variant:match("^%-?%d+:%-?%d+:%-?%d+$") == nil then
		return nil
	end
	if type(unit) ~= "number" or unit <= 0 or unit ~= math.floor(unit) then
		return nil
	end
	if ns.LastPrice == nil or ns.LastPrice.RealmKey(realm) == nil then
		return nil
	end
	return string.format("1|%s|%d|%s|%d|%s", version, itemID, variant, unit, ns.LastPrice.RealmKey(realm))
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

function ns.PriceShare.ForgetSent(db, realm, itemID, variant)
	if type(itemID) ~= "number" or type(variant) ~= "string" or ns.LastPrice == nil then
		return false
	end
	local key = ns.LastPrice.RealmKey(realm)
	if key == nil then
		return false
	end
	local slotKey = Slot(itemID, variant)
	local cleared = false
	if type(db) == "table" and type(db.broadcast) == "table" and type(db.broadcast[key]) == "table" then
		if db.broadcast[key][slotKey] ~= nil then
			db.broadcast[key][slotKey] = nil
			cleared = true
		end
	end
	if queue[slotKey] ~= nil then
		queue[slotKey] = nil
		cleared = true
	end
	return cleared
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

function ns.PriceShare.Development()
	return ns.PriceShare.IsDevelopment(Metadata()) == true
end

function ns.PriceShare.Shown(value)
	if value == nil then
		return "nil"
	end
	if issecretvalue ~= nil and issecretvalue(value) then
		return "secret"
	end
	local kind = type(value)
	if kind == "string" or kind == "number" or kind == "boolean" then
		return tostring(value)
	end
	return kind
end

function ns.PriceShare.Print(level, line)
	if verbosity == nil then
		local version = Metadata()
		if ns.PriceShare.IsDevelopment(version) ~= true then
			verbosity = 0
		elseif type(version) == "string" and version:lower():find("debug", 1, true) ~= nil then
			verbosity = ns.PriceShare.DEBUG
		else
			verbosity = ns.PriceShare.INFO
		end
	end
	if type(level) == "number" and type(line) == "string" and verbosity >= level then
		print(line)
	end
end

local function Enabled()
	return type(TabuAucExtDB) == "table" and TabuAucExtDB.rememberLastPrice == true
end

-- The number the client assigned when we joined. Later sends use this memory.
local function ChannelID()
	if type(joinedID) ~= "number" or joinedID <= 0 or joinedID ~= math.floor(joinedID) then
		return nil
	end
	return joinedID
end

function ns.PriceShare.ReadJoinResult(first, second)
	if type(first) == "number" and first > 0 and first == math.floor(first) then
		return first
	end
	if type(second) == "number" and second > 0 and second == math.floor(second) then
		return second
	end
	return nil
end

function ns.PriceShare.SameChannel(name)
	if type(name) ~= "string" then
		return false
	end
	if name:lower() == CHANNEL then
		return true
	end
	local tail = ". " .. CHANNEL
	return #name > #tail and name:sub(-#tail):lower() == tail
end

-- index, clear. clear is true when the client says we left this channel.
function ns.PriceShare.ReadNotice(notice, name, index)
	if not ns.PriceShare.SameChannel(name) then
		return nil, false
	end
	if notice == "YOU_LEFT" then
		return nil, true
	end
	if notice ~= "YOU_JOINED" and notice ~= "YOU_CHANGED" then
		return nil, false
	end
	if type(index) ~= "number" or index <= 0 or index ~= math.floor(index) then
		return nil, false
	end
	return index, false
end

-- Zone chat owns numbers 1 to 4. A saved join put us in 1 and shifted the rest up.
function ns.PriceShare.ReservedSlotsTaken(channels)
	if type(channels) ~= "table" then
		return false
	end
	local taken = {}
	for i = 1, #channels do
		local row = channels[i]
		if type(row) == "table" and row.name ~= CHANNEL and type(row.id) == "number" then
			if row.id >= 1 and row.id <= RESERVED_CHANNELS then
				taken[row.id] = true
			end
		end
	end
	for slot = 1, RESERVED_CHANNELS do
		if taken[slot] ~= true then
			return false
		end
	end
	return true
end

-- The channel sitting just after us, when we are still inside 1 to 4.
function ns.PriceShare.SwapTarget(ourID, channels)
	if type(ourID) ~= "number" or ourID < 1 or ourID > RESERVED_CHANNELS or type(channels) ~= "table" then
		return nil
	end
	local nextID = ourID + 1
	for i = 1, #channels do
		local row = channels[i]
		if type(row) == "table" and row.id == nextID and row.name ~= CHANNEL then
			return nextID
		end
	end
	return nil
end

local function Channels()
	if GetChannelList == nil then
		return {}
	end
	local list = { GetChannelList() }
	local channels = {}
	for i = 1, #list, 3 do
		local id = list[i]
		local name = list[i + 1]
		if type(id) == "number" and type(name) == "string" then
			channels[#channels + 1] = { id = id, name = name }
		end
	end
	return channels
end

local function RememberListed()
	if joinedID ~= nil then
		return
	end
	local channels = Channels()
	for i = 1, #channels do
		local row = channels[i]
		if ns.PriceShare.SameChannel(row.name) then
			joinedID = row.id
			return
		end
	end
end

local swappedFrom = nil

local function MovePastReserved()
	local id = ChannelID()
	local target = ns.PriceShare.SwapTarget(id, Channels())
	if target == nil or C_ChatInfo == nil or C_ChatInfo.SwapChatChannelsByChannelIndex == nil then
		return false
	end
	-- The same slot twice would swap back if the client has not applied the last move.
	if swappedFrom == id then
		swappedFrom = nil
		return false
	end
	swappedFrom = id
	joinedID = nil
	C_ChatInfo.SwapChatChannelsByChannelIndex(id, target)
	return true
end

local function DevLine(formatText, value)
	if type(formatText) ~= "string" then
		return nil
	end
	local line, count = formatText:gsub("%%s", function()
		return (tostring(value):gsub("%%", "%%%%"))
	end)
	if count ~= 1 then
		return nil
	end
	return line
end

local notedHold = {}

local function NoteHold(formatText, value)
	local key = tostring(formatText) .. "\n" .. tostring(value)
	if notedHold[key] then
		return
	end
	local line = DevLine(formatText, value)
	if line == nil then
		return
	end
	notedHold[key] = true
	ns.PriceShare.Print(ns.PriceShare.DEBUG, line)
end

local function NoteJoined(id)
	if joinNoted or ns.L == nil then
		return
	end
	local line = DevLine(ns.L.SHARE_CHANNEL_JOINED, CHANNEL .. " " .. id)
	if line == nil then
		return
	end
	joinNoted = true
	joinFailedNoted = false
	ns.PriceShare.Print(ns.PriceShare.DEBUG, line)
end

local function NoteJoinFailed()
	if joinFailedNoted or ns.L == nil then
		return
	end
	local line = DevLine(ns.L.SHARE_CHANNEL_FAILED, CHANNEL)
	if line == nil then
		return
	end
	joinFailedNoted = true
	joinNoted = false
	ns.PriceShare.Print(ns.PriceShare.DEBUG, line)
end

local function Join()
	if joinAsked or ChannelID() ~= nil then
		return
	end
	if not ns.PriceShare.ReservedSlotsTaken(Channels()) then
		return
	end
	joinAsked = true
	-- A saved permanent join is restored before zone chat and takes number 1.
	local first, second = nil, nil
	if JoinTemporaryChannel ~= nil then
		first, second = JoinTemporaryChannel(CHANNEL)
	elseif JoinChannelByName ~= nil then
		first, second = JoinChannelByName(CHANNEL)
	else
		NoteJoinFailed()
		return
	end
	local index = ns.PriceShare.ReadJoinResult(first, second)
	if index ~= nil then
		joinedID = index
	end
	NoteJoinFailed()
end

local function Leave()
	joinAsked = false
	joinNoted = false
	local id = ChannelID()
	joinedID = nil
	if id == nil or LeaveChannelByName == nil then
		return
	end
	LeaveChannelByName(CHANNEL)
end

-- true when the addon channel has a number. A low number is still moved, but it does not block a send.
local function ChannelSettled()
	if joinedID == nil then
		RememberListed()
	end
	local id = ChannelID()
	if id ~= nil and id <= RESERVED_CHANNELS and MovePastReserved() then
		return false
	end
	if id ~= nil then
		NoteJoined(id)
		return true
	end
	if not ns.PriceShare.ReservedSlotsTaken(Channels()) then
		return false
	end
	if joinAsked then
		NoteJoinFailed()
		joinAsked = false
	end
	Join()
	return false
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

local RETRY = 10

-- AreOutgoingAddonChatMessagesRestricted is true on an ordinary Forever realm.
-- It gates the esports broadcaster, C_Commentator.SendAddonMessage, not this send.
-- Pause only for a chat lockdown or an active Chat addon restriction.
local function SendingPermitted()
	if C_ChatInfo ~= nil and C_ChatInfo.InChatMessagingLockdown ~= nil and C_ChatInfo.InChatMessagingLockdown() then
		return false
	end
	local actions = C_RestrictedActions
	local chatType = Enum ~= nil and Enum.AddOnRestrictionType ~= nil and Enum.AddOnRestrictionType.Chat or nil
	if actions ~= nil and actions.IsAddOnRestrictionActive ~= nil and chatType ~= nil then
		if actions.IsAddOnRestrictionActive(chatType) == true then
			return false
		end
	end
	return true
end

local function ChannelRejected(result)
	local results = Enum ~= nil and Enum.SendAddonMessageResult or nil
	return results ~= nil and result == results.InvalidChannel
end

local notedSend = {}

local function NoteSendResult(result)
	if ns.L == nil then
		return
	end
	local key = tostring(result)
	if notedSend[key] then
		return
	end
	local line = DevLine(ns.L.SHARE_SEND_RESULT, key)
	if line == nil then
		return
	end
	notedSend[key] = true
	ns.PriceShare.Print(ns.PriceShare.DEBUG, line)
end

local function Schedule(delay)
	if waiting or C_Timer == nil or C_Timer.After == nil then
		return
	end
	waiting = true
	C_Timer.After(delay or 1, function()
		waiting = false
		ns.PriceShare.Flush()
	end)
end

function ns.PriceShare.Send(text, channelID)
	ns.PriceShare.Print(ns.PriceShare.DEBUG, "D5 id=" .. ns.PriceShare.Shown(channelID))
	if type(text) == "string" then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "OUT " .. text)
	end
	if type(text) ~= "string" or channelID == nil or not SendingPermitted() then
		return nil
	end
	if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then
		return nil
	end
	AnnounceSent(text)
	return C_ChatInfo.SendAddonMessage(PREFIX, text, "CHANNEL", tostring(channelID))
end

function ns.PriceShare.Flush()
	if not Enabled() then
		queue = {}
		Leave()
		return
	end
	Register()
	local key, entry = next(queue)
	if key == nil or type(entry) ~= "table" then
		if not ChannelSettled() then
			Schedule()
		end
		return
	end
	if not ChannelSettled() then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D4 settle " .. ns.PriceShare.Shown(ChannelID()))
		Schedule()
	end
	local id = ChannelID()
	if id == nil then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D4 no-id")
		if entry.handed ~= true then
			entry.handed = true
			ns.PriceShare.Send(entry.text, nil)
		end
		Schedule()
		return
	end
	ns.PriceShare.Print(ns.PriceShare.DEBUG, "D4 id " .. ns.PriceShare.Shown(id))
	local result = ns.PriceShare.Send(entry.text, id)
	NoteSendResult(result)
	if not Sent(result) then
		if ChannelRejected(result) then
			Leave()
		end
		Schedule(RETRY)
		return
	end
	queue[key] = nil
	ns.PriceShare.MarkSent(TabuAucExtDB, entry.realm, entry.itemID, entry.variant, time())
	if next(queue) ~= nil then
		Schedule()
	end
end

function ns.PriceShare.Sync()
	ns.PriceShare.Flush()
end

function ns.PriceShare.Offer(itemID, variant, unit)
	if not Enabled() then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D3 off")
		return false
	end
	local realm = ns.LastPrice ~= nil and ns.LastPrice.CurrentRealm() or nil
	local now = time()
	if not ns.PriceShare.Due(ns.PriceShare.SentAt(TabuAucExtDB, realm, itemID, variant), now) then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D3 quiet " .. ns.PriceShare.Shown(itemID))
		if ns.L ~= nil then
			NoteHold(ns.L.SHARE_SEND_QUIET, tostring(itemID))
		end
		return false
	end
	local version = ns.PriceShare.ReleaseVersion(Metadata())
	local text = ns.PriceShare.Message(version, itemID, variant, unit, realm)
	if text == nil then
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D3 bad " .. ns.PriceShare.Shown(version) .. " " .. ns.PriceShare.Shown(itemID) .. " " .. ns.PriceShare.Shown(variant) .. " " .. ns.PriceShare.Shown(unit) .. " " .. ns.PriceShare.Shown(realm))
		return false
	end
	ns.PriceShare.Print(ns.PriceShare.DEBUG, "D3 " .. text)
	queue[Slot(itemID, variant)] = {
		text = text,
		itemID = itemID,
		variant = variant,
		realm = realm,
	}
	ns.PriceShare.Flush()
	return true
end

local function ShortName(sender, context)
	if not Readable(sender) or type(sender) ~= "string" or sender == "" then
		return nil
	end
	if Ambiguate == nil then
		return sender
	end
	local short = Ambiguate(sender, context or "none")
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
	local currency = C_CurrencyInfo
	if currency ~= nil and currency.GetCoinTextureString ~= nil then
		local text = currency.GetCoinTextureString(copper)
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

local function PrintInfo(tag, line)
	if type(line) ~= "string" then
		return
	end
	ns.PriceShare.Print(ns.PriceShare.INFO, tag .. line)
end

local function PrintHeard(version, player, item, price)
	if ns.L == nil then
		return
	end
	PrintInfo("[in] ", ns.PriceShare.HeardLine(ns.L.SHARE_HEARD, version, player, item, price))
end

local function PrintSent(item, price)
	if ns.L == nil then
		return
	end
	PrintInfo("[out] ", ns.PriceShare.SentLine(ns.L.SHARE_SENT, item, price))
end

local function DeliverPrice(row, name)
	if row.sent == true then
		PrintSent(name, row.price)
		return
	end
	PrintHeard(row.version, row.player, name, row.price)
end

local function ShowWhenNamed(row)
	local name = KnownItemName(row.itemID)
	if name ~= nil then
		DeliverPrice(row, name)
		return
	end
	pendingHeard[#pendingHeard + 1] = row
	if C_Item ~= nil and C_Item.RequestLoadItemDataByID ~= nil then
		C_Item.RequestLoadItemDataByID(row.itemID)
		return
	end
	pendingHeard[#pendingHeard] = nil
	DeliverPrice(row, "#" .. row.itemID)
end

function AnnounceSent(text)
	if ns.PriceShare.Development() ~= true then
		return
	end
	local parsed = ns.PriceShare.Parse(text)
	if parsed == nil or type(parsed.itemID) ~= "number" then
		return
	end
	local price = CoinText(parsed.unit)
	if price == nil then
		return
	end
	ShowWhenNamed({
		sent = true,
		itemID = parsed.itemID,
		price = price,
	})
end

function ns.PriceShare.Report(metadata, version, sender, itemID, unit)
	if ns.PriceShare.Development() ~= true then
		return
	end
	local player = ShortName(sender, "short")
	local price = CoinText(unit)
	if player == nil or price == nil or type(itemID) ~= "number" then
		return
	end
	ShowWhenNamed({
		version = version,
		player = player,
		itemID = itemID,
		price = price,
	})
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
			DeliverPrice(row, name)
		else
			kept[#kept + 1] = row
		end
	end
	pendingHeard = kept
end

function ns.PriceShare.OnChannelNotice(notice, _, _, channelName, _, _, _, index, baseName)
	local name = baseName
	if type(name) ~= "string" or name == "" then
		name = channelName
	end
	local remembered, clear = ns.PriceShare.ReadNotice(notice, name, index)
	if clear then
		joinedID = nil
		joinNoted = false
		return
	end
	if remembered ~= nil then
		joinedID = remembered
	end
end

function ns.PriceShare.OnAddonMessage(prefix, text, _, sender)
	if not Readable(prefix) or prefix ~= PREFIX or not Readable(text) or type(text) ~= "string" then
		return
	end
	ns.PriceShare.Print(ns.PriceShare.DEBUG, "IN " .. text)
	if IsSelf(sender) and ns.PriceShare.Development() ~= true then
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
	local house = ns.LastPrice.CurrentRealm()
	if house == nil or ns.LastPrice.RealmKey(parsed.realm) ~= house then
		return
	end
	local wrote = ns.LastPrice.Remember(TabuAucExtDB, {
		remember = true,
		source = "share",
		unit = parsed.unit,
		itemID = parsed.itemID,
		variant = parsed.variant,
		realm = house,
		time = now,
	})
	ns.PriceShare.MarkSent(TabuAucExtDB, house, parsed.itemID, parsed.variant, now)
	queue[Slot(parsed.itemID, parsed.variant)] = nil
	if wrote and ns.LastPrice.RefreshShownTooltip ~= nil then
		ns.LastPrice.RefreshShownTooltip()
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("CHANNEL_UI_UPDATE")
frame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "PLAYER_LOGIN" then
		local meta = "no-api"
		if C_AddOns ~= nil and C_AddOns.GetAddOnMetadata ~= nil then
			meta = ns.PriceShare.Shown(C_AddOns.GetAddOnMetadata(addonName, "Version"))
		end
		ns.PriceShare.Print(ns.PriceShare.DEBUG, "D0 meta=" .. meta)
	end
	if event == "CHAT_MSG_CHANNEL_NOTICE" then
		ns.PriceShare.OnChannelNotice(...)
		return
	end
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
ns.PriceShare.Print(ns.PriceShare.DEBUG, "D0 file")
