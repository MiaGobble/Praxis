local EffectPlayer = require("@pkg/EffectPlayer")

const EFFECT_MODULE_SOURCE = [[
return {
	Identifier = "VISUAL_EFFECT",
	Lifetime = 0.05,
	Callback = function(parent)
		parent:SetAttribute("IsPlayed", true)
	end,
	Cleanup = function(parent)
		parent:SetAttribute("IsCleaned", true)
	end,
}
]]

-- Lune runs `task.delay(0)` after a bare `task.wait()` resumes, so effects need a short real wait to start
local function WaitForStart()
	task.wait(0.01)
end

local function Create(className : string, properties : {[string] : any}, parent : Instance?) : any
	local Created = Instance.new(className)

	for property, value in properties do
		Created[property] = value
	end

	Created.Parent = parent

	return Created
end

local function CreateBin() : Part
	return Create("Part", {}, workspace)
end

local function CreateEmitter(parent : Instance, attributes : {[string] : number}?) : ParticleEmitter
	local Emitter = Create("ParticleEmitter", {Lifetime = NumberRange.new(0.1, 0.2), Enabled = false}, parent)

	for name, value in attributes or {} do
		Emitter:SetAttribute(name, value)
	end

	return Emitter
end

local function CreateAnimation(style : "Tween" | "Bezier") : (Attachment, Attachment, Attachment)
	local Holder = Create("Attachment", {}, CreateBin())
	local Mover = Create("Attachment", {Name = "Mover"}, Holder)
	local Target = Create("Attachment", {Name = "Target", CFrame = CFrame.new(10, 0, 0), WorldPosition = Vector3.new(10, 0, 0)}, Holder)
	local Indicator = Create("StringValue", {Name = "AnimationIndicator", Value = style}, Holder)

	Create("Attachment", {Name = "Origin", CFrame = CFrame.new(0, 0, 0), WorldPosition = Vector3.zero}, Holder)
	Create("NumberValue", {Name = "Duration", Value = 0.1}, Indicator)
	Create("StringValue", {Name = "TweenStyle", Value = "Quad"}, Indicator)
	Create("StringValue", {Name = "TweenDirection", Value = "Out"}, Indicator)
	Create("NumberValue", {Name = "RepeatCount", Value = 1}, Indicator)
	Create("BoolValue", {Name = "Reverses", Value = true}, Indicator)
	Create("NumberValue", {Name = "DelayTime", Value = 0.05}, Indicator)

	return Holder, Mover, Target
end

describe("ParticleEmitter", function()
	it("emits, enables for EmitDuration, and lasts until its particles die", function()
		local Emitter = CreateEmitter(CreateBin(), {EmitCount = 3, EmitDuration = 0.1})

		expect(EffectPlayer.PlayEffect(Emitter)).toBeCloseTo(0.3)

		WaitForStart()

		expect(StateOf(Emitter).Emitted).toBe(3)
		expect(Emitter.Enabled).toBe(true)
	end)

	xit("adds EmitDelay to the duration", function()
		local Emitter = CreateEmitter(CreateBin(), {EmitDelay = 0.1})

		expect(EffectPlayer.PlayEffect(Emitter)).toBeCloseTo(0.3)
	end)
end)

describe("Bins", function()
	it("plays every descendant and returns the longest duration", function()
		local Bin = CreateBin()
		CreateEmitter(Bin)
		CreateEmitter(Bin, {EmitDuration = 0.5})

		expect(EffectPlayer.PlayEffect(Bin)).toBeCloseTo(0.7)
	end)

	it("plays only the bin itself when told to ignore descendants", function()
		local Bin = CreateBin()
		CreateEmitter(Bin)

		expect(EffectPlayer.PlayEffect(Bin, true)).toBe(0)
	end)

	it("skips descendants outside the workspace", function()
		local Bin = Instance.new("Part")
		CreateEmitter(Bin)

		expect(EffectPlayer.PlayEffect(Bin)).toBe(0)
	end)
end)

describe("Sound", function()
	it("plays a copy and lasts its length at its playback speed", function()
		local Bin = CreateBin()
		local Sound = Create("Sound", {TimeLength = 2, PlaybackSpeed = 2}, Bin)

		expect(EffectPlayer.PlayEffect(Sound)).toBe(1)

		WaitForStart()

		local Sounds = Bin:GetChildren()

		expect(#Sounds).toBe(2)
		expect(StateOf(Sounds[2]).IsPlaying).toBe(true)
		expect(StateOf(Sound).IsPlaying).toBeNil()
	end)

	it("lasts EmitDuration when set", function()
		local Sound = Create("Sound", {TimeLength = 2}, CreateBin())
		Sound:SetAttribute("EmitDuration", 0.5)

		expect(EffectPlayer.PlayEffect(Sound)).toBe(0.5)
	end)
end)

describe("Trail", function()
	it("turns on for EmitDuration", function()
		local Trail = Create("Trail", {Enabled = true}, CreateBin())
		Trail:SetAttribute("EmitDuration", 0.1)

		expect(EffectPlayer.PlayEffect(Trail)).toBe(0.1)
		expect(Trail.Enabled).toBe(false)

		WaitForStart()

		expect(Trail.Enabled).toBe(true)
	end)
end)

describe("ModuleScript", function()
	it("calls back, then cleans up after its lifetime", function()
		local Bin = CreateBin()
		local Module = Create("ModuleScript", {Source = EFFECT_MODULE_SOURCE}, Bin)

		expect(EffectPlayer.PlayEffect(Module)).toBe(0.05)

		WaitForStart()

		expect(Bin:GetAttribute("IsPlayed")).toBe(true)
		expect(Bin:GetAttribute("IsCleaned")).toBeNil()

		task.wait(0.1)

		expect(Bin:GetAttribute("IsCleaned")).toBe(true)
	end)

	it("ignores modules that are not effects", function()
		local Module = Create("ModuleScript", {Source = "return {}"}, CreateBin())

		expect(EffectPlayer.PlayEffect(Module)).toBe(0)
	end)

	it("warns about effects missing a cleanup", function()
		local Source = EFFECT_MODULE_SOURCE:gsub("Cleanup = ", "Unused = ")
		local Module = Create("ModuleScript", {Source = Source}, CreateBin())

		EffectPlayer.PlayEffect(Module)

		expect(TakeWarns()[1]).toContain("No cleanup found")
	end)
end)

describe("Animations", function()
	it("tweens the mover from the origin to the target", function()
		local Holder, Mover, Target = CreateAnimation("Tween")

		expect(EffectPlayer.PlayEffect(Holder)).toBeCloseTo(0.45)
		expect(Mover.CFrame).toBe(Target.CFrame)
	end)

	xit("moves the mover along a bezier to the target", function()
		local Holder, Mover, Target = CreateAnimation("Bezier")

		expect(EffectPlayer.PlayEffect(Holder)).toBeCloseTo(0.45)
		expect(Mover.WorldPosition).toBeCloseTo(Target.WorldPosition)
	end)
end)
