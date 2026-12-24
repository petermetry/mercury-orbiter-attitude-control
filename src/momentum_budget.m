function run = momentum_budget(duration, step, c)
%MOMENTUM_BUDGET  Wheel speeds over days, from the angular momentum alone.
%
% While the spacecraft points to nadir, its attitude and rate are known, so the
% wheels must hold whatever is left of the total momentum:
%   - about y (orbit normal) it grows with the torque of the sunlight;
%   - the part in the orbit plane is constant in space, so in body axes it
%     turns once per orbit and moves from wheel to wheel.
% The turn from the initial attitude to nadir is taken as instantaneous.

t    = 0:step:duration;
phi  = c.n * t;
h0   = c.Iw * (c.M * c.speed0);                          % the body starts at rest
[torque, run.lit] = panel_torque(phi + c.n*step/2, c);   % mid-step values
total_y = h0(2) + [0, cumsum(torque(1:end-1)) * step];

h = [h0(1)*cos(phi) + h0(3)*sin(phi); ...
     total_y + c.I*c.n; ...                              % the body itself holds -I*n
     h0(3)*cos(phi) - h0(1)*sin(phi)];

run.t      = t';
run.speed  = (c.M \ h)' / c.Iw;
run.torque = torque';
run.h      = h';
run.lit    = run.lit';

first = find(max(abs(run.speed), [], 2) >= c.max_speed, 1);
if isempty(first)
    run.saturation = NaN;
else
    run.saturation = t(first);
end
end
