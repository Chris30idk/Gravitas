-- Query only the same static collision candidates as movement. Characters are
-- deliberately non-solid to one another; decorations must not block captures.
local World = require(game.ReplicatedStorage.Shared.Movement.World)
local TagGeometry = {}

function TagGeometry.clear(params, from, to)
	local delta = to - from
	if delta.Magnitude == 0 then return true end
	return World.ray(params, from, delta) == nil
end

return TagGeometry
