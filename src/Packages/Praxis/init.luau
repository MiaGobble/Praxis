-- Author: @iGottic (Mia Gobble)
-- See more info here: https://github.com/MiaGobble/Praxis

local Praxis = {}

-- Imports
local Bucket = require("@pkg/Bucket")
local Symbol = require("@pkg/Symbol")
local Typer = require("@pkg/Typer")
local TracebackUtils = require("@pkg/TracebackUtils")
local SeamStoryUtils = require("@pkg/SeamStoryUtils")
local ProgressionUtils = require("@pkg/ProgressionUtils")
local Initializer = require("@pkg/Initializer")
local Signal = require("@pkg/Signal")
local DialogueTree = require("@pkg/DialogueTree")
local TagUtils = require("@pkg/TagUtils")
local Bezier = require("@pkg/Bezier")
local ValuePacker = require("@pkg/ValuePacker")
local Oklab = require("@pkg/Oklab")
local EffectPlayer = require("@pkg/EffectPlayer")
local Child = require("@pkg/Child")
local Optional = require("@pkg/Optional")
local Badges = require("@pkg/Badges")
local SerDes = require("@pkg/SerDes")
local DataStore = require("@pkg/DataStore")
local Input = require("@pkg/Input")
local RateLimiter = require("@pkg/RateLimiter")
local Time = require("@pkg/Time")
local Binder = require("@pkg/Binder")
local Select = require("@pkg/Select")
local Replicator = require("@pkg/Replicator")
local Iter = require("@pkg/Iter")
local Letterbox = require("@pkg/Letterbox")

Praxis.Bucket = Bucket
Praxis.Symbol = Symbol
Praxis.Typer = Typer
Praxis.TracebackUtils = TracebackUtils
Praxis.SeamStoryUtils = SeamStoryUtils
Praxis.ProgressionUtils = ProgressionUtils
Praxis.Initializer = Initializer
Praxis.Signal = Signal
Praxis.DialogueTree = DialogueTree
Praxis.TagUtils = TagUtils
Praxis.Bezier = Bezier
Praxis.ValuePacker = ValuePacker
Praxis.Oklab = Oklab
Praxis.EffectPlayer = EffectPlayer
Praxis.Child = Child
Praxis.Optional = Optional
Praxis.Badges = Badges
Praxis.SerDes = SerDes
Praxis.DataStore = DataStore
Praxis.Input = Input
Praxis.RateLimiter = RateLimiter
Praxis.Time = Time
Praxis.Binder = Binder
Praxis.Select = Select
Praxis.Replicator = Replicator
Praxis.Iter = Iter
Praxis.Letterbox = Letterbox

return Praxis
