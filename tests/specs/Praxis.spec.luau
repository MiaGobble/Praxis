local Praxis = require("@pkg/Praxis")

const PACKAGE_NAMES = {
	"Badges", "Bezier", "Binder", "Bucket", "Child", "DataStore", "DialogueTree", "EffectPlayer", "Initializer",
	"Input", "Iter", "Letterbox", "Oklab", "Optional", "ProgressionUtils", "RateLimiter", "Replicator", "SerDes", "Signal",
	"Symbol", "TagUtils", "Time", "TracebackUtils", "Typer", "ValuePacker",
}

it("exposes each package as it loads on its own", function()
	for _, name in PACKAGE_NAMES do
		expect(Praxis[name]).toBe(require(`@pkg/{name}`))
	end
end)

it("exposes SeamStoryUtils under its name", function()
	expect(Praxis.SeamStoryUtils).toBe(require("@pkg/SeamStoryUtils"))
end)

it("exposes Select, which it depends on", function()
	expect(Praxis.Select).toBe(require("@pkg/Select"))
end)
