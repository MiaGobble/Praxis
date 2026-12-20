--[=[
	Utilities for hooking up Seam to UI Labs for UI stories.

	@class SeamStoryUtils
]=]

local SeamStoryUtils = {}

-- Types
type BaseState<T> = {
	Value : T,
}

type ValueInstance<T> = {
	Changed : RBXScriptSignal,
} & BaseState<T>

type SpringInstance<T> = {
	Velocity : T,
	Target : T,
} & BaseState<T>

type TweenInstance<T> = {
	Target : T,
} & BaseState<T>

type RenderedInstance<T> = {} & BaseState<T>
type ComputedInstance<T> = {} & BaseState<T>
type ForPairsInstance<T> = {} & BaseState<T>

type ScopeInstance = {
	New : (self : ScopeInstance, class : string | Instance | {[string] : any?}, properties : {[any] : any}, from : any?) -> Instance,
	Rendered : (self : ScopeInstance, callback : (number) -> any?) -> RenderedInstance<any>,
	Value : (self : ScopeInstance, initialValue : any) -> ValueInstance<any>,
	Spring : (self : ScopeInstance, value : BaseState<any> | any, speed : number, dampening : number) -> SpringInstance<any>,
	Tween : (self : ScopeInstance, value : BaseState<any> | any, tweenInformation : TweenInfo) -> TweenInstance<any>,
	Computed : (self : ScopeInstance, callback : ((value : ValueInstance<any>) -> any) -> any?) -> ComputedInstance<any>,
	ForPairs : (self : ScopeInstance, trackedValue : ValueInstance<any>, callback : ((value : ValueInstance<any>) -> any) -> any?) -> ForPairsInstance<any>,
	OnChanged : (self : ScopeInstance, object : any, callback : (propertyChanged : string, newValue : any) -> nil) -> RBXScriptConnection,
	OnAttributeChanged : (self : ScopeInstance, attributeName : string) -> (...any) -> RBXScriptConnection,
	OnEvent : (self : ScopeInstance, eventName : string) -> (...any) -> RBXScriptConnection,
	OnAttached : (self : ScopeInstance, object : any, callback : (attachedInstance : Instance) -> nil) -> RBXScriptConnection,

	InnerScope : (self : ScopeInstance, scopedObjects : {[string] : any}?) -> ScopeInstance,
	AddObject : <T>(self : ScopeInstance, object : T) -> T,
	RemoveObject : (self : ScopeInstance, object : any) -> (),
	Destroy : (self : ScopeInstance) -> (),
}

--[=[
	Returns reactive Seam value states based on the generic controls of a UI labs story.

	@param scope Scope -- The Seam scope
	@param props {[any] : any} -- The `props` table passed into the generic story
	@return {[string] : ValueInstance<any>} -- The dictionary of controls mapped to value states
]=]

function SeamStoryUtils.GetValuesFromControls(scope : ScopeInstance, props : {[any] : any}) : {[string] : ValueInstance<any>}
	if not scope then
		error("Scope required to get values from controls")
	end

	local Values : {[string] : ValueInstance<any>} = {}

	for index, controlValue in props.controls do
		Values[index] = scope:Value(controlValue)
	end

	local Unsubscribe = props.subscribe(function(_, data)
		for index, info in data do
			if not Values[index] then
				continue
			end

			if info.__new ~= info.__old then
				Values[index].Value = info.__new
			end
		end
	end)

	scope:AddObject(Unsubscribe)

	return Values
end

--[=[
	Returns a function that cleans up the scope

	@param scope Scope -- The Seam scope
	@return () -> () -- The wrapped cleanup function
]=]

function SeamStoryUtils.WrappedScopeCleanup(scope : ScopeInstance) : () -> ()
	return function()
		scope:Destroy()
	end
end

return SeamStoryUtils
