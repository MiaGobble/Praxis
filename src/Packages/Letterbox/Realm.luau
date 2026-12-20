local Realm = {}

-- Services
const RunService = game:GetService("RunService")

-- Constants extended
const IS_SERVER = RunService:IsServer()

function Realm.ExpectServer(member : string)
	if IS_SERVER then
		return
	end

	error(`[Letterbox] : '{member}' can only be called on the server`, 3)
end

function Realm.ExpectClient(member : string)
	if not IS_SERVER then
		return
	end

	error(`[Letterbox] : '{member}' can only be called on the client`, 3)
end

return Realm
