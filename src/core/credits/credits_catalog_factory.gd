class_name CreditsCatalogFactory
extends RefCounted
## Builds ordered [CreditsItem] list for the credits scroller.


static func build() -> Array[CreditsItem]:
	var items: Array[CreditsItem] = []
	var first_section: bool = true
	for section: Dictionary in CreditsCatalog.SECTIONS:
		if not first_section:
			items.append(CreditsItem.divider())
		first_section = false
		items.append(CreditsItem.section(str(section.get("title", ""))))
		var people: Array = section.get("people", []) as Array
		for row: Variant in people:
			var person: Dictionary = row as Dictionary
			items.append(
				CreditsItem.person(
					str(person.get("role", "")),
					str(person.get("name", "")),
					str(person.get("url", "")),
				)
			)
	items.append(CreditsItem.divider())
	items.append(CreditsItem.section(CreditsCatalog.SECTION_SPECIAL_THANKS))
	for row: Dictionary in CreditsCatalog.SPECIAL_THANKS_ROWS:
		items.append(
			CreditsItem.person(
				"",
				str(row.get("name", "")),
				str(row.get("url", "")),
			)
		)
	items.append(CreditsItem.thanks_for_playing())
	return items
