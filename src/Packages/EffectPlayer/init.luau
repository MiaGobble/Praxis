--[=[
	@class EffectPlayer

	Allows you to play visual effects created by standard visual effect plugins. This supports playing:
	* ParticleEmitters
	* Sounds
	* Tween and bezier animations
	* ModuleScripts
	* Beams
	* Trails
]=]

local EffectPlayer = {}

-- Types
type AnimationIndicator = Instance & {
	Duration : NumberValue,
	TweenStyle : StringValue,
	TweenDirection : StringValue,
	RepeatCount : NumberValue,
	Reverses : BoolValue,
	DelayTime : NumberValue,
}

type CFrameInstance = BasePart | Attachment | Camera

-- Services
const RunService = game:GetService("RunService")
const TweenService = game:GetService("TweenService")

-- Imports
local Bezier = require("@pkg/Bezier")

-- Variables
local ActiveTasks = {}

-- Get time from tween info
local function GetTimeFromTweenInfo(tweenInfo : TweenInfo) : number
	local Duration = tweenInfo.Time
	local Delay = tweenInfo.DelayTime

	if tweenInfo.Reverses then
		Duration *= 2
	end

	if tweenInfo.RepeatCount > 0 then
		Duration *= (tweenInfo.RepeatCount + 1)
	end

	return Duration + Delay
end

-- Helper function to calculate distance-based volume
local function CalculateVolume(sound : Sound, parentInstance : BasePart | Attachment) : number
	-- Return 1 if not using plugin
	if RunService:IsRunning() then
		return 1
	end

	local Camera = workspace.CurrentCamera

	if not Camera then
		return 1
	end

	local ParentPosition = if parentInstance:IsA("Attachment")
		then parentInstance.WorldPosition
		else parentInstance.Position

	local Distance = (ParentPosition - Camera.CFrame.Position).Magnitude

	-- Get rolloff properties from sound
	local MinDistance = sound.RollOffMinDistance
	local MaxDistance = sound.RollOffMaxDistance
	local RolloffMode = sound.RollOffMode

	-- Calculate volume based on distance and rolloff mode
	if Distance <= MinDistance then
		return 1
	elseif Distance >= MaxDistance then
		return 0
	end

	local Volume

	if RolloffMode == Enum.RollOffMode.Linear then
		Volume = 1 - ((Distance - MinDistance) / (MaxDistance - MinDistance))
	elseif RolloffMode == Enum.RollOffMode.Inverse then
		Volume = math.clamp(MinDistance / math.max(Distance, MinDistance), 0, 1)
	else -- Default to linear
		local Alpha = (Distance - MinDistance) / (MaxDistance - MinDistance)
		Volume = 1 - math.clamp(Alpha * Alpha, 0, 1)
	end

	return Volume
end

local function TweenInfoFromAnimationIndicator(animationIndicator : AnimationIndicator) : TweenInfo
	return TweenInfo.new(
		animationIndicator.Duration.Value,
		Enum.EasingStyle:FromName(animationIndicator.TweenStyle.Value),
		Enum.EasingDirection:FromName(animationIndicator.TweenDirection.Value),
		animationIndicator.RepeatCount.Value,
		animationIndicator.Reverses.Value,
		animationIndicator.DelayTime.Value
	)
end

-- Function to animate tweens
local function AnimateTween(parentAttachment : Attachment) : number?
	local Mover = parentAttachment:FindFirstChild("Mover") :: CFrameInstance?

	if not Mover then
		return nil
	end

	local Origin = parentAttachment:FindFirstChild("Origin") :: CFrameInstance?

	if not Origin then
		return nil
	end

	local Target = parentAttachment:FindFirstChild("Target") :: CFrameInstance?

	if not Target then
		return nil
	end

	local AnimationIndicator = parentAttachment:FindFirstChild("AnimationIndicator") :: AnimationIndicator?

	if not AnimationIndicator then
		return nil
	end

	local TweenStyle = TweenInfoFromAnimationIndicator(AnimationIndicator)

	local Tween = TweenService:Create(Mover, TweenStyle, {
		CFrame = Target.CFrame,
	})

	Mover.CFrame = Origin.CFrame
	Tween:Play()

	return GetTimeFromTweenInfo(TweenStyle)
end

-- Function to animate bezier tweens
local function AnimateBezier(parentAttachment : Attachment) : number?
	local Mover = parentAttachment:FindFirstChild("Mover") :: CFrameInstance?

	if not Mover then
		return nil
	end

	local Origin = parentAttachment:FindFirstChild("Origin") :: CFrameInstance?

	if not Origin then
		return nil
	end

	local Target = parentAttachment:FindFirstChild("Target") :: CFrameInstance?

	if not Target then
		return nil
	end

	local Midpoints : {Attachment?} = {parentAttachment:FindFirstChild("Midpoint") :: Attachment?}

	for _, midpoint in parentAttachment:GetChildren() do
		if not midpoint:IsA("Attachment") then
			continue
		end

		local IndexText = midpoint.Name:gsub("Midpoint", "")
		local MidpointIndex = tonumber(IndexText)

		if MidpointIndex then
			Midpoints[MidpointIndex] = midpoint
		end
	end

	local AnimationIndicator = parentAttachment:FindFirstChild("AnimationIndicator") :: AnimationIndicator?

	if not AnimationIndicator then
		return nil
	end

	local Positions = {}

	table.insert(Positions, Origin.WorldPosition)

	for _, midpoint in Midpoints do
		table.insert(Positions, midpoint.WorldPosition)
	end

	table.insert(Positions, Target.WorldPosition)

	local TweenStyle = TweenInfoFromAnimationIndicator(AnimationIndicator)

	local OldReferenceValue = Mover:FindFirstChild("ReferenceValue")

	if OldReferenceValue then
		OldReferenceValue:Destroy()
	end

	local ReferenceValue = Instance.new("NumberValue")
	ReferenceValue.Value = 0
	ReferenceValue.Name = "ReferenceValue"
	ReferenceValue.Parent = Mover

	local Tween = TweenService:Create(ReferenceValue, TweenStyle, {
		Value = 1,
	})

	Tween.Completed:Connect(function()
		ReferenceValue:Destroy()
	end)

	ReferenceValue.Changed:Connect(function()
		local Position = Bezier.Evaluate(Positions, ReferenceValue.Value)
		Mover.WorldPosition = Position
	end)

	--Debris:AddItem(ReferenceValue, GetTimeFromTweenInfo(TweenStyle))
	Mover.CFrame = Origin.CFrame
	Tween:Play()

	return GetTimeFromTweenInfo(TweenStyle)
end

-- Actually plays the effect
local function PlayEffect(this : Instance, bin : Instance) : number?
	local TotalDuration = nil
	local EmitDelay = this:GetAttribute("EmitDelay") :: number? or 0
	local EmitDuration = this:GetAttribute("EmitDuration") :: number? or 0

	if this:IsA("ModuleScript") then
		local Duplicate = this:Clone()
		Duplicate.Parent = script

		local Module : {Identifier : any, Callback : any, Cleanup : any, Lifetime : any} = require(Duplicate) :: any

		if typeof(Module) ~= "table" then
			return nil
		end

		if not Module.Identifier or Module.Identifier ~= "VISUAL_EFFECT" then
			return nil
		end

		if not Module.Callback then
			warn(`No callback found in {this:GetFullName()}`)
			return nil
		end

		if not Module.Cleanup then
			warn(`No cleanup found in {this:GetFullName()}`)
			return nil
		end

		if not Module.Lifetime then
			warn(`No lifetime found in {this:GetFullName()}`)
			return nil
		end

		task.delay(EmitDelay, function()
			(Module.Callback :: any)(this.Parent)

			task.delay(Module.Lifetime, function()
				local IsSuccess, ErrorMessage = pcall(function()
					(Module.Cleanup :: any)(this.Parent)
				end)

				if not IsSuccess then
					warn(ErrorMessage)
				end

				Duplicate:Destroy()
			end)
		end)

		TotalDuration = Module.Lifetime + EmitDelay
	elseif this:IsA("ParticleEmitter") then
		task.delay(EmitDelay, function()
			this:Emit(this:GetAttribute("EmitCount") :: number? or 1)

			if EmitDuration > 0 then
				this.Enabled = true

				task.delay(EmitDuration, function()
					this.Enabled = false
				end)
			end
		end)

		TotalDuration = EmitDuration + EmitDelay + this.Lifetime.Max
	elseif this:IsA("Sound") then
		local NewSound = this:Clone()
		NewSound.Parent = this.Parent or workspace

		task.delay(EmitDelay, function()
			-- Set initial volume based on distance
			if this.Parent and (this.Parent:IsA("BasePart") or this.Parent:IsA("Attachment")) then
				local Attenuation = CalculateVolume(this, this.Parent)
				NewSound.Volume *= Attenuation
			end

			if RunService:IsRunning() then
				NewSound:Play()
			else
				task.defer(function()
					NewSound:Play()
				end)
			end

			if EmitDuration > 0 then
				task.delay(EmitDuration, function()
					NewSound:Stop()
				end)
			end

			NewSound.Ended:Connect(function()
				NewSound:Destroy()
			end)
		end)

		if EmitDuration > 0 then
			TotalDuration = EmitDuration + EmitDelay
		else
			TotalDuration = (this.TimeLength / this.PlaybackSpeed) + EmitDelay
		end
	elseif this:IsA("Trail") then
		this.Enabled = false

		table.insert(ActiveTasks[bin], task.delay(EmitDelay, function()
			this.Enabled = true

			table.insert(ActiveTasks[bin], task.delay(EmitDuration, function()
				this.Enabled = false
			end))
		end))

		TotalDuration = EmitDuration + EmitDelay
	elseif this:IsA("StringValue") and this.Name == "AnimationIndicator" then
		if this.Value == "Tween" then
			TotalDuration = AnimateTween(this.Parent :: Attachment)
		elseif this.Value == "Bezier" then
			TotalDuration = AnimateBezier(this.Parent :: Attachment)
		end
	end

	return TotalDuration
end

--[=[
	@param bin Instance -- The bin of effect objects or a single effect object to play.
	@param ignoreAllDescendants boolean? -- If true, will not play effects on descendants of the bin. Defaults to false.
	@return number -- The total duration of the effect as a number.

	Plays a visual effect, returning the total duration of the effect as a number.
]=]

function EffectPlayer.PlayEffect(bin : Instance, ignoreAllDescendants : boolean?) : number
	if ActiveTasks[bin] then
		for _, activeTask in ActiveTasks[bin] do
			task.cancel(activeTask)
		end
	end

	ActiveTasks[bin] = {}

	local MaxTime = PlayEffect(bin, bin)
	MaxTime = MaxTime or 0

	if not ignoreAllDescendants then
		for _, this : Instance in bin:GetDescendants() do
			if not this:IsDescendantOf(workspace) then
				continue
			end

			local Duration = PlayEffect(this, bin)

			Duration = Duration or 0
			MaxTime = math.max(MaxTime, Duration)
		end
	end

	table.insert(ActiveTasks[bin], task.delay(MaxTime, function()
		ActiveTasks[bin] = nil
	end))

	return MaxTime
end

return EffectPlayer
