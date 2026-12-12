const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const addonRoot = path.join(__dirname, "..", "..", "src");

function catalog(file) {
	const text = fs.readFileSync(file, "utf8");
	const found = new Map();
	const pattern = /(?:ns\.L\.)?([A-Z][A-Z0-9_]*) = "((?:\\.|[^"\\])*)"/g;
	let match = pattern.exec(text);
	while (match != null) {
		found.set(match[1], match[2]);
		match = pattern.exec(text);
	}
	return found;
}

function supportedLocales(toc) {
	const names = [];
	const pattern = /^Locales\\(?!Base\.lua)([A-Za-z0-9]+)\.lua$/gm;
	let match = pattern.exec(toc);
	while (match != null) {
		names.push(match[1]);
		match = pattern.exec(toc);
	}
	return names;
}

test("every catalog string has a translation in every supported locale", () => {
	const toc = fs.readFileSync(path.join(addonRoot, "tabu-auc-ext.toc"), "utf8");
	const locales = supportedLocales(toc);
	assert.deepEqual(locales, ["ruRU", "frFR", "deDE", "esES", "esMX", "ptBR"]);
	const english = catalog(path.join(addonRoot, "Locales", "Base.lua"));
	assert.ok(english.size > 0);
	const notes = toc.match(/^## Notes: (.+)$/m);
	assert.ok(notes);
	for (const name of locales) {
		const translated = catalog(path.join(addonRoot, "Locales", name + ".lua"));
		for (const [key, sentence] of english) {
			assert.equal(translated.has(key), true, name + " missing " + key);
			const value = translated.get(key);
			assert.notEqual(value, "", name + " empty " + key);
			if (/[A-Za-z]/.test(sentence.replace(/%s/g, ""))) {
				assert.notEqual(value, sentence, name + " still English " + key);
			}
		}
		for (const key of translated.keys()) {
			assert.equal(english.has(key), true, name + " unknown " + key);
		}
		const localizedNotes = toc.match(new RegExp("^## Notes-" + name + ": (.+)$", "m"));
		assert.ok(localizedNotes, name + " missing addon list note");
		assert.notEqual(localizedNotes[1], "", name);
		assert.notEqual(localizedNotes[1], notes[1], name + " addon list note is still English");
	}
});

test("every displayed catalog key exists in the English catalog", () => {
	const english = catalog(path.join(addonRoot, "Locales", "Base.lua"));
	const files = fs.readdirSync(addonRoot).filter((name) => name.endsWith(".lua"));
	for (const name of files) {
		const text = fs.readFileSync(path.join(addonRoot, name), "utf8");
		const pattern = /ns\.L\.([A-Z][A-Z0-9_]*)/g;
		let match = pattern.exec(text);
		while (match != null) {
			assert.equal(english.has(match[1]), true, name + " uses missing " + match[1]);
			match = pattern.exec(text);
		}
	}
});
