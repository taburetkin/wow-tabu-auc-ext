local addonName, ns = ...

ns.BagSell = {}

function ns.BagSell.IsCarriedBag(bagID, lastBagID)
	if type(bagID) ~= "number" or type(lastBagID) ~= "number" then
		return false
	end
	if bagID < 0 or bagID > lastBagID then
		return false
	end
	return true
end

-- true: full color. false: the bag-search dim. nil: leave the button alone.
function ns.BagSell.ShouldMatch(query)
	if query.carriedBag ~= true then
		return nil
	end
	if query.searchFiltered == true then
		return false
	end
	if query.hasItem ~= true or query.auctionOpen ~= true or query.dimBags ~= true then
		return true
	end
	-- Unknown sellability must not clear a dim already on the button.
	if query.canSell == nil then
		return nil
	end
	-- Trash stays bright. The junk coin is the marker.
	if query.trash == true then
		return true
	end
	if query.canSell ~= true then
		return false
	end
	if query.dimPoor == true and query.poorQuality == true then
		return false
	end
	return true
end

local function OptionMissing(key)
	return type(TabuAucExtDB) ~= "table" or type(TabuAucExtDB[key]) ~= "boolean"
end

function ns.BagSell.OptionOn(key)
	if OptionMissing(key) then
		return true
	end
	return TabuAucExtDB[key]
end

local function AuctionIsOpen()
	return AuctionHouseFrame ~= nil and AuctionHouseFrame.IsShown ~= nil and AuctionHouseFrame:IsShown()
end

-- Bag paint and the trash click stay off at the bank. A hook on the bag open
-- path runs inside the bank setup and blocks buying a bank slot.
function ns.BagSell.BagsActive()
	if AuctionIsOpen() then
		return true
	end
	return MerchantFrame ~= nil and MerchantFrame.IsShown ~= nil and MerchantFrame:IsShown()
end

local function LastCarriedBag()
	if type(NUM_TOTAL_BAG_FRAMES) == "number" then
		return NUM_TOTAL_BAG_FRAMES
	end
	return nil
end

local function Readable(value)
	return value ~= nil and not issecretvalue(value)
end

local function PoorQuality()
	if Enum ~= nil and Enum.ItemQuality ~= nil and Enum.ItemQuality.Poor ~= nil then
		return Enum.ItemQuality.Poor
	end
	return 0
end

local function IsPoor(info)
	if info == nil or not Readable(info.quality) then
		return false
	end
	return info.quality == PoorQuality()
end

function ns.BagSell.Sellable(location)
	if location == nil or C_AuctionHouse == nil or C_AuctionHouse.IsSellItemValid == nil then
		return nil
	end
	if location.IsValid == nil or location:IsValid() ~= true then
		return nil
	end
	local sellable = C_AuctionHouse.IsSellItemValid(location, false)
	if not Readable(sellable) then
		return nil
	end
	return sellable == true
end

local function CanSell(bagID, slot)
	if ItemLocation == nil then
		return nil
	end
	local location = ItemLocation:CreateFromBagAndSlot(bagID, slot)
	return ns.BagSell.Sellable(location)
end

local function UnitVendorPrice(item)
	if C_Item == nil or C_Item.GetItemInfo == nil or not Readable(item) then
		return nil
	end
	local price = select(11, C_Item.GetItemInfo(item))
	if not Readable(price) or type(price) ~= "number" or price <= 0 then
		return nil
	end
	return price
end

local function SlotVendor(location, info)
	local price = nil
	if location ~= nil and C_Item ~= nil and C_Item.GetItemLink ~= nil then
		price = UnitVendorPrice(C_Item.GetItemLink(location))
	end
	if price == nil and info ~= nil then
		price = UnitVendorPrice(info.hyperlink)
	end
	if price == nil and info ~= nil then
		price = UnitVendorPrice(info.itemID)
	end
	return price
end

-- nil: the item key or the vendor price cannot be read, so the overlay stays as it is.
local function SlotTrash(bagID, slot, info)
	if ns.LastPrice == nil or ns.LastPrice.TrashFor == nil or ns.LastPrice.MinProfit == nil then
		return false
	end
	if C_AuctionHouse == nil or C_AuctionHouse.GetItemKeyFromItem == nil or ItemLocation == nil then
		return false
	end
	local location = ItemLocation:CreateFromBagAndSlot(bagID, slot)
	if location == nil or location.IsValid == nil or not location:IsValid() then
		return nil
	end
	local key = C_AuctionHouse.GetItemKeyFromItem(location)
	if not Readable(key) then
		return nil
	end
	local vendor = SlotVendor(location, info)
	local percent = nil
	if ns.TrashCutPercent ~= nil then
		percent = ns.TrashCutPercent()
	end
	return ns.LastPrice.TrashFor(TabuAucExtDB, key, vendor, percent, ns.LastPrice.MinProfit())
end

-- nil: leave the icon. true: show ours. false: hide only a coin we showed.
function ns.BagSell.ShouldCoin(query)
	if query.carriedBag ~= true then
		return nil
	end
	if query.blizzardCoin == nil then
		return nil
	end
	-- Gray items already have the game's coin at a vendor. Do not draw a second one.
	if query.blizzardCoin == true then
		return false
	end
	if query.hasItem ~= true then
		return false
	end
	if query.trash == nil then
		return nil
	end
	return query.trash == true
end

-- Saved click names stay English. The default is Alt and the right mouse button.
local TRASH_CLICKS = {
	["alt-right"] = { button = "RightButton", alt = true, ctrl = false, shift = false, label = "TRASH_CLICK_ALT_RIGHT" },
	["ctrl-right"] = { button = "RightButton", alt = false, ctrl = true, shift = false, label = "TRASH_CLICK_CTRL_RIGHT" },
	["shift-right"] = { button = "RightButton", alt = false, ctrl = false, shift = true, label = "TRASH_CLICK_SHIFT_RIGHT" },
	["shift-alt-right"] = { button = "RightButton", alt = true, ctrl = false, shift = true, label = "TRASH_CLICK_SHIFT_ALT_RIGHT" },
	right = { button = "RightButton", alt = false, ctrl = false, shift = false, label = "TRASH_CLICK_RIGHT" },
}

function ns.BagSell.TrashClick()
	local value = type(TabuAucExtDB) == "table" and TabuAucExtDB.trashClick
	if TRASH_CLICKS[value] == nil then
		return "alt-right"
	end
	return value
end

function ns.BagSell.ClickLabel(binding)
	local want = TRASH_CLICKS[binding]
	if want == nil then
		want = TRASH_CLICKS["alt-right"]
	end
	local text = ns.L[want.label]
	if type(text) ~= "string" or text == "" then
		return nil
	end
	return text
end

-- nil unless this bag slot can take the trash click right now.
function ns.BagSell.HintForBag(bagID)
	if type(ns.L.TRASH_CLICK_HINT) ~= "string" then
		return nil
	end
	if not ns.BagSell.IsCarriedBag(bagID, LastCarriedBag()) then
		return nil
	end
	local label = ns.BagSell.ClickLabel(ns.BagSell.TrashClick())
	if label == nil then
		return nil
	end
	return string.format(ns.L.TRASH_CLICK_HINT, label)
end

function ns.BagSell.SellTrashOn()
	return type(TabuAucExtDB) == "table" and TabuAucExtDB.sellTrash == true
end

-- Alt or Ctrl, before the click. The layer has to be up to receive the release.
-- Turning it on after the right button is already down leaves that click on the bag.
-- Shift and a plain right click stay with the game.
function ns.BagSell.CatcherArmed(binding, keys)
	local want = TRASH_CLICKS[binding]
	if want == nil or want.shift or (not want.alt and not want.ctrl) then
		return false
	end
	if type(keys) ~= "table" then
		return false
	end
	return (keys.alt == true) == want.alt and (keys.ctrl == true) == want.ctrl and (keys.shift == true) == want.shift
end

function ns.BagSell.ClickMatches(binding, click)
	local want = TRASH_CLICKS[binding]
	if want == nil then
		want = TRASH_CLICKS["alt-right"]
	end
	if type(click) ~= "table" or click.button ~= want.button then
		return false
	end
	if (click.alt == true) ~= want.alt then
		return false
	end
	if (click.ctrl == true) ~= want.ctrl then
		return false
	end
	if (click.shift == true) ~= want.shift then
		return false
	end
	return true
end

-- The game already used this click to split, link, dress, or socket.
function ns.BagSell.StockTakesClick(query)
	if type(query) ~= "table" then
		return false
	end
	return query.expand == true or query.chatLink == true or query.dress == true or query.split == true
end

function ns.BagSell.ShouldToggle(query)
	if type(query) ~= "table" or ns.BagSell.StockTakesClick(query) then
		return false
	end
	return ns.BagSell.ClickMatches(query.binding, query.click)
end

-- Gray junk is sold by the game. Ours are the rest, and only while the option is on.
function ns.BagSell.ShouldSellSlot(query)
	if type(query) ~= "table" or query.sellTrash ~= true or query.merchantOpen ~= true or query.carriedBag ~= true then
		return false
	end
	if query.excludedBag == true or query.hasItem ~= true or query.poor == true or query.noValue == true or query.locked == true then
		return false
	end
	return query.trash == true
end

-- nil: leave the vendor button alone. true: it can be pressed. false: nothing to sell.
function ns.BagSell.JunkButtonEnabled(query)
	if type(query) ~= "table" or query.shown ~= true then
		return nil
	end
	if query.sellTrash == true and query.ourTrash == true then
		return true
	end
	if query.grayJunk == true then
		return true
	end
	if query.grayJunk == nil then
		return nil
	end
	return false
end

local function MerchantIsOpen()
	return MerchantFrame ~= nil and MerchantFrame.IsShown ~= nil and MerchantFrame:IsShown()
end

local function SellJunkShown()
	return MerchantSellAllJunkButton ~= nil
		and MerchantSellAllJunkButton.IsShown ~= nil
		and MerchantSellAllJunkButton:IsShown()
end

-- Same rule as ContainerFrameItemButtonMixin:UpdateJunkItem. nil: quality cannot be read.
local function BlizzardCoin(info)
	if not MerchantIsOpen() then
		return false
	end
	if info ~= nil and info.quality ~= nil and not Readable(info.quality) then
		return nil
	end
	if info ~= nil and info.hasNoValue ~= nil and not Readable(info.hasNoValue) then
		return nil
	end
	if not IsPoor(info) then
		return false
	end
	if info ~= nil and Readable(info.hasNoValue) and info.hasNoValue == true then
		return false
	end
	return true
end

-- Owned dim is not stored on the item button. A tainted matchesSearch is read
-- by the bag refresh that runs inside an item use and blocks that use.
-- Our own child draws the dim. The bag's search overlay is left alone, and
-- the button click script is not wrapped, so a protected click is not blocked.
-- Setting OnMouseUp turns clicks on. EnableMouse(false) only stops motion,
-- so the child keeps the click and the item never receives it.
local slotFrames = setmetatable({}, { __mode = "k" })
local slotFrameList = {}
local catcherArmed = false

local function SetCatcherClicks(frame, armed)
	frame:EnableMouse(armed == true)
	if frame.SetMouseClickEnabled ~= nil then
		frame:SetMouseClickEnabled(armed == true)
	end
end

local OnBagClick

local function SlotFrame(button)
	local frame = slotFrames[button]
	if frame ~= nil then
		local level = button.GetFrameLevel ~= nil and button:GetFrameLevel() or nil
		if type(level) == "number" then
			frame:SetFrameLevel(level + 5)
		end
		return frame
	end
	frame = CreateFrame("Frame", nil, button)
	frame:SetAllPoints()
	local dim = frame:CreateTexture(nil, "OVERLAY")
	dim:SetAllPoints()
	dim:SetColorTexture(0, 0, 0, 0.8)
	dim:Hide()
	frame.dim = dim
	-- The bag hides its JunkIcon unless the item is gray at a vendor.
	-- A child under the icon is invisible, so this frame sits above the slot.
	local coin = frame:CreateTexture(nil, "OVERLAY", nil, 7)
	coin:SetAtlas("bags-junkcoin", true)
	coin:SetSize(20, 20)
	coin:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
	coin:Hide()
	frame.coin = coin
	frame:SetScript("OnMouseUp", function(_, mouseButton)
		OnBagClick(button, mouseButton)
	end)
	slotFrames[button] = frame
	slotFrameList[#slotFrameList + 1] = frame
	SetCatcherClicks(frame, catcherArmed)
	local level = button.GetFrameLevel ~= nil and button:GetFrameLevel() or nil
	if type(level) == "number" then
		frame:SetFrameLevel(level + 5)
	end
	frame:Show()
	return frame
end

local function ApplyOverlay(button, dim)
	local frame = SlotFrame(button)
	if dim then
		frame.dim:Show()
		return
	end
	frame.dim:Hide()
end

local function ClearBagMarks()
	catcherArmed = false
	for i = 1, #slotFrameList do
		local frame = slotFrameList[i]
		SetCatcherClicks(frame, false)
		frame.dim:Hide()
		frame.coin:Hide()
	end
end

local function ApplyCoin(button, show)
	if show == nil then
		return
	end
	local frame = SlotFrame(button)
	if show then
		frame.coin:Show()
		return
	end
	frame.coin:Hide()
end

local function PaintButton(button)
	if button == nil or button.GetBagID == nil then
		return
	end
	local lastBag = LastCarriedBag()
	local bagID = button:GetBagID()
	if not Readable(bagID) then
		return
	end
	if not ns.BagSell.IsCarriedBag(bagID, lastBag) then
		return
	end
	local slot = button:GetID()
	local info = C_Container.GetContainerItemInfo(bagID, slot)
	if info ~= nil and issecretvalue(info) then
		return
	end
	if info ~= nil and info.itemID ~= nil and not Readable(info.itemID) then
		return
	end
	if info ~= nil and info.isFiltered ~= nil and not Readable(info.isFiltered) then
		return
	end
	local filtered = info ~= nil and Readable(info.isFiltered) and info.isFiltered == true
	local hasItem = info ~= nil and Readable(info.itemID)
	local auctionOpen = AuctionIsOpen()
	local dimBags = ns.BagSell.OptionOn("dimBags")
	local dimPoor = ns.BagSell.OptionOn("dimPoor")
	local canSell = true
	local poorQuality = false
	local trash = false
	local sellJunk = SellJunkShown()
	local coinTrash = nil
	local skipDim = false
	if auctionOpen and hasItem and dimBags then
		canSell = CanSell(bagID, slot)
		if canSell == nil then
			skipDim = true
		elseif dimPoor then
			poorQuality = IsPoor(info)
		end
	end
	if hasItem then
		local judged = SlotTrash(bagID, slot, info)
		if judged ~= nil then
			trash = judged == true
			coinTrash = trash
		end
	end
	local matches = ns.BagSell.ShouldMatch({
		carriedBag = true,
		searchFiltered = filtered,
		hasItem = hasItem,
		auctionOpen = auctionOpen,
		canSell = canSell,
		poorQuality = poorQuality,
		dimBags = dimBags,
		dimPoor = dimPoor,
		trash = trash,
	})
	if not skipDim and matches ~= nil then
		ApplyOverlay(button, matches == false)
	end
	local coin = ns.BagSell.ShouldCoin({
		carriedBag = true,
		sellJunkShown = sellJunk,
		auctionOpen = auctionOpen,
		hasItem = hasItem,
		blizzardCoin = BlizzardCoin(info),
		trash = coinTrash,
	})
	ApplyCoin(button, coin)
end

local function PaintFrame(frame)
	if frame == nil or frame.EnumerateValidItems == nil then
		return
	end
	for _, button in frame:EnumerateValidItems() do
		-- One unreadable slot must not stop the rest of the bag.
		pcall(PaintButton, button)
	end
end

function ns.BagSell.RefreshOpenBags()
	if ContainerFrameUtil_EnumerateContainerFrames == nil then
		return
	end
	for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
		if frame:IsShown() then
			PaintFrame(frame)
		end
	end
end

local RefreshOpenBags = ns.BagSell.RefreshOpenBags

local sellQueue = nil
local sellPending = nil

local function MerchantIsSelling()
	return MerchantFrame ~= nil and MerchantFrame.IsShown ~= nil and MerchantFrame:IsShown()
		and (MerchantSellAllJunkButton == nil or MerchantSellAllJunkButton.IsShown == nil or MerchantSellAllJunkButton:IsShown())
end

local function ExcludedBag(bagID)
	local backpack = bagID == 0
	if Enum ~= nil and Enum.BagIndex ~= nil and Enum.BagIndex.Backpack ~= nil then
		backpack = bagID == Enum.BagIndex.Backpack
	end
	if backpack and C_Container.GetBackpackSellJunkDisabled ~= nil then
		return C_Container.GetBackpackSellJunkDisabled() == true
	end
	if C_Container.GetBagSlotFlag ~= nil and Enum ~= nil and Enum.BagSlotFlags ~= nil and Enum.BagSlotFlags.ExcludeJunkSell ~= nil then
		return C_Container.GetBagSlotFlag(bagID, Enum.BagSlotFlags.ExcludeJunkSell) == true
	end
	return false
end

local listener

local function StopSell()
	sellQueue = nil
	sellPending = nil
	if listener ~= nil then
		listener:UnregisterEvent("ITEM_LOCK_CHANGED")
	end
end

local function SlotShouldSell(bagID, slot)
	local lastBag = LastCarriedBag()
	local info = C_Container.GetContainerItemInfo(bagID, slot)
	if info ~= nil and issecretvalue(info) then
		return false
	end
	local hasItem = info ~= nil and Readable(info.itemID)
	local locked = info ~= nil and Readable(info.isLocked) and info.isLocked == true
	local noValue = info ~= nil and Readable(info.hasNoValue) and info.hasNoValue == true
	local trash = false
	if hasItem then
		trash = SlotTrash(bagID, slot)
	end
	return ns.BagSell.ShouldSellSlot({
		sellTrash = ns.BagSell.SellTrashOn(),
		merchantOpen = MerchantIsSelling(),
		carriedBag = ns.BagSell.IsCarriedBag(bagID, lastBag),
		excludedBag = ExcludedBag(bagID),
		hasItem = hasItem,
		poor = IsPoor(info),
		noValue = noValue,
		locked = locked,
		trash = trash == true,
	})
end

local function SellHead()
	while sellQueue ~= nil and MerchantIsSelling() do
		local entry = table.remove(sellQueue, 1)
		if entry == nil then
			StopSell()
			return
		end
		if SlotShouldSell(entry.bag, entry.slot) and C_Container.UseContainerItem ~= nil then
			local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
			if info ~= nil and issecretvalue(info) then
				info = nil
			end
			local itemID = nil
			if info ~= nil and Readable(info.itemID) then
				itemID = info.itemID
			end
			if itemID ~= nil then
				sellPending = {
					bag = entry.bag,
					slot = entry.slot,
					itemID = itemID,
					checks = 0,
				}
				pcall(C_Container.UseContainerItem, entry.bag, entry.slot)
				return
			end
		end
	end
	StopSell()
end

local function AdvanceSell()
	if sellPending == nil then
		return
	end
	sellPending.checks = sellPending.checks + 1
	local info = C_Container.GetContainerItemInfo(sellPending.bag, sellPending.slot)
	if info ~= nil and issecretvalue(info) then
		return
	end
	local same = info ~= nil and Readable(info.itemID) and info.itemID == sellPending.itemID
	local locked = info ~= nil and Readable(info.isLocked) and info.isLocked == true
	if not same or (not locked and sellPending.checks >= 2) then
		sellPending = nil
		SellHead()
	end
end

local function VisitCarriedSlots(visit)
	local lastBag = LastCarriedBag()
	if lastBag == nil or C_Container.GetContainerNumSlots == nil then
		return
	end
	for bagID = 0, lastBag do
		if ns.BagSell.IsCarriedBag(bagID, lastBag) then
			local slots = C_Container.GetContainerNumSlots(bagID)
			if issecretvalue ~= nil and issecretvalue(slots) then
				slots = nil
			end
			if type(slots) == "number" then
				for slot = 1, slots do
					if visit(bagID, slot) then
						return
					end
				end
			end
		end
	end
end

local function AnyTrashToSell()
	local found = false
	VisitCarriedSlots(function(bagID, slot)
		if SlotShouldSell(bagID, slot) then
			found = true
			return true
		end
	end)
	return found
end

local function GrayJunkPresent()
	if C_MerchantFrame == nil or C_MerchantFrame.GetNumJunkItems == nil then
		return nil
	end
	local count = C_MerchantFrame.GetNumJunkItems()
	if not Readable(count) or type(count) ~= "number" then
		return nil
	end
	return count > 0
end

local function ButtonIsEnabled(button)
	if button == nil or button.IsEnabled == nil then
		return nil
	end
	local enabled = button:IsEnabled()
	if not Readable(enabled) then
		return nil
	end
	return enabled == true or enabled == 1
end

local sellableTrash = false

local function ApplyJunkButton()
	local enabled = ns.BagSell.JunkButtonEnabled({
		shown = SellJunkShown(),
		sellTrash = ns.BagSell.SellTrashOn(),
		ourTrash = sellableTrash,
		grayJunk = GrayJunkPresent(),
	})
	if enabled == nil or MerchantSellAllJunkButton == nil or MerchantSellAllJunkButton.SetEnabled == nil then
		return
	end
	if ButtonIsEnabled(MerchantSellAllJunkButton) == enabled then
		return
	end
	MerchantSellAllJunkButton:SetEnabled(enabled)
	if MerchantSellAllJunkButton.Icon ~= nil and MerchantSellAllJunkButton.Icon.SetDesaturated ~= nil then
		MerchantSellAllJunkButton.Icon:SetDesaturated(enabled ~= true)
	end
end

local function RefreshJunkButton()
	sellableTrash = AnyTrashToSell()
	ApplyJunkButton()
end

-- MerchantFrame_Update disables the button whenever gray junk is absent.
-- Run after that update. Do not hook bag opens: that taints buying a bank slot.
local junkHooked = false

local function HookJunkButton()
	if junkHooked or hooksecurefunc == nil or type(MerchantFrame_Update) ~= "function" then
		return
	end
	junkHooked = true
	hooksecurefunc("MerchantFrame_Update", RefreshJunkButton)
end

local function BeginSell()
	if sellQueue ~= nil or not ns.BagSell.SellTrashOn() or not MerchantIsSelling() then
		return
	end
	sellQueue = {}
	VisitCarriedSlots(function(bagID, slot)
		if SlotShouldSell(bagID, slot) then
			sellQueue[#sellQueue + 1] = { bag = bagID, slot = slot }
		end
	end)
	if #sellQueue == 0 then
		sellQueue = nil
		return
	end
	listener:RegisterEvent("BAG_UPDATE")
	listener:RegisterEvent("ITEM_LOCK_CHANGED")
	SellHead()
end

OnBagClick = function(button, mouseButton)
	if button == nil or button.GetBagID == nil or ns.LastPrice == nil or ns.LastPrice.ToggleTrash == nil then
		return
	end
	local bagID = button:GetBagID()
	if not Readable(bagID) or not ns.BagSell.IsCarriedBag(bagID, LastCarriedBag()) then
		return
	end
	local slot = button:GetID()
	local click = {
		button = mouseButton,
		alt = IsAltKeyDown ~= nil and IsAltKeyDown() == true,
		ctrl = IsControlKeyDown ~= nil and IsControlKeyDown() == true,
		shift = IsShiftKeyDown ~= nil and IsShiftKeyDown() == true,
	}
	-- Our frame took this click, so the bag button did not split, link, dress, or socket.
	if not ns.BagSell.ShouldToggle({
		binding = ns.BagSell.TrashClick(),
		click = click,
		expand = false,
		chatLink = false,
		dress = false,
		split = false,
	}) then
		return
	end
	if C_AuctionHouse == nil or C_AuctionHouse.GetItemKeyFromItem == nil or ItemLocation == nil then
		return
	end
	local location = ItemLocation:CreateFromBagAndSlot(bagID, slot)
	if location == nil or location.IsValid == nil or not location:IsValid() then
		return
	end
	local key = C_AuctionHouse.GetItemKeyFromItem(location)
	if not Readable(key) then
		return
	end
	local vendor = SlotVendor(location)
	local percent = nil
	if ns.TrashCutPercent ~= nil then
		percent = ns.TrashCutPercent()
	end
	if ns.LastPrice.ToggleTrash(TabuAucExtDB, key, vendor, percent, ns.LastPrice.MinProfit()) == nil then
		return
	end
	RefreshOpenBags()
	RefreshJunkButton()
	if GameTooltip ~= nil and GameTooltip.IsShown ~= nil and GameTooltip:IsShown() and GameTooltip.RefreshDataNextUpdate ~= nil then
		GameTooltip:RefreshDataNextUpdate()
	end
end

local shownBags = ""
local sellJunkWasShown = false

local function ShownBags()
	if ContainerFrameUtil_EnumerateContainerFrames == nil then
		return ""
	end
	local names = {}
	for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
		if frame:IsShown() then
			names[#names + 1] = frame.GetName ~= nil and frame:GetName() or ""
		end
	end
	return table.concat(names, ";")
end

local function SyncCatchers()
	local keys = {
		alt = IsAltKeyDown ~= nil and IsAltKeyDown() == true,
		ctrl = IsControlKeyDown ~= nil and IsControlKeyDown() == true,
		shift = IsShiftKeyDown ~= nil and IsShiftKeyDown() == true,
	}
	local armed = ns.BagSell.CatcherArmed(ns.BagSell.TrashClick(), keys)
	if armed == catcherArmed then
		return
	end
	catcherArmed = armed
	for i = 1, #slotFrameList do
		SetCatcherClicks(slotFrameList[i], armed)
	end
end

local function WatchBags()
	listener:RegisterEvent("BAG_UPDATE")
	listener:SetScript("OnUpdate", function()
		local shown = ShownBags()
		if shown == "" then
			if shownBags ~= "" then
				ClearBagMarks()
				shownBags = ""
			end
			sellJunkWasShown = SellJunkShown()
			return
		end
		SyncCatchers()
		local junk = SellJunkShown()
		if junk ~= sellJunkWasShown or shown ~= shownBags then
			sellJunkWasShown = junk
			shownBags = shown
			RefreshOpenBags()
		end
	end)
	sellJunkWasShown = SellJunkShown()
	shownBags = ShownBags()
	RefreshOpenBags()
	RefreshJunkButton()
end

local function OnEvent(_, event)
	if event == "PLAYER_LOGIN" then
		WatchBags()
		return
	end
	if event == "AUCTION_HOUSE_CLOSED" or event == "MERCHANT_CLOSED" then
		if event == "MERCHANT_CLOSED" then
			StopSell()
		end
		RefreshOpenBags()
		RefreshJunkButton()
		return
	end
	if event == "MERCHANT_SHOW" then
		HookJunkButton()
	end
	if event == "AUCTION_HOUSE_SHOW" or event == "MERCHANT_SHOW" or event == "AUCTION_HOUSE_AUCTION_CREATED" then
		WatchBags()
	end
	if event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" then
		RefreshOpenBags()
		RefreshJunkButton()
		AdvanceSell()
	end
end

listener = CreateFrame("Frame")
listener:RegisterEvent("PLAYER_LOGIN")
listener:RegisterEvent("AUCTION_HOUSE_SHOW")
listener:RegisterEvent("AUCTION_HOUSE_CLOSED")
listener:RegisterEvent("AUCTION_HOUSE_AUCTION_CREATED")
listener:RegisterEvent("MERCHANT_SHOW")
listener:RegisterEvent("MERCHANT_CLOSED")
listener:SetScript("OnEvent", OnEvent)

if EventRegistry ~= nil and EventRegistry.RegisterCallback ~= nil then
	EventRegistry:RegisterCallback("MerchantFrame.SellAllJunkButtonConfirmed", function()
		BeginSell()
	end, listener)
end

local function DefaultOn(key)
	if type(TabuAucExtDB) ~= "table" then
		TabuAucExtDB = {}
	end
	if OptionMissing(key) then
		TabuAucExtDB[key] = true
	end
end

function ns.BagSell.AddOptions(category)
	if category == nil or Settings == nil or Settings.RegisterAddOnSetting == nil or Settings.CreateCheckbox == nil then
		return
	end
	DefaultOn("dimBags")
	DefaultOn("dimPoor")
	local bags = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_dimBags",
		"dimBags",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.DIM_BAGS_OPTION,
		true
	)
	local poor = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_dimPoor",
		"dimPoor",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.DIM_POOR_OPTION,
		true
	)
	local function Refresh()
		RefreshOpenBags()
	end
	bags:SetValueChangedCallback(Refresh)
	poor:SetValueChangedCallback(Refresh)
	local parent = Settings.CreateCheckbox(category, bags, ns.L.DIM_BAGS_OPTION_TIP)
	local child = Settings.CreateCheckbox(category, poor, ns.L.DIM_POOR_OPTION_TIP)
	child:SetParentInitializer(parent, function()
		return bags:GetValue()
	end)
	if type(TabuAucExtDB.sellTrash) ~= "boolean" then
		TabuAucExtDB.sellTrash = false
	end
	if TRASH_CLICKS[TabuAucExtDB.trashClick] == nil then
		TabuAucExtDB.trashClick = "alt-right"
	end
	local sell = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_sellTrash",
		"sellTrash",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.SELL_TRASH_OPTION,
		false
	)
	Settings.CreateCheckbox(category, sell, ns.L.SELL_TRASH_OPTION_TIP)
	sell:SetValueChangedCallback(RefreshJunkButton)
	if Settings.CreateDropdown == nil or Settings.CreateControlTextContainer == nil or Settings.VarType == nil or Settings.VarType.String == nil then
		return
	end
	local click = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_trashClick",
		"trashClick",
		TabuAucExtDB,
		Settings.VarType.String,
		ns.L.TRASH_CLICK_OPTION,
		"alt-right"
	)
	local function ClickOptions()
		local container = Settings.CreateControlTextContainer()
		container:Add("alt-right", ns.L.TRASH_CLICK_ALT_RIGHT)
		container:Add("ctrl-right", ns.L.TRASH_CLICK_CTRL_RIGHT)
		container:Add("shift-right", ns.L.TRASH_CLICK_SHIFT_RIGHT)
		container:Add("shift-alt-right", ns.L.TRASH_CLICK_SHIFT_ALT_RIGHT)
		container:Add("right", ns.L.TRASH_CLICK_RIGHT)
		return container:GetData()
	end
	Settings.CreateDropdown(category, click, ClickOptions, ns.L.TRASH_CLICK_OPTION_TIP)
end
