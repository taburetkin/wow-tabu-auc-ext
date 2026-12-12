const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

function isCarriedBag(bagID, lastBagID) {
	if (typeof bagID !== "number" || typeof lastBagID !== "number") return false;
	if (bagID < 0 || bagID > lastBagID) return false;
	return true;
}

function shouldMatch(query) {
	if (query.carriedBag !== true) return null;
	if (query.searchFiltered === true) return false;
	if (query.hasItem !== true || query.auctionOpen !== true || query.dimBags !== true) return true;
	if (query.canSell == null) return null;
	if (query.trash === true) return true;
	if (query.canSell !== true) return false;
	if (query.dimPoor === true && query.poorQuality === true) return false;
	return true;
}

function optionOn(db, key) {
	if (db == null || typeof db[key] !== "boolean") return true;
	return db[key];
}

// nil: leave the icon. true: show ours. false: hide ours only.
function shouldCoin(query) {
	if (query.carriedBag !== true) return null;
	if (query.blizzardCoin == null) return null;
	if (query.blizzardCoin === true) return false;
	if (query.hasItem !== true) return false;
	if (query.trash == null) return null;
	return query.trash === true;
}

test("carried bags are the backpack through the last held bag", () => {
	assert.equal(isCarriedBag(0, 5), true);
	assert.equal(isCarriedBag(5, 5), true);
	assert.equal(isCarriedBag(6, 5), false);
	assert.equal(isCarriedBag(-2, 5), false);
	assert.equal(isCarriedBag(null, 5), false);
	assert.equal(isCarriedBag(0, null), false);
});

test("unsellable bag items dim only while the auction house is open", () => {
	const item = { carriedBag: true, hasItem: true, searchFiltered: false, canSell: false, dimBags: true, dimPoor: false };
	assert.equal(shouldMatch({ ...item, auctionOpen: true }), false);
	assert.equal(shouldMatch({ ...item, auctionOpen: false }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, canSell: true }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, canSell: null }), null);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, searchFiltered: true, canSell: true }), false);
	assert.equal(shouldMatch({ carriedBag: true, hasItem: false, searchFiltered: false, auctionOpen: true }), true);
	assert.equal(shouldMatch({ carriedBag: false, hasItem: true, auctionOpen: true, canSell: false }), null);
});

test("poor-quality bag items dim only while the auction house is open", () => {
	const gray = { carriedBag: true, hasItem: true, searchFiltered: false, canSell: true, poorQuality: true, dimBags: true, dimPoor: true };
	assert.equal(shouldMatch({ ...gray, auctionOpen: true }), false);
	assert.equal(shouldMatch({ ...gray, auctionOpen: false }), true);
	assert.equal(shouldMatch({ ...gray, auctionOpen: true, searchFiltered: true }), false);
	assert.equal(shouldMatch({ ...gray, auctionOpen: true, poorQuality: false }), true);
	assert.equal(shouldMatch({ carriedBag: true, hasItem: false, searchFiltered: false, auctionOpen: true, poorQuality: true, dimBags: true, dimPoor: true }), true);
	assert.equal(shouldMatch({ ...gray, auctionOpen: true, dimPoor: false }), true);
	assert.equal(shouldMatch({ ...gray, auctionOpen: true, dimBags: false }), true);
});

test("a sellable item marked trash stays bright at the auction house", () => {
	const item = { carriedBag: true, hasItem: true, searchFiltered: false, canSell: true, poorQuality: false, dimBags: true, dimPoor: false, trash: true };
	assert.equal(shouldMatch({ ...item, auctionOpen: true }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, poorQuality: true, dimPoor: true }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: false }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, dimBags: false }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, trash: false }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, canSell: false, trash: true }), true);
	assert.equal(shouldMatch({ ...item, auctionOpen: true, canSell: false, trash: false }), false);
});

test("our trash coin shows in an open bag, and not on top of the vendor gray coin", () => {
	const item = { carriedBag: true, hasItem: true, sellJunkShown: false, auctionOpen: false, blizzardCoin: false, trash: true };
	assert.equal(shouldCoin(item), true);
	assert.equal(shouldCoin({ ...item, trash: false }), false);
	assert.equal(shouldCoin({ ...item, sellJunkShown: true }), true);
	assert.equal(shouldCoin({ ...item, auctionOpen: true }), true);
	assert.equal(shouldCoin({ ...item, hasItem: false }), false);
	assert.equal(shouldCoin({ ...item, blizzardCoin: true }), false);
	assert.equal(shouldCoin({ ...item, blizzardCoin: null }), null);
	assert.equal(shouldCoin({ ...item, trash: null }), null);
	assert.equal(shouldCoin({ ...item, carriedBag: false }), null);
});

const CLICKS = {
	"alt-right": { button: "RightButton", alt: true, ctrl: false, shift: false },
	"ctrl-right": { button: "RightButton", alt: false, ctrl: true, shift: false },
	"shift-right": { button: "RightButton", alt: false, ctrl: false, shift: true },
	"shift-alt-right": { button: "RightButton", alt: true, ctrl: false, shift: true },
	right: { button: "RightButton", alt: false, ctrl: false, shift: false },
};

function clickMatches(binding, click) {
	const want = CLICKS[binding] || CLICKS["alt-right"];
	if (click == null || click.button !== want.button) return false;
	if ((click.alt === true) !== want.alt) return false;
	if ((click.ctrl === true) !== want.ctrl) return false;
	if ((click.shift === true) !== want.shift) return false;
	return true;
}

function stockTakesClick(query) {
	if (query == null) return false;
	return query.expand === true || query.chatLink === true || query.dress === true || query.split === true;
}

function shouldToggle(query) {
	if (query == null || stockTakesClick(query)) return false;
	return clickMatches(query.binding, query.click);
}

function junkButtonEnabled(query) {
	if (query == null || query.shown !== true) return null;
	if (query.sellTrash === true && query.ourTrash === true) return true;
	if (query.grayJunk === true) return true;
	if (query.grayJunk == null) return null;
	return false;
}

function shouldSellSlot(query) {
	if (query == null || query.sellTrash !== true || query.merchantOpen !== true || query.carriedBag !== true) return false;
	if (query.excludedBag === true || query.hasItem !== true || query.poor === true || query.noValue === true || query.locked === true) return false;
	return query.trash === true;
}

function catcherArmed(binding, keys) {
	const want = CLICKS[binding];
	if (want == null || want.shift || (!want.alt && !want.ctrl)) return false;
	if (keys == null) return false;
	return (keys.alt === true) === want.alt && (keys.ctrl === true) === want.ctrl && (keys.shift === true) === want.shift;
}

test("the trash click is armed only for alt or ctrl, and only while that modifier is held", () => {
	assert.equal(catcherArmed("alt-right", { alt: true, ctrl: false, shift: false }), true);
	assert.equal(catcherArmed("ctrl-right", { alt: false, ctrl: true, shift: false }), true);
	assert.equal(catcherArmed("alt-right", { alt: false, ctrl: false, shift: false }), false);
	assert.equal(catcherArmed("shift-right", { alt: false, ctrl: false, shift: true }), false);
	assert.equal(catcherArmed("shift-alt-right", { alt: true, ctrl: false, shift: true }), false);
	assert.equal(catcherArmed("right", { alt: false, ctrl: false, shift: false }), false);
	assert.equal(catcherArmed("alt-right", null), false);
});

test("alt and right click toggles trash unless the game already uses the click", () => {
	const altRight = { button: "RightButton", alt: true, ctrl: false, shift: false };
	assert.equal(shouldToggle({ binding: "alt-right", click: altRight }), true);
	assert.equal(shouldToggle({ binding: "alt-right", click: { ...altRight, alt: false } }), false);
	assert.equal(shouldToggle({ binding: "alt-right", click: { button: "LeftButton", alt: true } }), false);
	assert.equal(shouldToggle({ binding: null, click: altRight }), true);
	assert.equal(shouldToggle({ binding: "shift-right", click: { button: "RightButton", shift: true }, split: true }), false);
	assert.equal(shouldToggle({ binding: "ctrl-right", click: { button: "RightButton", ctrl: true }, dress: true }), false);
	assert.equal(shouldToggle({ binding: "right", click: { button: "RightButton" }, chatLink: true }), false);
	assert.equal(shouldToggle({ binding: "shift-alt-right", click: { button: "RightButton", alt: true, shift: true }, expand: true }), false);
});

test("selling our trash stays off until the option is on and skips gray junk", () => {
	const slot = { sellTrash: true, merchantOpen: true, carriedBag: true, hasItem: true, trash: true };
	assert.equal(shouldSellSlot(slot), true);
	assert.equal(shouldSellSlot({ ...slot, sellTrash: false }), false);
	assert.equal(shouldSellSlot({ ...slot, poor: true }), false);
	assert.equal(shouldSellSlot({ ...slot, excludedBag: true }), false);
	assert.equal(shouldSellSlot({ ...slot, locked: true }), false);
	assert.equal(shouldSellSlot({ ...slot, noValue: true }), false);
	assert.equal(shouldSellSlot({ ...slot, merchantOpen: false }), false);
	assert.equal(shouldSellSlot({ ...slot, trash: false }), false);
	assert.equal(junkButtonEnabled({ shown: true, sellTrash: true, ourTrash: true, grayJunk: false }), true);
	assert.equal(junkButtonEnabled({ shown: true, sellTrash: false, ourTrash: true, grayJunk: false }), false);
	assert.equal(junkButtonEnabled({ shown: true, sellTrash: true, ourTrash: false, grayJunk: true }), true);
	assert.equal(junkButtonEnabled({ shown: true, sellTrash: true, ourTrash: false, grayJunk: false }), false);
	assert.equal(junkButtonEnabled({ shown: false, sellTrash: true, ourTrash: true, grayJunk: false }), null);
	assert.equal(junkButtonEnabled({ shown: true, sellTrash: false, ourTrash: false, grayJunk: null }), null);
});

test("bag dim options default on and keep a saved off", () => {
	assert.equal(optionOn(null, "dimBags"), true);
	assert.equal(optionOn({}, "dimPoor"), true);
	assert.equal(optionOn({ dimBags: false, dimPoor: true }, "dimBags"), false);
	assert.equal(optionOn({ dimBags: false, dimPoor: true }, "dimPoor"), true);
});

test("bag dim uses the search overlay and does not hook clicks", () => {
	const root = path.join(__dirname, "..", "src");
	const lua = fs.readFileSync(path.join(root, "BagSell.lua"), "utf8");
	const toc = fs.readFileSync(path.join(root, "tabu-auc-ext.toc"), "utf8");
	assert.match(toc, /BagSell\.lua/);
	assert.match(lua, /function ns\.BagSell\.ShouldMatch\(query\)/);
	assert.match(lua, /function ns\.BagSell\.IsCarriedBag\(bagID, lastBagID\)/);
	assert.match(lua, /function ns\.BagSell\.BagsActive\(\)/);
	assert.match(lua, /function ns\.BagSell\.CatcherArmed\(binding, keys\)/);
	assert.equal(lua.includes("IsMouseButtonDown"), false);
	assert.match(lua, /SetColorTexture\(0, 0, 0, 0\.8\)/);
	const mouseScriptAt = lua.indexOf('frame:SetScript("OnMouseUp"');
	const clicksOffAt = lua.indexOf("SetCatcherClicks(frame, catcherArmed)");
	assert.ok(mouseScriptAt > 0 && clicksOffAt > mouseScriptAt);
	assert.match(lua, /frame:SetMouseClickEnabled\(armed == true\)/);
	assert.match(lua, /function ns\.BagSell\.Sellable\(location\)/);
	assert.match(lua, /C_AuctionHouse\.IsSellItemValid\(location, false\)/);
	assert.match(lua, /return ns\.BagSell\.Sellable\(location\)/);
	assert.match(lua, /Enum\.ItemQuality\.Poor/);
	assert.match(lua, /info\.quality/);
	assert.match(lua, /poorQuality = poorQuality/);
	assert.match(lua, /trash = trash/);
	assert.match(lua, /query\.trash == true/);
	assert.match(lua, /ns\.LastPrice\.TrashFor\(TabuAucExtDB, key, vendor, percent, ns\.LastPrice\.MinProfit\(\)\)/);
	assert.match(lua, /function ns\.BagSell\.RefreshOpenBags\(\)/);
	assert.match(lua, /function ns\.BagSell\.OptionOn\(key\)/);
	assert.match(lua, /function ns\.BagSell\.AddOptions\(category\)/);
	assert.match(lua, /SetParentInitializer\(parent, function\(\)/);
	assert.match(lua, /return bags:GetValue\(\)/);
	assert.match(lua, /"dimBags"/);
	assert.match(lua, /"dimPoor"/);
	assert.match(lua, /SetValueChangedCallback\(Refresh\)/);
	assert.match(lua, /AuctionHouseFrame:IsShown\(\)/);
	assert.match(lua, /MerchantFrame:IsShown\(\)/);
	assert.match(lua, /pcall\(PaintButton, button\)/);
	assert.equal(lua.includes("C_Timer"), false);
	assert.match(lua, /AUCTION_HOUSE_SHOW/);
	assert.match(lua, /AUCTION_HOUSE_CLOSED/);
	assert.match(lua, /AUCTION_HOUSE_AUCTION_CREATED/);
	assert.equal(lua.includes("hooksecurefunc(\"ContainerFrame_OnShow\")"), false);
	assert.equal(lua.includes("hooksecurefunc(button"), false);
	assert.match(lua, /hooksecurefunc\("MerchantFrame_Update", RefreshJunkButton\)/);
	assert.match(lua, /function ns\.BagSell\.JunkButtonEnabled\(query\)/);
	assert.match(lua, /C_MerchantFrame\.GetNumJunkItems\(\)/);
	assert.match(lua, /MerchantSellAllJunkButton:SetEnabled\(enabled\)/);
	assert.equal(lua.includes("ContainerFrame_OnShow"), false);
	assert.match(lua, /function ns\.BagSell\.ShouldCoin\(query\)/);
	assert.match(lua, /query\.blizzardCoin == true/);
	assert.match(lua, /MerchantSellAllJunkButton:IsShown\(\)/);
	assert.match(lua, /bags-junkcoin/);
	assert.match(lua, /SetFrameLevel\(level \+ 5\)/);
	assert.match(lua, /frame\.coin:Show\(\)/);
	assert.match(lua, /frame\.coin:Hide\(\)/);
	assert.equal(lua.includes("button.JunkIcon"), false);
	assert.match(lua, /ns\.TrashCutPercent\(\)/);
	assert.equal(lua.includes("RememberedCutPercent"), false);
	assert.equal(lua.includes("HouseCutPercent"), false);
	assert.match(lua, /MERCHANT_SHOW/);
	assert.match(lua, /MERCHANT_CLOSED/);
	assert.equal(lua.includes("MerchantFrame_UpdateMerchantInfo"), false);
	assert.equal(lua.includes("MerchantFrame_UpdateBuybackInfo"), false);
	assert.equal(lua.includes("SetMatchesSearch"), false);
	assert.match(lua, /NUM_TOTAL_BAG_FRAMES/);
	assert.match(lua, /function ns\.BagSell\.ShouldToggle\(query\)/);
	assert.match(lua, /function ns\.BagSell\.ShouldSellSlot\(query\)/);
	assert.match(lua, /function ns\.BagSell\.SellTrashOn\(\)/);
	assert.match(lua, /\["alt-right"\]/);
	assert.match(lua, /function ns\.BagSell\.HintForBag\(bagID\)/);
	assert.match(lua, /string\.format\(ns\.L\.TRASH_CLICK_HINT, label\)/);
	assert.equal(lua.includes("OnClick"), false);
	assert.match(lua, /MerchantFrame\.SellAllJunkButtonConfirmed/);
	assert.match(lua, /C_Container\.UseContainerItem/);
	assert.match(lua, /Settings\.CreateDropdown\(category, click, ClickOptions, ns\.L\.TRASH_CLICK_OPTION_TIP\)/);
	assert.match(lua, /TabuAucExtDB\.sellTrash = false/);
	assert.match(lua, /GetBackpackSellJunkDisabled/);
	assert.match(lua, /Enum\.BagSlotFlags\.ExcludeJunkSell/);
	assert.equal(lua.includes("HookScript"), false);
	assert.equal(lua.includes("PickupContainerItem"), false);
});
