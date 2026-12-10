const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const LAST_PUBLISHED = "1.5.2";
const SHARE = "share";
const QUIET = 600;
const HEARD_LIMIT = 20;

function parts(text) {
	if (typeof text !== "string") return null;
	const match = /^(\d+)\.(\d+)\.(\d+)$/.exec(text);
	if (match == null) return null;
	return [Number(match[1]), Number(match[2]), Number(match[3])];
}

function compare(left, right) {
	const a = parts(left);
	const b = parts(right);
	if (a == null || b == null) return null;
	for (let index = 0; index < 3; index += 1) {
		if (a[index] !== b[index]) return a[index] < b[index] ? -1 : 1;
	}
	return 0;
}

function releaseVersion(metadata) {
	if (compare(metadata, metadata) === 0) return metadata;
	return LAST_PUBLISHED;
}

function isDevelopment(metadata) {
	return typeof metadata === "string" && metadata !== "" && compare(metadata, metadata) !== 0;
}

function heardLine(formatText, version, player, item, price) {
	if (typeof formatText !== "string" || typeof version !== "string" || version === "") return null;
	if (typeof player !== "string" || player === "" || typeof item !== "string" || item === "") return null;
	if (typeof price !== "string" || price === "") return null;
	const values = [version, player, item, price];
	let index = 0;
	const line = formatText.replace(/%s/g, () => {
		const value = values[index];
		index += 1;
		return value == null ? "" : value;
	});
	if (index !== 4) return null;
	return line;
}

function parse(text) {
	if (typeof text !== "string") return null;
	const head = /^(\d+) (\d+\.\d+\.\d+)(.*)$/.exec(text);
	if (head == null || head[1] !== "1") return null;
	const version = head[2];
	if (compare(version, version) !== 0) return null;
	const price = /^ (\d+) (-?\d+:-?\d+:-?\d+) (\d+) ([A-Za-z0-9]+)$/.exec(head[3]);
	if (price != null) {
		const itemID = Number(price[1]);
		const unit = Number(price[3]);
		if (itemID > 0 && unit > 0 && realmKey(price[4]) != null) {
			return { version, itemID, variant: price[2], unit, realm: realmKey(price[4]) };
		}
	}
	return { version };
}

function realmKey(name) {
	if (typeof name !== "string") return null;
	const compact = name.replace(/[\s\-']/g, "");
	if (!/^[A-Za-z0-9]+$/.test(compact)) return null;
	return compact;
}

function message(version, itemID, variant, unit, realm) {
	if (compare(version, version) !== 0) return null;
	if (typeof itemID !== "number" || itemID <= 0 || itemID !== Math.floor(itemID)) return null;
	if (typeof variant !== "string" || /^-?\d+:-?\d+:-?\d+$/.test(variant) !== true) return null;
	if (typeof unit !== "number" || unit <= 0 || unit !== Math.floor(unit)) return null;
	const key = realmKey(realm);
	if (key == null) return null;
	return "1 " + version + " " + itemID + " " + variant + " " + unit + " " + key;
}

function shouldAnnounce(remote, localVersion, announced) {
	if (compare(remote, localVersion) !== 1) return false;
	if (compare(announced, announced) !== 0) return true;
	return compare(remote, announced) === 1;
}

function notice(db, remote, localVersion) {
	if (db == null || shouldAnnounce(remote, localVersion, db.announcedAddonVersion) !== true) return false;
	db.announcedAddonVersion = remote;
	return true;
}

function remember(db, note) {
	if (note == null || note.remember !== true || note.source !== SHARE) return false;
	if (typeof note.unit !== "number" || note.unit <= 0) return false;
	if (typeof note.itemID !== "number" || typeof note.variant !== "string" || note.variant === "") return false;
	if (typeof note.time !== "number") return false;
	if (db.items == null) db.items = {};
	if (db.items[note.itemID] == null) db.items[note.itemID] = {};
	if (db.items[note.itemID].quotes == null) db.items[note.itemID].quotes = {};
	const realm = realmKey(note.realm);
	if (realm == null) return false;
	if (db.items[note.itemID].quotes[realm] == null) db.items[note.itemID].quotes[realm] = {};
	db.items[note.itemID].quotes[realm][note.variant] = { unit: note.unit, time: note.time };
	return true;
}

function isSelf(sender, player) {
	if (typeof sender !== "string" || typeof player !== "string" || player === "") return false;
	const dash = sender.indexOf("-");
	const short = dash === -1 ? sender : sender.slice(0, dash);
	return short === player;
}

function slot(itemID, variant) {
	return itemID + "\n" + variant;
}

function due(sentAt, now) {
	if (typeof now !== "number") return false;
	if (typeof sentAt !== "number") return true;
	return now - sentAt >= QUIET;
}

function markSent(db, realm, itemID, variant, now) {
	const key = realmKey(realm);
	if (db == null || key == null || typeof now !== "number" || typeof itemID !== "number" || typeof variant !== "string") return false;
	if (db.broadcast == null) db.broadcast = {};
	if (db.broadcast[key] == null) db.broadcast[key] = {};
	const bucket = db.broadcast[key];
	for (const stampKey of Object.keys(bucket)) {
		if (typeof bucket[stampKey] !== "number" || now - bucket[stampKey] >= QUIET) delete bucket[stampKey];
	}
	bucket[slot(itemID, variant)] = now;
	return true;
}

function sentAt(db, realm, itemID, variant) {
	const key = realmKey(realm);
	if (db == null || db.broadcast == null || key == null || db.broadcast[key] == null) return null;
	const stamp = db.broadcast[key][slot(itemID, variant)];
	return typeof stamp === "number" ? stamp : null;
}

function allowHear(now, count, second) {
	const window = Math.floor(now);
	if (second !== window) return { count: 1, second: window, allowed: true };
	if (count >= HEARD_LIMIT) return { count, second, allowed: false };
	return { count: count + 1, second, allowed: true };
}

function accept(db, text, sender, player, now, localVersion, localRealm, queue) {
	if (isSelf(sender, player)) return { announced: false, wrote: false };
	const parsed = parse(text);
	if (parsed == null) return { announced: false, wrote: false };
	const announced = notice(db, parsed.version, localVersion);
	if (parsed.itemID == null || db == null || db.rememberLastPrice !== true) {
		return { announced, wrote: false };
	}
	if (realmKey(parsed.realm) == null || realmKey(parsed.realm) !== realmKey(localRealm)) {
		return { announced, wrote: false };
	}
	const wrote = remember(db, {
		remember: true,
		source: SHARE,
		unit: parsed.unit,
		itemID: parsed.itemID,
		variant: parsed.variant,
		time: now,
		realm: parsed.realm,
	});
	markSent(db, parsed.realm, parsed.itemID, parsed.variant, now);
	if (queue != null) delete queue[slot(parsed.itemID, parsed.variant)];
	return { announced, wrote };
}

function offer(db, queue, itemID, variant, unit, metadata, realm, now) {
	if (db == null || db.rememberLastPrice !== true) return false;
	if (!due(sentAt(db, realm, itemID, variant), now)) return false;
	const text = message(releaseVersion(metadata), itemID, variant, unit, realm);
	if (text == null) return false;
	queue[itemID + "\n" + variant] = text;
	return true;
}

function disable(queue) {
	for (const key of Object.keys(queue)) delete queue[key];
}

test("versions compare as major, minor, then patch", () => {
	assert.equal(compare("1.4.0", "1.4.1"), -1);
	assert.equal(compare("1.5.0", "1.4.9"), 1);
	assert.equal(compare("1.10.0", "1.4.0"), 1);
	assert.equal(compare("1.4.0", "1.4.0"), 0);
	assert.equal(compare("@project-version@", "1.4.0"), null);
});

test("only the working copy prints an incoming price", () => {
	const formatText = "%s from %s: %s for %s";
	assert.equal(isDevelopment("@project-version@"), true);
	assert.equal(isDevelopment("1.5.0-dirty"), true);
	assert.equal(isDevelopment("dev"), true);
	assert.equal(isDevelopment("1.5.0"), false);
	assert.equal(isDevelopment(null), false);
	assert.equal(heardLine(formatText, "1.5.0", "Bob", "Linen Cloth", "1g"), "1.5.0 from Bob: Linen Cloth for 1g");
	assert.equal(heardLine(formatText, "1.5.0", "Bob", "", "1g"), null);
	assert.equal(isDevelopment("1.5.0") ? heardLine(formatText, "1.5.0", "Bob", "Linen Cloth", "1g") : null, null);
});

test("the working copy reports the last published version", () => {
	assert.equal(releaseVersion("1.4.0"), "1.4.0");
	assert.equal(releaseVersion("1.5.0"), "1.5.0");
	assert.equal(releaseVersion("@project-version@"), "1.5.2");
	assert.equal(releaseVersion(null), "1.5.2");
});

test("a price line round-trips and a broken tail still carries the version", () => {
	const text = message("1.4.0", 12345, "60:-133:0", 50000, "Forever");
	assert.equal(text, "1 1.4.0 12345 60:-133:0 50000 Forever");
	assert.deepEqual(parse(text), { version: "1.4.0", itemID: 12345, variant: "60:-133:0", unit: 50000, realm: "Forever" });
	assert.deepEqual(parse("1 1.5.0 nope"), { version: "1.5.0" });
	assert.deepEqual(parse("1 1.5.0 10 1:2:3 0"), { version: "1.5.0" });
	assert.deepEqual(parse("1 1.5.0 10 1:2:3 4"), { version: "1.5.0" });
	assert.equal(parse("2 1.5.0 10 1:2:3 4 Forever"), null);
	assert.equal(parse("hello"), null);
	assert.equal(message("@project-version@", 1, "0:0:0", 1, "Forever"), null);
	assert.equal(message("1.4.0", 1, "0:0:0", 1, ""), null);
});

test("the outdated notice is printed once per newer version", () => {
	const db = {};
	assert.equal(notice(db, "1.5.0", "1.4.0"), true);
	assert.equal(db.announcedAddonVersion, "1.5.0");
	assert.equal(notice(db, "1.5.0", "1.4.0"), false);
	assert.equal(notice(db, "1.4.1", "1.4.0"), false);
	assert.equal(notice(db, "1.6.0", "1.4.0"), true);
	assert.equal(notice(db, "1.4.0", "1.4.0"), false);
	assert.equal(notice({ announcedAddonVersion: "junk" }, "1.5.0", "1.4.0"), true);
});

test("a received price overwrites the quote and does not enter the outgoing queue", () => {
	const db = { rememberLastPrice: true, items: { 12345: { quotes: { Forever: { "60:0:0": { unit: 10, time: 1 } } }, trash: { "60:0:0": 10 } } } };
	const queue = {};
	const result = accept(db, "1 1.5.0 12345 60:0:0 80 Forever", "Other-Realm", "Me", 90, "1.4.0", "Forever");
	assert.equal(result.wrote, true);
	assert.equal(result.announced, true);
	assert.deepEqual(db.items[12345].quotes.Forever["60:0:0"], { unit: 80, time: 90 });
	assert.equal(db.items[12345].trash["60:0:0"], 10);
	assert.deepEqual(queue, {});
	const foreign = accept(db, "1 1.6.0 12345 60:0:0 1 Area52", "Other-Realm", "Me", 92, "1.4.0", "Forever");
	assert.equal(foreign.wrote, false);
	assert.equal(foreign.announced, true);
	assert.deepEqual(db.items[12345].quotes.Forever["60:0:0"], { unit: 80, time: 90 });
	assert.equal(db.items[12345].quotes.Area52, undefined);
	assert.equal(accept(db, "1 1.5.0 12345 60:0:0 80 Forever", "Me-Realm", "Me", 91, "1.4.0", "Forever").wrote, false);
	const quiet = { rememberLastPrice: false };
	assert.equal(accept(quiet, "1 1.4.0 9 0:0:0 3 Forever", "Other", "Me", 1, "1.4.0", "Forever").wrote, false);
});

test("a local price is queued once per variant and remembering off clears the queue", () => {
	const db = { rememberLastPrice: true };
	const queue = {};
	assert.equal(offer(db, queue, 5, "1:0:0", 20, "@project-version@", "Forever", 1000), true);
	assert.equal(queue["5\n1:0:0"], "1 1.5.2 5 1:0:0 20 Forever");
	assert.equal(offer(db, queue, 5, "1:0:0", 30, "1.4.0", "Area 52", 1000), true);
	assert.equal(queue["5\n1:0:0"], "1 1.4.0 5 1:0:0 30 Area52");
	assert.equal(offer(db, queue, 6, "0:0:0", 1, "1.4.0", "", 1000), false);
	assert.equal(offer({ rememberLastPrice: false }, queue, 6, "0:0:0", 1, "1.4.0", "Forever", 1000), false);
	disable(queue);
	assert.deepEqual(queue, {});
});

test("the same item stays quiet for 10 minutes after a send or a received price", () => {
	assert.equal(due(undefined, 1000), true);
	assert.equal(due(1000, 1599), false);
	assert.equal(due(1000, 1600), true);
	const db = { rememberLastPrice: true };
	const queue = {};
	assert.equal(offer(db, queue, 5, "1:0:0", 20, "1.4.0", "Forever", 1000), true);
	markSent(db, "Forever", 5, "1:0:0", 1000);
	assert.equal(offer(db, queue, 5, "1:0:0", 21, "1.4.0", "Forever", 1500), false);
	assert.equal(offer(db, queue, 5, "9:0:0", 21, "1.4.0", "Forever", 1500), true);
	assert.equal(offer(db, queue, 5, "1:0:0", 21, "1.4.0", "Forever", 1600), true);
	const pending = { "5\n1:0:0": "pending" };
	accept(db, "1 1.4.0 5 1:0:0 40 Forever", "Other", "Me", 2000, "1.4.0", "Forever", pending);
	assert.equal(pending["5\n1:0:0"], undefined);
	assert.equal(db.broadcast.Forever["5\n1:0:0"], 2000);
	assert.equal(offer(db, queue, 5, "1:0:0", 40, "1.4.0", "Forever", 2001), false);
	const first = allowHear(10.2, 0, null);
	assert.equal(first.allowed, true);
	let heard = first;
	for (let step = 0; step < 19; step += 1) heard = allowHear(10.8, heard.count, heard.second);
	assert.equal(heard.allowed, true);
	assert.equal(allowHear(10.9, heard.count, heard.second).allowed, false);
});

test("the addon joins its channel and sends only a remembered local price", () => {
	const root = path.join(__dirname, "..", "src");
	const lua = fs.readFileSync(path.join(root, "PriceShare.lua"), "utf8");
	const last = fs.readFileSync(path.join(root, "LastPrice.lua"), "utf8");
	const toc = fs.readFileSync(path.join(root, "tabu-auc-ext.toc"), "utf8");
	const base = fs.readFileSync(path.join(root, "Locales", "Base.lua"), "utf8");
	assert.match(toc, /PriceShare\.lua/);
	assert.match(lua, /LAST_PUBLISHED = "1\.5\.2"/);
	assert.match(lua, /CHANNEL = "tabuaucext"/);
	assert.match(lua, /PREFIX = "TabuAucExt"/);
	assert.match(lua, /C_ChatInfo\.RegisterAddonMessagePrefix\(PREFIX\)/);
	assert.match(lua, /Sending stays off until the client allows it again/);
	assert.match(lua, /if not SendingPermitted\(\) then/);
	assert.match(lua, /C_ChatInfo\.SendAddonMessage\(PREFIX, text, "CHANNEL", tostring\(id\)\)/);
	assert.match(lua, /JoinPermanentChannel\(CHANNEL\)/);
	assert.match(lua, /LeaveChannelByName\(CHANNEL\)/);
	assert.match(lua, /frame:RegisterEvent\("CHAT_MSG_ADDON"\)/);
	assert.match(lua, /print\(ns\.L\.OUTDATED_ADDON\)/);
	assert.match(lua, /return ns\.PriceShare\.Compare\(metadata, metadata\) ~= 0/);
	assert.match(lua, /C_Item\.GetItemNameByID\(itemID\)/);
	assert.match(lua, /GetCoinTextureString\(copper, 12\)/);
	assert.match(lua, /C_Item\.RequestLoadItemDataByID\(itemID\)/);
	assert.match(lua, /frame:RegisterEvent\("ITEM_DATA_LOAD_RESULT"\)/);
	assert.match(lua, /ns\.PriceShare\.IsDevelopment\(metadata\) ~= true/);
	assert.match(lua, /ns\.PriceShare\.IsDevelopment\(Metadata\(\)\) ~= true/);
	assert.match(lua, /print\(line\)/);
	assert.match(base, /SHARE_HEARD = "%s from %s: %s for %s"/);
	assert.match(lua, /db\.announcedAddonVersion = remote/);
	assert.match(lua, /source = "share"/);
	assert.match(lua, /parsed\.realm/);
	assert.match(lua, /QUIET = 600/);
	assert.match(lua, /HEARD_LIMIT = 20/);
	assert.equal(lua.includes("while true"), false);
	assert.match(last, /GetNormalizedRealmName/);
	assert.match(last, /note\.source ~= "share"/);
	assert.match(last, /ns\.PriceShare\.Offer\(itemID, variant, choice\.amount\)/);
	assert.match(last, /remember:SetValueChangedCallback\(function\(\)/);
	assert.match(base, /OUTDATED_ADDON = "tabu-auc-ext is out of date\. A newer version is available on CurseForge\."/);
});
