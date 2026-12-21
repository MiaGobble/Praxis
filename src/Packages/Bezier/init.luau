--[=[
	@class Bezier

	A utility module for working with Bezier curves.
]=]

local Bezier = {}

-- Imports
local ValuePacker = require("@pkg/ValuePacker")

local function LerpComponentValues(startComponents : {number}, endComponents : {number}, alphaValue : number) : {number}
	local LerpedComponents = table.create(#startComponents) :: {number}

	for componentIndex = 1, #startComponents do
		LerpedComponents[componentIndex] = startComponents[componentIndex] + (endComponents[componentIndex] - startComponents[componentIndex]) * alphaValue
	end

	return LerpedComponents
end

local function PackValueFromComponents(componentValues : {number}, valueType : string) : any
	local PackedValue = ValuePacker.PackValue(componentValues, valueType)

	if PackedValue == nil then
		error(`Bezier does not support packing values of type {valueType}`)
	end

	return PackedValue
end

local function UnpackControlPoints(controlPoints : {any}) : ({{number}}, string)
	if #controlPoints < 2 then
		error("Bezier requires at least 2 control points")
	end

	local ValueType = typeof(controlPoints[1])
	local FirstPointComponents = ValuePacker.UnpackValue(controlPoints[1], ValueType)

	if #FirstPointComponents == 0 then
		error(`Bezier does not support control point type {ValueType}`)
	end

	local ComponentCount = #FirstPointComponents
	local UnpackedControlPoints = table.create(#controlPoints) :: {{number}}

	UnpackedControlPoints[1] = FirstPointComponents

	for controlPointIndex = 2, #controlPoints do
		local CurrentControlPoint = controlPoints[controlPointIndex]
		local CurrentControlPointType = typeof(CurrentControlPoint)

		if CurrentControlPointType ~= ValueType then
			error(`All control points must share one type; expected {ValueType}, got {CurrentControlPointType} at index {controlPointIndex}`)
		end

		local CurrentControlPointComponents = ValuePacker.UnpackValue(CurrentControlPoint, ValueType)

		if #CurrentControlPointComponents == 0 then
			error(`Bezier does not support control point type {ValueType}`)
		end

		if #CurrentControlPointComponents ~= ComponentCount then
			error(`Control point component count mismatch at index {controlPointIndex}`)
		end

		UnpackedControlPoints[controlPointIndex] = CurrentControlPointComponents
	end

	return UnpackedControlPoints, ValueType
end

local function EvaluateUnpackedControlPoints(unpackedControlPoints : {{number}}, alphaValue : number) : {number}
	local WorkingControlPoints = table.clone(unpackedControlPoints)

	for currentRowSize = #WorkingControlPoints, 2, -1 do
		for pointIndex = 1, currentRowSize - 1 do
			WorkingControlPoints[pointIndex] = LerpComponentValues(WorkingControlPoints[pointIndex], WorkingControlPoints[pointIndex + 1], alphaValue)
		end
	end

	return WorkingControlPoints[1]
end

local function NormalizeVectorComponentsIfNeeded(componentValues : {number}, valueType : string) : {number}
	if valueType == "Vector2" then
		local Magnitude = math.sqrt(componentValues[1] * componentValues[1] + componentValues[2] * componentValues[2])

		if Magnitude == 0 then
			return componentValues
		end

		return {
			componentValues[1] / Magnitude,
			componentValues[2] / Magnitude,
		}
	end

	if valueType == "Vector3" then
		local Magnitude = math.sqrt(
			componentValues[1] * componentValues[1]
				+ componentValues[2] * componentValues[2]
				+ componentValues[3] * componentValues[3]
		)

		if Magnitude == 0 then
			return componentValues
		end

		return {
			componentValues[1] / Magnitude,
			componentValues[2] / Magnitude,
			componentValues[3] / Magnitude,
		}
	end

	return componentValues
end

--[=[
	@param startPoint any -- Starting point
	@param endPoint any -- End point
	@param alphaValue number -- Interpolation alpha from 0 to 1
	@return any

	Linearly interpolates between two points.
]=]

function Bezier.Lerp(startPoint : any, endPoint : any, alphaValue : number) : any
	local StartPointType = typeof(startPoint)

	if typeof(endPoint) ~= StartPointType then
		error(`StartPoint and EndPoint must share one type, got {StartPointType} and {typeof(endPoint)}`)
	end

	local StartComponents = ValuePacker.UnpackValue(startPoint, StartPointType)
	local EndComponents = ValuePacker.UnpackValue(endPoint, StartPointType)

	if #StartComponents == 0 then
		error(`Bezier does not support type {StartPointType}`)
	end

	if #StartComponents ~= #EndComponents then
		error(`Component count mismatch while lerping type {StartPointType}`)
	end

	local LerpedComponents = LerpComponentValues(StartComponents, EndComponents, math.clamp(alphaValue, 0, 1))

	return PackValueFromComponents(LerpedComponents, StartPointType)
end

--[=[
	@param controlPoints {any} -- Curve control points, minimum of 2
	@param alphaValue number -- Position on curve from 0 to 1
	@return any

	Evaluates a Bezier curve at t using De Casteljau's algorithm.
]=]

function Bezier.Evaluate(controlPoints : {any}, alphaValue : number) : any
	local UnpackedControlPoints, ValueType = UnpackControlPoints(controlPoints)
	local ClampedAlphaValue = math.clamp(alphaValue, 0, 1)
	local EvaluatedComponents = EvaluateUnpackedControlPoints(UnpackedControlPoints, ClampedAlphaValue)

	return PackValueFromComponents(EvaluatedComponents, ValueType)
end

--[=[
	@param startPoint any -- Start point
	@param controlPoint any -- Handle point
	@param endPoint any -- End point
	@param alphaValue number -- Position on curve from 0 to 1
	@return any

	Evaluates a quadratic Bezier curve (3 points) at t.
]=]

function Bezier.Quadratic(startPoint : any, controlPoint : any, endPoint : any, alphaValue : number) : any
	return Bezier.Evaluate({startPoint, controlPoint, endPoint}, alphaValue)
end

--[=[
	@param startPoint any -- Start point
	@param firstControlPoint any -- First handle point
	@param secondControlPoint any -- Second handle point
	@param endPoint any -- End point
	@param alphaValue number -- Position on curve from 0 to 1
	@return any

	Evaluates a cubic Bezier curve (4 points) at t.
]=]

function Bezier.Cubic(startPoint : any, firstControlPoint : any, secondControlPoint : any, endPoint : any, alphaValue : number) : any
	return Bezier.Evaluate({startPoint, firstControlPoint, secondControlPoint, endPoint}, alphaValue)
end

--[=[
	@param controlPoints {any} -- Curve control points, minimum of 2
	@param alphaValue number -- Position on curve from 0 to 1
	@return any

	Gets a tangent direction vector/value at t.

	For Vector2 and Vector3 points, this returns a unit direction when possible.
	For other supported types, this returns the packed derivative in that same type.
]=]

function Bezier.Tangent(controlPoints : {any}, alphaValue : number) : any
	local UnpackedControlPoints, ValueType = UnpackControlPoints(controlPoints)
	local DerivativeControlPoints = {}
	local CurveDegree = #UnpackedControlPoints - 1

	for controlPointIndex = 1, CurveDegree do
		local NextControlPointComponents = UnpackedControlPoints[controlPointIndex + 1]
		local CurrentControlPointComponents = UnpackedControlPoints[controlPointIndex]
		local DerivativeComponents = table.create(#CurrentControlPointComponents) :: {number}

		for componentIndex = 1, #CurrentControlPointComponents do
			DerivativeComponents[componentIndex] = (NextControlPointComponents[componentIndex] - CurrentControlPointComponents[componentIndex]) * CurveDegree
		end

		DerivativeControlPoints[controlPointIndex] = DerivativeComponents
	end

	local ClampedAlphaValue = math.clamp(alphaValue, 0, 1)
	local TangentComponents = EvaluateUnpackedControlPoints(DerivativeControlPoints, ClampedAlphaValue)
	local NormalizedTangentComponents = NormalizeVectorComponentsIfNeeded(TangentComponents, ValueType)

	return PackValueFromComponents(NormalizedTangentComponents, ValueType)
end

--[=[
	@param controlPoints {any} -- Curve control points, minimum of 2
	@param alphaValue number -- Position on curve from 0 to 1
	@return {any}, {any} -- Left and right control point arrays

	Splits a Bezier curve into left and right curves at t.
]=]

function Bezier.Split(controlPoints : {any}, alphaValue : number) : ({any}, {any})
	local UnpackedControlPoints, ValueType = UnpackControlPoints(controlPoints)
	local ClampedAlphaValue = math.clamp(alphaValue, 0, 1)
	local WorkingControlPoints = table.clone(UnpackedControlPoints)
	local LeftControlPoints = {WorkingControlPoints[1]}
	local RightControlPoints = {WorkingControlPoints[#WorkingControlPoints]}

	for currentRowSize = #WorkingControlPoints, 2, -1 do
		for pointIndex = 1, currentRowSize - 1 do
			WorkingControlPoints[pointIndex] = LerpComponentValues(WorkingControlPoints[pointIndex], WorkingControlPoints[pointIndex + 1], ClampedAlphaValue)
		end

		table.insert(LeftControlPoints, WorkingControlPoints[1])
		table.insert(RightControlPoints, 1, WorkingControlPoints[currentRowSize - 1])
	end

	local LeftPackedControlPoints = table.create(#LeftControlPoints)
	local RightPackedControlPoints = table.create(#RightControlPoints)

	for controlPointIndex = 1, #LeftControlPoints do
		LeftPackedControlPoints[controlPointIndex] = PackValueFromComponents(LeftControlPoints[controlPointIndex], ValueType)
	end

	for controlPointIndex = 1, #RightControlPoints do
		RightPackedControlPoints[controlPointIndex] = PackValueFromComponents(RightControlPoints[controlPointIndex], ValueType)
	end

	return LeftPackedControlPoints, RightPackedControlPoints
end

--[=[
	@param controlPoints {any} -- Curve control points, minimum of 2
	@param segmentCount number -- Number of line segments to generate, minimum 1
	@return {any}

	Samples a Bezier curve into evenly spaced t-steps.
]=]

function Bezier.Sample(controlPoints : {any}, segmentCount : number) : {any}
	if #controlPoints < 2 then
		error("Bezier requires at least 2 control points")
	end

	if segmentCount < 1 then
		error("SegmentCount must be at least 1")
	end

	local RoundedSegmentCount = math.floor(segmentCount)
	local SampledPoints = table.create(RoundedSegmentCount + 1)

	for segmentIndex = 0, RoundedSegmentCount do
		SampledPoints[segmentIndex + 1] = Bezier.Evaluate(controlPoints, segmentIndex / RoundedSegmentCount)
	end

	return SampledPoints
end

--[=[
	@param controlPoints {any} -- Curve control points, minimum of 2
	@param segmentCount number -- Number of segments for approximation, minimum 1
	@return number

	Approximates curve length by sampling line segments.
]=]

function Bezier.ApproximateLength(controlPoints : {any}, segmentCount : number) : number
	local SampledPoints = Bezier.Sample(controlPoints, segmentCount)
	local TotalLength = 0

	for sampleIndex = 2, #SampledPoints do
		local CurrentSample = SampledPoints[sampleIndex]
		local PreviousSample = SampledPoints[sampleIndex - 1]
		local SampleType = typeof(CurrentSample)
		local CurrentSampleComponents = ValuePacker.UnpackValue(CurrentSample, SampleType)
		local PreviousSampleComponents = ValuePacker.UnpackValue(PreviousSample, SampleType)
		local DistanceSquared = 0

		for componentIndex = 1, #CurrentSampleComponents do
			local Delta = CurrentSampleComponents[componentIndex] - PreviousSampleComponents[componentIndex]
			DistanceSquared += Delta * Delta
		end

		TotalLength += math.sqrt(DistanceSquared)
	end

	return TotalLength
end

return Bezier
