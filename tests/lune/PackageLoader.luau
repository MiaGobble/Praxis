-- Loads Praxis packages from source the way Roblox would: every file becomes a
-- ModuleScript under ReplicatedStorage.Packages, so `script` and string requires
-- (`@pkg/`, `@self/`, `./`) both resolve. Specs require packages through
-- PackageLoader:Require, as `require("@pkg/Signal")`.

local PackageLoader = {}
PackageLoader.__index = PackageLoader

-- Types
export type PackageLoader = typeof(setmetatable({} :: {
	_Directory : string,
	_Globals : {[string] : any},
	_Results : {[any] : any},
	_IsLoading : {[any] : true},
	_FileInstances : {[string] : Instance},
	_InstanceFiles : {[Instance] : string},
}, PackageLoader))

-- Constants
const NIL_RESULT = newproxy()

-- Imports
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local function ToFile(path : string) : string
	if fs.isFile(`{path}.luau`) then
		return `{path}.luau`
	end

	if fs.isFile(`{path}/init.luau`) then
		return `{path}/init.luau`
	end

	error(`Cannot resolve require of '{path}'`, 3)
end

local function DirectoryOf(file : string) : string
	return file:match("^(.*)/[^/]+$") :: string
end

local function MirrorDirectory(self : PackageLoader, directory : string, parent : Instance)
	for _, entry in fs.readDir(directory) do
		local Path = `{directory}/{entry}`

		if fs.isDir(Path) then
			local IsModule = fs.isFile(`{Path}/init.luau`)
			local Node = roblox.Instance.new(if IsModule then "ModuleScript" else "Folder")
			Node.Name = entry
			Node.Parent = parent

			if IsModule then
				self._FileInstances[`{Path}/init.luau`] = Node
				self._InstanceFiles[Node] = `{Path}/init.luau`
			end

			MirrorDirectory(self, Path, Node)
		elseif entry:sub(-5) == ".luau" and entry ~= "init.luau" then
			local Node = roblox.Instance.new("ModuleScript")
			Node.Name = entry:sub(1, -6)
			Node.Parent = parent

			self._FileInstances[Path] = Node
			self._InstanceFiles[Node] = Path
		end
	end
end

local function ResolveString(self : PackageLoader, target : string, fromFile : string?) : string
	local PackageName = target:match("^@pkg/(.+)$")

	if PackageName then
		return ToFile(`{self._Directory}/{PackageName}`)
	end

	if not fromFile then
		error(`Only '@pkg/' requires resolve outside a package, got '{target}'`, 3)
	end

	local SelfPath = target:match("^@self/(.+)$")

	if SelfPath then
		return ToFile(`{DirectoryOf(fromFile)}/{SelfPath}`)
	end

	local SiblingPath = target:match("^%./(.+)$")

	if SiblingPath then
		local Base = DirectoryOf(fromFile)

		-- From an init file, `./` means the folder's siblings
		if fromFile:sub(-10) == "/init.luau" then
			Base = DirectoryOf(Base)
		end

		return ToFile(`{Base}/{SiblingPath}`)
	end

	error(`Unsupported require '{target}' in {fromFile}`, 3)
end

local function Run(self : PackageLoader, key : any, source : string, debugName : string, script : Instance, fromFile : string?) : any
	local Cached = self._Results[key]

	if Cached ~= nil then
		return if Cached == NIL_RESULT then nil else Cached
	end

	if self._IsLoading[key] then
		error(`Cyclic require of {debugName}`, 3)
	end

	self._IsLoading[key] = true

	local Globals = table.clone(self._Globals)
	Globals.script = script
	Globals.require = function(target : any) : any
		return self:Require(target, fromFile)
	end

	local IsLoaded, Result = pcall(luau.load(source, {
		debugName = debugName,
		environment = Globals,
	}))

	self._IsLoading[key] = nil

	if not IsLoaded then
		error(Result, 0)
	end

	self._Results[key] = if Result == nil then NIL_RESULT else Result

	return Result
end

function PackageLoader.new(directory : string, globals : {[string] : any}) : PackageLoader
	local self = setmetatable({}, PackageLoader)

	self._Directory = directory
	self._Globals = globals
	self._Results = {}
	self._IsLoading = {}
	self._FileInstances = {}
	self._InstanceFiles = {}

	local Root = roblox.Instance.new("Folder")
	Root.Name = "Packages"
	Root.Parent = globals.game:GetService("ReplicatedStorage")

	MirrorDirectory(self, directory, Root)

	return self
end

function PackageLoader.RequireFile(self : PackageLoader, file : string) : any
	return Run(self, file, fs.readFile(file), file, self._FileInstances[file], file)
end

function PackageLoader.Require(self : PackageLoader, target : any, fromFile : string?) : any
	if typeof(target) == "string" then
		return self:RequireFile(ResolveString(self, target, fromFile))
	end

	if typeof(target) ~= "Instance" or not target:IsA("ModuleScript") then
		error(`Attempted to require {target}, which is not a ModuleScript`, 2)
	end

	local File = self._InstanceFiles[target]

	if File then
		return self:RequireFile(File)
	end

	return Run(self, target, target.Source, target:GetFullName(), target, nil)
end

return PackageLoader
