import assert from "node:assert/strict";
import {test} from "node:test";
import {clean} from "../src/names.js";

test("ordinary names are fine", () => {
	for (const name of ["Garlic", "Knof 27", "Mr. Clove", "x_Nora_x", "Class act", "Dickens", "Therapist 9", "Sussex", "Pieter",
		"Hancock", "Essex Girl", "Assassin", "Koen", "Kees-Jan", "Wandering", "Peter ing", "123", "Cocktail", "Lullaby", "Nigerian Bob", "Zoë", "Søren"]) {
		assert.equal(clean(name), name);
	}
});

test("spaces are tidied up", () => {
	assert.equal(clean("  Sir   Clove "), "Sir Clove");
});

test("rude names are not, however they are written", () => {
	for (const name of ["fuck", "FuuuCk you", "5h1t", "s h i t", "f.u.c.k", "big ass", "a55", "Kanker", "k u t", "xXnaziXx", "Admin",
		"Sh1thead", "KKK", "fück"]) {
		assert.equal(clean(name), null, name);
	}
});

test("the form", () => {
	for (const name of ["", "ab", "a".repeat(15), "...", "<b>hi</b>", "na\nme", "gar\u4e00lic", null, 7, {}, undefined]) {
		assert.equal(clean(name), null, String(name));
	}
});
