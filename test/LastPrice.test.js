const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const EXACT = "exact";
const BLIZZARD = "blizzard";
const TYPE = "type";
const SUGGESTED = "suggested";

function variant(itemLevel, itemSuffix, battlePetSpeciesID) {
	return [itemLevel || 0, itemSuffix || 0, battlePetSpeciesID || 0].join(":");
}

function realmKey(name) {
	if (typeof name !== "string") return null;
	let compact = name.replace(/[\s\-']/g, "");
	if (compact === "") return null;
	if (!/^[A-Za-z0-9_]+$/.test(compact)) compact = compact.replace(/[^A-Za-z0-9_]/g, "");
	if (compact === "" || !/^[A-Za-z0-9_]+$/.test(compact)) return null;
	return compact;
}

function shouldRemember(note) {
	if (note == null || note.remember !== true || note.userEdited === true) return false;
	if (realmKey(note.realm) == null) return false;
	if (note.source !== EXACT && note.source !== TYPE && note.source !== BLIZZARD && note.source !== "share") return false;
	if (typeof note.unit !== "number" || note.unit <= 0) return false;
	if (typeof note.itemID !== "number") return false;
	if (typeof note.variant !== "string" || note.variant === "") return false;
	if (typeof note.time !== "number") return false;
	return true;
}

function remember(db, note) {
	if (!shouldRemember(note) || db == null) return false;
	if (db.items == null) db.items = {};
	let item = db.items[note.itemID];
	if (item == null) {
		item = {};
		db.items[note.itemID] = item;
	}
	if (item.quotes == null) item.quotes = {};
	const realm = realmKey(note.realm);
	let bucket = item.quotes[realm];
	if (bucket == null || typeof bucket.unit === "number") {
		bucket = {};
		item.quotes[realm] = bucket;
	}
	const existing = bucket[note.variant];
	if (existing != null && existing.unit === note.unit && typeof existing.time === "number") return false;
	bucket[note.variant] = { unit: note.unit, time: note.time };
	return true;
}

function lookup(db, itemID, variantKey, realmName) {
	if (db == null || db.items == null) return null;
	const realm = realmKey(realmName);
	if (realm == null) return null;
	const item = db.items[itemID];
	if (item == null || item.quotes == null) return null;
	const bucket = item.quotes[realm];
	if (bucket == null || typeof bucket.unit === "number") return null;
	const quote = bucket[variantKey];
	if (quote == null) return null;
	if (typeof quote.unit !== "number" || quote.unit <= 0 || typeof quote.time !== "number") return null;
	return quote;
}

function forget(db, itemID, variantKey, realmName) {
	if (db == null || db.items == null) return false;
	if (typeof itemID !== "number" || typeof variantKey !== "string") return false;
	const realm = realmKey(realmName);
	if (realm == null) return false;
	const item = db.items[itemID];
	if (item == null || item.quotes == null) return false;
	const bucket = item.quotes[realm];
	if (bucket == null || typeof bucket.unit === "number") return false;
	if (bucket[variantKey] == null) return false;
	delete bucket[variantKey];
	return true;
}

function commissionCopper(total, percent) {
	if (typeof total !== "number" || total <= 0) return null;
	if (typeof percent !== "number" || percent < 0) return null;
	return Math.floor((total * percent) / 100);
}

function netCopper(unit, percent) {
	const cut = commissionCopper(unit, percent);
	if (cut == null) return null;
	return unit - cut;
}

function priceParts(unit, count, percent) {
	if (typeof unit !== "number" || unit <= 0) return null;
	let quantity = 1;
	if (typeof count === "number" && count >= 1) quantity = Math.floor(count);
	const clean = quantity * unit;
	const commission = commissionCopper(clean, percent);
	if (commission == null) return null;
	const net = clean - commission;
	if (net <= 0) return null;
	return { clean, net, commission };
}

function shownCopper(unit, count, percent, full) {
	const parts = priceParts(unit, full === true ? count : 1, percent);
	if (parts == null) return null;
	return parts.net;
}

function priceStyle(style) {
	if (style === "clean" || style === "cut" || style === "cut-commission" || style === "cut-clean" || style === "clean-commission") {
		return style;
	}
	return "cut";
}

function shownParts(parts, style) {
	if (parts == null) return [null, null];
	if (typeof parts.clean !== "number" || typeof parts.net !== "number" || typeof parts.commission !== "number") {
		return [null, null];
	}
	style = priceStyle(style);
	if (style === "clean") return [parts.clean, null];
	if (style === "cut-commission") return [parts.net, parts.commission];
	if (style === "cut-clean") return [parts.net, parts.clean];
	if (style === "clean-commission") return [parts.clean, parts.commission];
	return [parts.net, null];
}

function aucLine(label, main, extra, age) {
	if (typeof label !== "string" || typeof main !== "string" || typeof age !== "string") return null;
	if (extra != null) {
		if (typeof extra !== "string") return null;
		return label + ": " + main + " (" + extra + ") (" + age + ")";
	}
	return label + ": " + main + " (" + age + ")";
}

function cutPercent(shiftDown) {
	return shiftDown === true ? 15 : 5;
}

function ageText(stamp, now) {
	if (typeof stamp !== "number" || typeof now !== "number") return null;
	let elapsed = now - stamp;
	if (elapsed < 0) elapsed = 0;
	if (elapsed < 86400) return Math.floor(elapsed / 3600) + "h";
	return Math.floor(elapsed / 86400) + "d";
}

function shouldShow(query) {
	if (query.remember !== true || query.show !== true || query.quote == null) return false;
	if (typeof query.quote.unit !== "number" || query.quote.unit <= 0) return false;
	if (typeof query.quote.time !== "number") return false;
	return true;
}

function listed(overrides) {
	return {
		remember: true,
		source: EXACT,
		unit: 215,
		itemID: 123,
		variant: "10:7:0",
		time: 50,
		realm: "Forever",
		...overrides,
	};
}

test("a quote is one field on the item, and a new quote replaces only that field", () => {
	const db = {};
	assert.equal(remember(db, listed()), true);
	db.items[123].seen = 4;
	remember(db, listed({ variant: "10:8:0", unit: 300, time: 60 }));
	remember(db, listed({ unit: 400, time: 70 }));
	assert.equal(db.items[123].seen, 4);
	assert.deepEqual(db.items[123].quotes.Forever["10:7:0"], { unit: 400, time: 70 });
	assert.deepEqual(db.items[123].quotes.Forever["10:8:0"], { unit: 300, time: 60 });
	assert.equal(Object.keys(db.items[123].quotes.Forever["10:7:0"]).length, 2);
	remember(db, listed({ itemID: 9, variant: "0:0:0", source: BLIZZARD }));
	assert.equal(db.items[9].quotes.Forever["0:0:0"].unit, 215);
	assert.equal(db.items[123].seen, 4);
});

test("forgetting a quote removes that variant on this realm and leaves the rest", () => {
	const db = {};
	remember(db, listed());
	remember(db, listed({ variant: "10:8:0", unit: 300, time: 60 }));
	remember(db, listed({ realm: "Other", unit: 90, time: 8 }));
	db.items[123].mark = { "10:7:0": true };
	db.items[123].trash = { "10:7:0": 215 };
	assert.equal(forget(db, 123, "10:7:0", "Forever"), true);
	assert.equal(lookup(db, 123, "10:7:0", "Forever"), null);
	assert.deepEqual(lookup(db, 123, "10:8:0", "Forever"), { unit: 300, time: 60 });
	assert.deepEqual(lookup(db, 123, "10:7:0", "Other"), { unit: 90, time: 8 });
	assert.equal(db.items[123].mark["10:7:0"], true);
	assert.equal(db.items[123].trash["10:7:0"], 215);
	assert.equal(forget(db, 123, "10:7:0", "Forever"), false);
	assert.equal(forget({ items: { 1: { quotes: { "0:0:0": { unit: 5, time: 1 } } } } }, 1, "0:0:0", "Forever"), false);
});

test("a scanned price is stored and the suggested price is not", () => {
	const db = {};
	assert.equal(remember(db, listed({ source: SUGGESTED })), false);
	assert.equal(remember(db, listed({ userEdited: true })), false);
	assert.equal(remember(db, listed({ remember: false })), false);
	assert.equal(remember(db, listed({ unit: 0 })), false);
	assert.equal(db.items, undefined);
	assert.equal(remember(db, listed({ source: TYPE, unit: 180, time: 40 })), true);
	assert.deepEqual(lookup(db, 123, "10:7:0", "Forever"), { unit: 180, time: 40 });
	assert.equal(remember(db, listed({ source: BLIZZARD })), true);
	assert.deepEqual(lookup(db, 123, "10:7:0", "Forever"), { unit: 215, time: 50 });
	assert.equal(remember(db, listed({ source: BLIZZARD, time: 99 })), false);
	assert.equal(lookup(db, 123, "10:7:0", "Forever").time, 50);
	assert.equal(lookup(db, 123, "0:0:0", "Forever"), null);
	assert.equal(lookup(db, 123, "10:7:0", "Other"), null);
	assert.equal(remember(db, listed({ realm: "Other", unit: 90, time: 8 })), true);
	assert.deepEqual(lookup(db, 123, "10:7:0", "Forever"), { unit: 215, time: 50 });
	assert.deepEqual(lookup(db, 123, "10:7:0", "Other"), { unit: 90, time: 8 });
	assert.equal(remember(db, listed({ realm: "" })), false);
	assert.equal(realmKey("CAMWOW EU5 Realm 7 PvE"), "CAMWOWEU5Realm7PvE");
	assert.equal(realmKey("Realm/7"), "Realm7");
	assert.equal(realmKey("6949"), "6949");
	assert.equal(realmKey(""), null);
	assert.equal(lookup({ items: { 1: { quotes: { "0:0:0": { unit: "x", time: 1 } } } } }, 1, "0:0:0", "Forever"), null);
});

test("the tooltip shows the unit price after the cut", () => {
	assert.equal(variant(10, 7, 0), "10:7:0");
	assert.equal(variant(null, null, null), "0:0:0");
	assert.equal(netCopper(215, 5), 205);
	assert.equal(netCopper(215, 15), 183);
	assert.equal(netCopper(10, 5), 10);
	assert.equal(netCopper(0, 5), null);
	assert.equal(shownCopper(215, 5, 5, false), 205);
	assert.equal(shownCopper(215, 5, 5, true), 1022);
	assert.equal(shownCopper(215, 5, 15, true), 914);
	assert.equal(shownCopper(215, null, 5, true), 205);
	assert.equal(cutPercent(false), 5);
	assert.equal(cutPercent(true), 15);
	assert.equal(ageText(1000, 1000), "0h");
	assert.equal(ageText(1000, 1000 + 3600), "1h");
	assert.equal(ageText(1000, 1000 + 7200 + 10), "2h");
	assert.equal(ageText(1000, 1000 + 86399), "23h");
	assert.equal(ageText(1000, 500), "0h");
	assert.equal(ageText(1000, 1000 + 86400), "1d");
	assert.equal(ageText(1000, 1000 + 86400 * 3 + 10), "3d");
	assert.equal(ageText(null, 1000), null);
	const quote = { unit: 215, time: 50 };
	assert.equal(shouldShow({ remember: true, show: true, quote }), true);
	assert.equal(shouldShow({ remember: false, show: true, quote }), false);
	assert.equal(shouldShow({ remember: true, show: false, quote }), false);
	assert.equal(shouldShow({ remember: true, show: true, quote: null }), false);
});

test("the auction price line follows the chosen style", () => {
	const parts = priceParts(1000, 1, 5);
	assert.deepEqual(parts, { clean: 1000, net: 950, commission: 50 });
	assert.deepEqual(shownParts(parts, "clean"), [1000, null]);
	assert.deepEqual(shownParts(parts, "cut"), [950, null]);
	assert.deepEqual(shownParts(parts, "cut-commission"), [950, 50]);
	assert.deepEqual(shownParts(parts, "cut-clean"), [950, 1000]);
	assert.deepEqual(shownParts(parts, "clean-commission"), [1000, 50]);
	assert.deepEqual(shownParts(parts, "deposit"), [950, null]);
	assert.deepEqual(priceParts(1000, 2, 5), { clean: 2000, net: 1900, commission: 100 });
	assert.equal(priceStyle(null), "cut");
	assert.equal(aucLine("Auc price", "9s 50c", null, "2h"), "Auc price: 9s 50c (2h)");
	assert.equal(aucLine("Auc price", "9s 50c", "50c", "2h"), "Auc price: 9s 50c (50c) (2h)");
	assert.equal(aucLine("Auc price", "10s", "50c", "2h"), "Auc price: 10s (50c) (2h)");
});

function trashVerdict(unit, vendor, percent, minimum) {
	if (typeof vendor !== "number" || vendor <= 0) return null;
	const net = netCopper(unit, percent);
	if (net == null) return null;
	if (typeof minimum !== "number" || minimum < 0) return null;
	const profit = net - vendor;
	return profit < minimum || profit <= 0;
}

function writeSeenUnit(db, itemID, variantKey, unit) {
	if (db == null || typeof itemID !== "number" || typeof variantKey !== "string" || variantKey === "") return false;
	if (typeof unit !== "number" || unit <= 0) return false;
	if (db.items == null) db.items = {};
	if (db.items[itemID] == null) db.items[itemID] = {};
	const item = db.items[itemID];
	if (item.trash == null) item.trash = {};
	if (item.trash[variantKey] === unit) return false;
	item.trash[variantKey] = unit;
	return true;
}

test("trash is stored beside the quote and follows the in-hand price", () => {
	assert.equal(trashVerdict(200, 200, 5, 1), true);
	assert.equal(trashVerdict(210, 200, 5, 1), true);
	assert.equal(trashVerdict(211, 200, 5, 1), false);
	assert.equal(trashVerdict(210, 200, 5, 0), true);
	assert.equal(trashVerdict(225, 200, 5, 15), true);
	assert.equal(trashVerdict(226, 200, 5, 15), false);
	assert.equal(trashVerdict(200, 0, 5, 1), null);
	assert.equal(trashVerdict(200, null, 5, 1), null);
	assert.equal(trashVerdict(210, 200, 5, -1), null);
	const db = { items: { 5: { seen: 1, quotes: { "1:2:0": { unit: 200, time: 9 } } } } };
	assert.equal(writeSeenUnit(db, 5, "1:2:0", 210), true);
	assert.equal(writeSeenUnit(db, 5, "1:2:0", 210), false);
	assert.equal(db.items[5].seen, 1);
	assert.deepEqual(db.items[5].quotes["1:2:0"], { unit: 200, time: 9 });
	assert.equal(db.items[5].trash["1:2:0"], 210);
	assert.equal(writeSeenUnit(db, 5, "9:0:0", 0), false);
	assert.equal(db.items[5].trash["1:2:0"], 210);
	assert.equal(writeSeenUnit(db, 5, "1:2:0", 226), true);
	assert.equal(db.items[5].trash["1:2:0"], 226);
	assert.deepEqual(db.items[5].quotes["1:2:0"], { unit: 200, time: 9 });
	assert.equal(toggleTrash(db, 5, "1:2:0", 200, 5, 1, 210), false);
	assert.equal(db.items[5].mark["1:2:0"], false);
	assert.deepEqual(db.items[5].quotes["1:2:0"], { unit: 200, time: 9 });
	assert.equal(trashFor(db, 5, "1:2:0", 200, 5, 1, 210), false);
	assert.equal(toggleTrash(db, 5, "1:2:0", 200, 5, 1, 210), true);
	assert.equal(db.items[5].mark["1:2:0"], undefined);
	assert.equal(trashFor(db, 5, "1:2:0", 200, 5, 1, 210), true);
	assert.equal(toggleTrash(db, 5, "1:2:0", 200, 5, 1, 226), true);
	assert.equal(db.items[5].mark["1:2:0"], true);
	assert.equal(trashFor(db, 5, "1:2:0", 200, 5, 1, 226), true);
	assert.equal(toggleTrash(db, 5, "1:2:0", 200, 5, 1, 226), false);
	assert.equal(db.items[5].mark["1:2:0"], undefined);
	assert.equal(trashFor(db, 5, "1:2:0", 200, 5, 1, 226), false);
	assert.equal(toggleTrash({ items: {} }, 9, "0:0:0", 0, 5, 1, 200), null);
	const scanned = { items: { 765: { trash: { "5:0:0": 36 }, quotes: { "5:0:0": { unit: 36, time: 1 } } } } };
	assert.equal(trashForStored(scanned, 765, "0:0:0", 40, 5, 0), false);
	assert.equal(trashForStored(scanned, 765, "5:0:0", 40, 5, 0), true);
	scanned.items[765].mark = { "0:0:0": false };
	assert.equal(trashForStored(scanned, 765, "0:0:0", 40, 5, 0), false);
	const split = { items: { 1: { trash: { "10:7:0": 100, "20:7:0": 400 } } } };
	assert.equal(storedUnit(split.items[1], "30:7:0"), null);
	const kept = { items: { 8: { quotes: { "0:0:0": { unit: 500, time: 1 } } } } };
	assert.equal(toggleTrash(kept, 8, "0:0:0", 200, 5, 1, 500), true);
	assert.equal(kept.items[8].quotes["0:0:0"].unit, 500);
});

function playerMark(db, itemID, variantKey) {
	const item = db != null && db.items != null ? db.items[itemID] : null;
	if (item == null || item.mark == null) return null;
	const mark = item.mark[variantKey];
	if (mark === true || mark === false) return mark;
	return null;
}

function storedUnit(item, variant) {
	if (item == null) return null;
	const exactTrash = item.trash != null ? item.trash[variant] : null;
	if (typeof exactTrash === "number" && exactTrash > 0) return exactTrash;
	const exactQuote = item.quotes != null ? item.quotes[variant] : null;
	if (exactQuote != null && typeof exactQuote.unit === "number" && exactQuote.unit > 0) return exactQuote.unit;
	return null;
}

function trashForStored(db, itemID, variant, vendor, percent, minimum) {
	const item = db != null && db.items != null ? db.items[itemID] : null;
	const mark = item != null && item.mark != null ? item.mark[variant] : null;
	if (mark === true || mark === false) return mark;
	const unit = storedUnit(item, variant);
	if (unit == null) return false;
	return trashVerdict(unit, vendor, percent, minimum);
}

function trashFor(db, itemID, variantKey, vendor, percent, minimum, unit) {
	const mark = playerMark(db, itemID, variantKey);
	if (mark !== null) return mark;
	if (unit == null) return false;
	return trashVerdict(unit, vendor, percent, minimum);
}

function toggleTrash(db, itemID, variantKey, vendor, percent, minimum, unit) {
	const mark = playerMark(db, itemID, variantKey);
	if (mark !== null) {
		delete db.items[itemID].mark[variantKey];
		return trashFor(db, itemID, variantKey, vendor, percent, minimum, unit);
	}
	const verdict = trashFor(db, itemID, variantKey, vendor, percent, minimum, unit);
	if (verdict == null) return null;
	if (db.items == null) db.items = {};
	if (db.items[itemID] == null) db.items[itemID] = {};
	if (db.items[itemID].mark == null) db.items[itemID].mark = {};
	db.items[itemID].mark[variantKey] = !verdict;
	return !verdict;
}

test("the quote is saved from the finished listing and shown without a click hook", () => {
	const root = path.join(__dirname, "..", "src");
	const lua = fs.readFileSync(path.join(root, "LastPrice.lua"), "utf8");
	const sell = fs.readFileSync(path.join(root, "SellPrice.lua"), "utf8");
	const unit = fs.readFileSync(path.join(root, "UnitPrice.lua"), "utf8");
	const toc = fs.readFileSync(path.join(root, "tabu-auc-ext.toc"), "utf8");
	const base = fs.readFileSync(path.join(root, "Locales", "Base.lua"), "utf8");
	assert.match(toc, /LastPrice\.lua/);
	assert.match(lua, /db\.items\[note\.itemID\]/);
	assert.match(lua, /bucket\[note\.variant\] = \{ unit = note\.unit, time = note\.time \}/);
	assert.match(lua, /existing\.unit == note\.unit/);
	assert.match(lua, /ns\.CaptureAuctionFaction\(\)/);
	assert.match(lua, /GetNormalizedRealmName/);
	assert.match(lua, /GetRealmName/);
	assert.match(lua, /C_AutoComplete\.GetAutoCompleteRealms/);
	assert.match(lua, /GetCurrentRegionName/);
	assert.match(lua, /GetCurrentRegion\(\)/);
	assert.match(lua, /IsGameRuleActive/);
	assert.equal(lua.includes("UnitGUID"), false);
	assert.match(lua, /UnitFactionGroup\("player"\)/);
	assert.match(lua, /world \.\. faction/);
	assert.match(lua, /showFullAuctionPrice/);
	assert.match(lua, /aucPriceStyle/);
	assert.match(lua, /Settings\.CreateDropdown\(category, style, StyleOptions, ns\.L\.AUC_PRICE_STYLE_OPTION_TIP\)/);
	assert.match(lua, /ns\.LastPrice\.PriceParts\(quote\.unit, quantity, ns\.LastPrice\.CutPercent\(shiftDown\)\)/);
	assert.match(lua, /ns\.LastPrice\.ShownParts\(parts, ns\.LastPrice\.PriceStyle\(TabuAucExtDB\.aucPriceStyle\)\)/);
	assert.match(lua, /ns\.UnitPrice\.StackCount\(tooltip, tooltipData\)/);
	assert.match(lua, /item\.trash\[variant\] = unit/);
	assert.match(lua, /return profit < minimum or profit <= 0/);
	assert.match(fs.readFileSync(path.join(root, "Core.lua"), "utf8"), /if deltaColor == COLOR_RED then/);
	assert.match(lua, /Settings\.CreateSlider\(category, profit, options, ns\.L\.TRASH_PROFIT_OPTION_TIP\)/);
	assert.match(lua, /CreateSliderOptions\(0, 100, 1\)/);
	assert.match(base, /TRASH_PROFIT_OPTION = "/);
	assert.match(sell, /ns\.LastPrice\.MarkQuoted\(TabuAucExtDB, fresh, choice, vendor, percent\)/);
	assert.match(sell, /ns\.TrashCutPercent\(\)/);
	assert.match(lua, /db\.items\[itemID\]\.mark\[variant\] = nil/);
	assert.match(lua, /item\.mark\[variant\] = not verdict/);
	assert.equal(lua.includes("SameAffixUnit"), false);
	assert.match(lua, /percent ~= ns\.TrashCutPercent\(\)/);
	assert.match(lua, /ns\.HouseCutPercent\(\) == ns\.TrashCutPercent\(\)/);
	assert.equal(lua.split("FactionListing()").length, 4);
	assert.match(sell, /ns\.BagSell\.RefreshOpenBags\(\)/);
	assert.match(lua, /note\.source ~= ns\.Price\.EXACT and note\.source ~= ns\.Price\.TYPE and note\.source ~= ns\.Price\.BLIZZARD/);
	assert.match(lua, /return math\.floor\(total \* percent \/ 100\)/);
	assert.match(lua, /return unit - cut/);
	assert.match(lua, /elapsed < SECONDS_PER_DAY/);
	assert.match(lua, /FormatAgeCount\(ns\.L\.AUC_PRICE_HOURS, math\.floor\(elapsed \/ SECONDS_PER_HOUR\)\)/);
	assert.match(lua, /FormatAgeCount\(ns\.L\.AUC_PRICE_DAYS, math\.floor\(elapsed \/ SECONDS_PER_DAY\)\)/);
	assert.match(lua, /ns\.LastPrice\.AgeText\(quote\.time, time\(\)\)/);
	const unitAt = unit.indexOf("AddTooltipPostCall(Enum.TooltipDataType.Item, ns.UnitPrice.OnTooltip)");
	const hookAt = unit.indexOf("ns.LastPrice.HookTooltip()");
	assert.ok(unitAt > 0 && hookAt > unitAt);
	assert.match(lua, /C_AuctionHouse\.GetItemKeyFromItem\(location\)/);
	assert.match(lua, /GameTooltip:RefreshDataNextUpdate\(\)/);
	assert.match(lua, /TooltipDataProcessor\.AddTooltipPostCall\(Enum\.TooltipDataType\.Item, ns\.LastPrice\.OnTooltip\)/);
	assert.match(lua, /return string\.format\("%s: %s \(%s\)", label, main, age\)/);
	assert.match(lua, /return string\.format\("%s: %s \(%s\) \(%s\)", label, main, extra, age\)/);
	assert.match(base, /AUC_PRICE_HOURS = "%dh"/);
	assert.match(base, /AUC_PRICE_DAYS = "%dd"/);
	assert.match(lua, /GameTooltip_AddErrorLine\(tooltip, text\)/);
	assert.match(base, /MARK_TRASH = "Manually marked as trash"/);
	assert.match(base, /MARK_NOT_TRASH = "Manually marked as NO trash"/);
	const priceAt = lua.indexOf("AddAucPriceLine(tooltip, main, extra, age)");
	const markAt = lua.indexOf("AddMarkLine(tooltip, PlayerMark(TabuAucExtDB, itemID, variant))");
	const hintAt = lua.indexOf("AddClickHint(tooltip, BagID(location))");
	assert.ok(priceAt > 0 && markAt > priceAt && hintAt > markAt);
	assert.match(lua, /GameTooltip_AddInstructionLine\(tooltip, text\)/);
	assert.match(lua, /ns\.BagSell\.Sellable\(location\) ~= false/);
	assert.match(lua, /if hints and remembered then/);
	assert.match(lua, /GameTooltip_AddInstructionLine\(tooltip, ns\.L\.FORGET_PRICE_HINT\)/);
	assert.match(lua, /ns\.PriceShare\.Development\(\) ~= true/);
	assert.match(lua, /IsControlKeyDown\(\)/);
	assert.match(lua, /IsAltKeyDown\(\)/);
	assert.match(lua, /ns\.LastPrice\.Forget\(TabuAucExtDB, itemID, variant, realm\)/);
	assert.match(lua, /ns\.PriceShare\.ForgetSent\(TabuAucExtDB, realm, itemID, variant\)/);
	assert.match(base, /FORGET_PRICE_HINT = "Ctrl \+ Alt clears the remembered auction price"/);
	assert.match(base, /TRASH_CLICK_HINT = "%s - clear trash \/ set trash"/);
	assert.match(lua, /child:SetParentInitializer\(parent, function\(\)/);
	assert.match(lua, /rememberLastPrice = true/);
	assert.match(lua, /showLastPrice = true/);
	assert.equal(lua.includes("HookScript"), false);
	assert.equal(lua.includes("SetMatchesSearch"), false);
	assert.equal(lua.includes("GameTooltip:SetScript"), false);
	assert.equal(lua.includes("GameTooltip:RefreshData("), false);
	const chooseAt = sell.indexOf("local choice = ns.Price.Choose(query)");
	const noteAt = sell.indexOf("ns.LastPrice.Note(fresh, choice)");
	assert.ok(chooseAt > 0 && noteAt > chooseAt);
	assert.equal(sell.split("ns.LastPrice.Note").length, 2);
	assert.match(unit, /ns\.LastPrice\.AddOptions\(category\)/);
	assert.match(base, /AUC_PRICE = "Auc price"/);
	for (const name of ["ruRU", "frFR", "deDE", "esES", "esMX", "ptBR"]) {
		const file = fs.readFileSync(path.join(root, "Locales", name + ".lua"), "utf8");
		assert.match(file, /AUC_PRICE = "/);
		assert.match(file, /REMEMBER_PRICE_OPTION = "/);
		assert.match(file, /SHOW_PRICE_OPTION = "/);
	}
});
