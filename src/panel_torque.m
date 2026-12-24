function [torque, lit, psi] = panel_torque(phi, c)
%PANEL_TORQUE  Torque of sunlight on the array about the body y axis [Nm].
%
% phi: angle along the orbit from the Sun line [rad], scalar or row vector.
% psi: angle of the panel axis S from the Sun line.
%
% The force acts on the side that faces the Sun, so the normal N is the one of
% the two perpendiculars to S that points to the Sun. Both cases are planar.

if strcmp(c.panel, 'sun')
    psi = -120*pi/180 * ones(size(phi));
else
    psi = phi + pi/2 - 100*pi/180;                       % the x axis leads phi by 90 deg
end

S     = [cos(psi); sin(psi)];
N     = [-S(2, :); S(1, :)];
side  = 1 - 2*(N(1, :) < 0);
N     = N .* [side; side];
towards = N(1, :);                                       % cosine of the angle of incidence

F      = -c.pressure * c.area * [towards .* ((1 - c.Cs) + 2*c.Cs*towards .* N(1, :)); ...
                                 towards .* (2*c.Cs*towards .* N(2, :))];
lit    = ~(cos(phi) < 0 & abs(sin(phi)) * c.radius < c.R);
torque = -c.arm * (S(1, :) .* F(2, :) - S(2, :) .* F(1, :)) .* lit * c.sunlight;   % y = -orbit normal
end
