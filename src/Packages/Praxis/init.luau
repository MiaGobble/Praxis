-- Author: @iGottic (Mia Gobble)
-- See more info here: https://github.com/MiaGobble/Praxis

local Praxis = {}

-- Imports
Praxis.Bucket = require("@pkg/Bucket")
Praxis.Symbol = require("@pkg/Symbol")
Praxis.Typer = require("@pkg/Typer")
Praxis.TracebackUtils = require("@pkg/TracebackUtils")
Praxis.SeamStoryUtils = require("@pkg/SeamStoryUtils")
Praxis.ProgressionUtils = require("@pkg/ProgressionUtils")
Praxis.Initializer = require("@pkg/Initializer")
Praxis.Signal = require("@pkg/Signal")
Praxis.DialogueTree = require("@pkg/DialogueTree")
Praxis.TagUtils = require("@pkg/TagUtils")
Praxis.Bezier = require("@pkg/Bezier")
Praxis.ValuePacker = require("@pkg/ValuePacker")
Praxis.Oklab = require("@pkg/Oklab")
Praxis.EffectPlayer = require("@pkg/EffectPlayer")
Praxis.Child = require("@pkg/Child")
Praxis.Optional = require("@pkg/Optional")
Praxis.Badges = require("@pkg/Badges")
Praxis.SerDes = require("@pkg/SerDes")
Praxis.DataStore = require("@pkg/DataStore")
Praxis.Input = require("@pkg/Input")
Praxis.RateLimiter = require("@pkg/RateLimiter")
Praxis.Time = require("@pkg/Time")
Praxis.Binder = require("@pkg/Binder")
Praxis.Select = require("@pkg/Select")
Praxis.Replicator = require("@pkg/Replicator")
Praxis.Iter = require("@pkg/Iter")

return Praxis
