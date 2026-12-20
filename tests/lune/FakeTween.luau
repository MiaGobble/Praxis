-- TweenService stand-ins: TweenInfo keeps its settings, and a Tween jumps
-- straight to its goals when played, firing Changed and Completed.

local FakeTween = {}
FakeTween.__index = FakeTween

-- Types
export type TweenInfo = {
	Time : number,
	EasingStyle : any,
	EasingDirection : any,
	RepeatCount : number,
	Reverses : boolean,
	DelayTime : number,
}

export type FakeTween = typeof(setmetatable({} :: {
	Instance : Instance,
	TweenInfo : TweenInfo,
	Goals : {[string] : any},
	Completed : any,
}, FakeTween))

-- Imports
local Polyfills = require("./Polyfills")
local TestSignal = require("./TestSignal")

FakeTween.TweenInfo = {}

function FakeTween.TweenInfo.new(time : number?, easingStyle : any, easingDirection : any, repeatCount : number?, reverses : boolean?, delayTime : number?) : TweenInfo
	return {
		Time = time or 1,
		EasingStyle = easingStyle,
		EasingDirection = easingDirection,
		RepeatCount = repeatCount or 0,
		Reverses = reverses or false,
		DelayTime = delayTime or 0,
	}
end

function FakeTween.new(instance : Instance, tweenInfo : TweenInfo, goals : {[string] : any}) : FakeTween
	local self = setmetatable({}, FakeTween)

	self.Instance = instance
	self.TweenInfo = tweenInfo
	self.Goals = goals
	self.Completed = TestSignal.new()

	return self
end

function FakeTween.Play(self : FakeTween)
	for property, value in self.Goals do
		(self.Instance :: any)[property] = value
		Polyfills.SignalFor(self.Instance, "Changed"):Fire(property)
	end

	self.Completed:Fire()
end

return FakeTween
