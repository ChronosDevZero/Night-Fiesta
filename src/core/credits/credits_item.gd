class_name CreditsItem
extends RefCounted
## One row in the credits scroll: section header, person, divider, or thanks marker.


enum Kind {
	SECTION,
	PERSON,
	DIVIDER,
	THANKS_FOR_PLAYING,
}

var kind: Kind = Kind.SECTION
## Section title, or person role (empty for special-thanks-only names).
var role: String = ""
var display_name: String = ""
## Dummy or real profile URL; empty when not clickable.
var url: String = ""


static func section(title: String) -> CreditsItem:
	var item := CreditsItem.new()
	item.kind = Kind.SECTION
	item.role = title
	return item


static func person(p_role: String, p_name: String, p_url: String) -> CreditsItem:
	var item := CreditsItem.new()
	item.kind = Kind.PERSON
	item.role = p_role
	item.display_name = p_name
	item.url = p_url
	return item


static func divider() -> CreditsItem:
	var item := CreditsItem.new()
	item.kind = Kind.DIVIDER
	return item


static func thanks_for_playing() -> CreditsItem:
	var item := CreditsItem.new()
	item.kind = Kind.THANKS_FOR_PLAYING
	item.display_name = "Thanks for playing"
	return item
