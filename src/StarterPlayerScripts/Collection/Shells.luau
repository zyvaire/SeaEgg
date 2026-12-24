--!strict
-- What the server last said about this player's Shells, and what that means right now. Display only: the counts between
-- messages are worked out from the same rate and clock the server uses, and never sent back.
type Earner = { rate: number, banked: number, since: number }
export type Source = { id: string, amount: number, kept: number }
export type Receipt = { balance: number, reason: string, at: number, from: { Source } }

local Shells = {}
Shells.balance = 0
Shells.rate = 0

local earners: { [string]: Earner } = {}

function Shells.update(kind: string, detail: any)
	Shells.balance = detail.balance
	if kind == "Income" then
		Shells.rate = detail.rate
		earners = detail.earners
	elseif kind == "Collect" then
		for _, source in detail.from :: { Source } do
			local earner = earners[source.id]
			if earner then
				earner.banked, earner.since = source.kept, detail.at
			end
		end
	end
end

-- Uncollected Shells of one of this player's creatures. nil for anyone else's: the server does not share those.
function Shells.earned(id: string): number?
	local earner = earners[id]
	return if earner then earner.banked + earner.rate * math.max(0, workspace:GetServerTimeNow() - earner.since) else nil
end

-- Everything waiting in the reef.
function Shells.waiting(): number
	local now, total = workspace:GetServerTimeNow(), 0
	for _, earner in earners do
		total += earner.banked + earner.rate * math.max(0, now - earner.since)
	end
	return total
end

function Shells.rateOf(id: string): number
	local earner = earners[id]
	return if earner then earner.rate else 0
end

return Shells
