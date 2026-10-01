class_name CreditsCatalog
extends RefCounted
## Static credit roster, grouped by category. Clickable names open url when set.


const SECTION_DIRECTION: String = "Direction"
const SECTION_ART: String = "Art"
const SECTION_MUSIC: String = "Music"
const SECTION_PROGRAMMING: String = "Programming"
const SECTION_VOICE: String = "Voice"
const SECTION_SPECIAL_THANKS: String = "Special thanks"

## Ordered categories. Each: title + people[{role, name, url}].
const SECTIONS: Array[Dictionary] = [
	{
		"title": SECTION_DIRECTION,
		"people": [
			{
				"role": "Director",
				"name": "Chronos",
				"url": "https://github.com/ChronosDevZero",
			},
			{
				"role": "Writer",
				"name": "John Leppik",
				"url": "https://itch.io/profile/ice-husky",
			},
		],
	},
	{
		"title": SECTION_ART,
		"people": [
			{
				"role": "Background Artist",
				"name": "Aglaée Levoyer-Durand",
				"url": "https://www.instagram.com/_frogs_lover__/",
			},
			{
				"role": "Character Artist",
				"name": "Amanda Fortes",
				"url": "https://amandafortes750.wixsite.com/game-artist-portfoli",
			},
			{
				"role": "UI Artist",
				"name": "Aglaée Levoyer-Durand",
				"url": "https://www.instagram.com/_frogs_lover__/",
			},
			{
				"role": "Game Page Artist",
				"name": "Melancholiaslament",
				"url": "https://artfight.net/~Psychoanalyst",
			},
		],
	},
	{
		"title": SECTION_MUSIC,
		"people": [
			{
				"role": "Soundtrack Composer",
				"name": "Xiii Shogun",
				"url": "https://www.youtube.com/watch?v=2X-WfHd3hOI",
			},
			{
				"role": "SFX Engineer",
				"name": "Chronos",
				"url": "https://github.com/ChronosDevZero",
			},
		],
	},
	{
		"title": SECTION_PROGRAMMING,
		"people": [
			{
				"role": "Lead Programmer",
				"name": "Chronos",
				"url": "https://github.com/ChronosDevZero",
			},
			{
				"role": "Programmer",
				"name": "Nogard",
				"url": "https://github.com/gomenasia",
			},
		],
	},
	{
		"title": SECTION_VOICE,
		"people": [
			{
				"role": "Voice Acting Director",
				"name": "WouldYouKindly",
				"url": "https://en.wikipedia.org/wiki/BioShock",
			},
			{
				"role": "Cia Montillia",
				"name": "Rotem Fenichel",
				"url": "https://rotem-fenichel.carrd.co/",
			},
			{
				"role": "The Medium",
				"name": "David Wamala",
				"url": "https://davidwamala.com/",
			},
			{
				"role": "Pepper Wilde",
				"name": "Lumi Altair",
				"url": "https://lumialtair.carrd.co/",
			},
			{
				"role": "Michael Gumont",
				"name": "NoxiousVA",
				"url": "https://noxiousva.carrd.co/",
			},
			{
				"role": "Mary May",
				"name": "Meg TheLovableDork",
				"url": "https://www.castingcall.club/m/megthelovabledork",
			},
			{
				"role": "Constance Peterson",
				"name": "Ren_",
				"url": "https://linktr.ee/renovershares",
			},
			{
				"role": "Randy Sommers / Harry Houdini",
				"name": "Nate DuFort",
				"url": "https://www.natedufort.com/",
			},
		],
	},
]

## Special thanks — name only (no URL / not clickable).
const SPECIAL_THANKS_ROWS: Array[Dictionary] = [
	{"name": "Melina", "url": ""},
	{"name": "George", "url": ""},
	{"name": "Tzeni", "url": ""},
	{"name": "Antigoni", "url": ""},
	{"name": "Soulis", "url": ""},
	{"name": "Emma", "url": ""},
	{"name": "Jojo", "url": ""},
]
