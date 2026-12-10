local addonName, ns = ...

ns.UnitPrice = {}

function ns.UnitPrice.ShouldShow(query)
	if query.enabled ~= true then
		return false
	end
	if type(query.vendorPrice) ~= "number" or query.vendorPrice <= 0 then
		return false
	end
	if type(query.maxStack) ~= "number" or query.maxStack <= 1 then
		return false
	end
	if type(query.stackCount) ~= "number" or query.stackCount <= 1 then
		return false
	end
	return true
end

function ns.UnitPrice.Enabled()
	return type(TabuAucExtDB) == "table" and TabuAucExtDB.showUnitPrice == true
end

local function Readable(value)
	return value ~= nil and not issecretvalue(value)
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

local function StackCount(tooltip, tooltipData)
	if tooltipData.guid ~= nil and C_Item.GetItemLocation ~= nil and C_Item.GetStackCount ~= nil then
		local location = C_Item.GetItemLocation(tooltipData.guid)
		if LocationIsValid(location) then
			local count = C_Item.GetStackCount(location)
			if Readable(count) and type(count) == "number" then
				return count, location
			end
		end
	end
	local owner = tooltip.GetOwner and tooltip:GetOwner()
	if owner ~= nil and Readable(owner.count) and type(owner.count) == "number" then
		return owner.count, nil
	end
	return nil, nil
end

function ns.UnitPrice.StackCount(tooltip, tooltipData)
	return StackCount(tooltip, tooltipData)
end

local function MaxStack(location, itemID)
	if location ~= nil and C_Item.GetItemMaxStackSize ~= nil then
		local size = C_Item.GetItemMaxStackSize(location)
		if Readable(size) and type(size) == "number" then
			return size
		end
	end
	if itemID ~= nil and C_Item.GetItemMaxStackSizeByID ~= nil then
		local size = C_Item.GetItemMaxStackSizeByID(itemID)
		if Readable(size) and type(size) == "number" then
			return size
		end
	end
	return nil
end

local function VendorPrice(tooltip, tooltipData)
	local link = nil
	if TooltipUtil ~= nil and TooltipUtil.GetDisplayedItem ~= nil then
		link = select(2, TooltipUtil.GetDisplayedItem(tooltip))
	end
	if link == nil then
		link = tooltipData.hyperlink
	end
	local item = link or tooltipData.id
	if item == nil then
		return nil
	end
	local price = select(11, C_Item.GetItemInfo(item))
	if not Readable(price) or type(price) ~= "number" then
		return nil
	end
	return price
end

-- Same line Sell Price uses: GameTooltip_OnTooltipAddMoney, Forever pin 734f065.
local function AddUnitPriceLine(tooltip, vendorPrice)
	if GameTooltip_AddHighlightLine == nil or MoneyFormatterUtil == nil or GameTooltipMoneyFormat == nil then
		return
	end
	local money = MoneyFormatterUtil.FormatMoney(vendorPrice, GameTooltipMoneyFormat)
	GameTooltip_AddHighlightLine(tooltip, string.format("%s: %s", ns.L.UNIT_PRICE, money))
end

function ns.UnitPrice.OnTooltip(tooltip, tooltipData)
	if not ns.UnitPrice.Enabled() or tooltip == nil or tooltipData == nil then
		return
	end
	local stackCount, location = StackCount(tooltip, tooltipData)
	local query = {
		enabled = true,
		vendorPrice = VendorPrice(tooltip, tooltipData),
		maxStack = MaxStack(location, tooltipData.id),
		stackCount = stackCount,
	}
	if ns.UnitPrice.ShouldShow(query) then
		AddUnitPriceLine(tooltip, query.vendorPrice)
	end
end

if TooltipDataProcessor ~= nil and TooltipDataProcessor.AddTooltipPostCall ~= nil and Enum ~= nil and Enum.TooltipDataType ~= nil then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ns.UnitPrice.OnTooltip)
	if ns.LastPrice ~= nil and ns.LastPrice.HookTooltip ~= nil then
		ns.LastPrice.HookTooltip()
	end
end

local categoryRegistered = false
local checkboxAlignInstalled = false

local function OptionVariable(control)
	if control.GetSetting == nil then
		return nil
	end
	local setting = control:GetSetting()
	if setting == nil or setting.GetVariable == nil then
		return nil
	end
	return setting:GetVariable()
end

local function IsOurOption(variable)
	local prefix = addonName .. "_"
	return type(variable) == "string" and variable:sub(1, #prefix) == prefix
end

local function TextIndent(control)
	if control.GetIndent == nil then
		return 37
	end
	local indent = control:GetIndent()
	if type(indent) ~= "number" then
		return 37
	end
	return indent + 37
end

-- Blizzard anchors the box at the row center, so the label is clipped. Ours sit on the right.
local function PlaceOptionCheckbox(control)
	local ours = IsOurOption(OptionVariable(control))
	if not ours and control.tabuAucExtAlign ~= true then
		return
	end
	if control.Checkbox == nil or control.Text == nil then
		return
	end
	control.Checkbox:ClearAllPoints()
	control.Text:ClearAllPoints()
	control.Text:SetPoint("LEFT", TextIndent(control), 0)
	if ours then
		control.Checkbox:SetPoint("RIGHT", control, "RIGHT", 0, 0)
		control.Text:SetPoint("RIGHT", control.Checkbox, "LEFT", -8, 0)
		control.tabuAucExtAlign = true
	else
		control.Checkbox:SetPoint("LEFT", control, "CENTER", -80, 0)
		control.Text:SetPoint("RIGHT", control, "CENTER", -85, 0)
		control.tabuAucExtAlign = nil
	end
	if control.Tooltip == nil then
		return
	end
	control.Tooltip:ClearAllPoints()
	control.Tooltip:SetPoint("TOPLEFT")
	if ours then
		control.Tooltip:SetPoint("BOTTOMRIGHT", control.Checkbox, "BOTTOMLEFT", 0, 0)
	else
		control.Tooltip:SetPoint("BOTTOMRIGHT", control, "BOTTOM", -80, 0)
	end
end

local COPPER_ICON_SIZE = 12
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:%d:%d:2:0|t"

local function CopperText(value)
	if type(value) ~= "number" then
		return ""
	end
	local copper = math.floor(value)
	if GetCoinTextureString ~= nil then
		return GetCoinTextureString(copper, COPPER_ICON_SIZE)
	end
	return tostring(copper) .. string.format(COPPER_ICON, COPPER_ICON_SIZE, COPPER_ICON_SIZE)
end

-- The slider value label starts hidden, and the default bar runs past the row edge.
local function PlaceOptionSlider(control)
	local ours = IsOurOption(OptionVariable(control))
	if not ours or control.SliderWithSteppers == nil then
		return
	end
	local slider = control.SliderWithSteppers
	local label = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
	if label == nil or slider.FormatValue == nil then
		return
	end
	slider:ClearAllPoints()
	slider:SetPoint("LEFT", control, "CENTER", -80, 3)
	slider:SetPoint("RIGHT", control, "RIGHT", -56, 3)
	if slider.formatters == nil then
		slider.formatters = {}
	end
	slider.formatters[label.Right] = CopperText
	local setting = control:GetSetting()
	if setting ~= nil and setting.GetValue ~= nil then
		slider:FormatValue(setting:GetValue())
	end
end

local function InstallOptionCheckboxAlign()
	if checkboxAlignInstalled or SettingsCheckboxControlMixin == nil or SettingsCheckboxControlMixin.Init == nil then
		return
	end
	checkboxAlignInstalled = true
	hooksecurefunc(SettingsCheckboxControlMixin, "Init", PlaceOptionCheckbox)
	if SettingsSliderControlMixin ~= nil and SettingsSliderControlMixin.Init ~= nil then
		hooksecurefunc(SettingsSliderControlMixin, "Init", PlaceOptionSlider)
	end
end

local function RegisterOption()
	if categoryRegistered then
		return
	end
	if type(TabuAucExtDB) ~= "table" then
		TabuAucExtDB = {}
	end
	if type(TabuAucExtDB.showUnitPrice) ~= "boolean" then
		TabuAucExtDB.showUnitPrice = false
	end
	if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting and Settings.CreateCheckbox and Settings.RegisterAddOnCategory) then
		print(ns.L.OPTIONS_UNAVAILABLE)
		return
	end
	categoryRegistered = true
	InstallOptionCheckboxAlign()
	local category = Settings.RegisterVerticalLayoutCategory(addonName)
	local setting = Settings.RegisterAddOnSetting(
		category,
		addonName .. "_showUnitPrice",
		"showUnitPrice",
		TabuAucExtDB,
		Settings.VarType.Boolean,
		ns.L.UNIT_PRICE_OPTION,
		false
	)
	Settings.CreateCheckbox(category, setting, ns.L.UNIT_PRICE_OPTION_TIP)
	if ns.BagSell ~= nil and ns.BagSell.AddOptions ~= nil then
		ns.BagSell.AddOptions(category)
	end
	if ns.LastPrice ~= nil and ns.LastPrice.AddOptions ~= nil then
		ns.LastPrice.AddOptions(category)
	end
	Settings.RegisterAddOnCategory(category)
end

local listener = CreateFrame("Frame")
listener:RegisterEvent("ADDON_LOADED")
listener:SetScript("OnEvent", function(_, _, name)
	if name ~= addonName then
		return
	end
	listener:UnregisterEvent("ADDON_LOADED")
	RegisterOption()
end)
