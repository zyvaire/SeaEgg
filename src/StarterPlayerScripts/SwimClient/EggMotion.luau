--!strict
-- Times in seconds. Positions are relative to the UpperTorso, with +Y toward the head.
local M = {}
function M.ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end
function M.duration(distance: number, height: number): number
	return math.clamp(0.215 + distance*0.009 + (height-2.1)*0.026, 0.22, 0.42)
end
function M.grip(height: number, phase: number, effort: number, lean: number, climb: number): CFrame
	local weight = (height-2.1)/1.9
	local breath = math.sin(phase*0.5) * (0.028 + effort*0.019)
	return CFrame.new(lean*0.105, 2.23+weight*0.52+breath, -1.29-weight*0.47+climb*0.075)
		* CFrame.Angles(-0.18+breath*0.42, lean*0.05, -lean*0.095)
end
-- Interpolate centres, not pivots. The returned pivot never sinks below the lower endpoint.
function M.arc(start: CFrame, goal: CFrame, t: number, rise: number): CFrame
	local u = M.ease(t)
	return start:Lerp(goal, u) + Vector3.yAxis*(16*rise*u*u*(1-u)*(1-u))
end
return M
