--!strict
-- Shows the owner's name and portrait on a base's sign, or "Unclaimed" with the carved coral.
local BaseService = require(script.Parent.BaseService)

local BaseSign = {}

function BaseSign.start()
	for _, base in BaseService.getBases() do
		local sign = base.model:FindFirstChild("Sign") :: Instance
		local gui = (sign:FindFirstChild("SignFace") :: Instance):FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
		local title = gui:FindFirstChild("OwnerName") :: TextLabel
		local portrait = gui:FindFirstChild("Portrait") :: ImageLabel
		local initial = portrait:FindFirstChild("Initial") :: TextLabel
		local emblem = {}
		for _, name in { "CoralEmblem", "CoralEmblemFar" } do
			table.insert(emblem, sign:FindFirstChild(name))
		end

		local function show(owner: Player?)
			title.Text = if owner then owner.DisplayName else "Unclaimed"
			portrait.Visible = owner ~= nil
			-- Studio test players have negative IDs and no portrait, so they show an initial.
			local real = owner ~= nil and owner.UserId > 0
			portrait.Image = if owner and real then `rbxthumb://type=AvatarHeadShot&id={owner.UserId}&w=150&h=150` else ""
			initial.Text = if owner and not real then string.upper(string.sub(owner.DisplayName, 1, 1)) .. string.match(owner.DisplayName, "%d*$") :: string else ""
			-- Moved out rather than faded: ReefDetail controls the transparency on each client.
			for _, piece in emblem do
				piece.Parent = if owner then nil else sign
			end
		end

		BaseService.onClaimed(function(changed)
			if changed == base then
				show(base.owner)
			end
		end)
		BaseService.onReleased(function(changed)
			if changed == base then
				show(base.owner)
			end
		end)
	end
end

return BaseSign
