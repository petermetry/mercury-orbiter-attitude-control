function c = orbiter_case(panel)
%ORBITER_CASE  Constants, gains and starting conditions. SI units.
%
% panel = 'sun':  the array keeps an angle of -120 deg to the Sun line
% panel = 'body': the array is fixed to the spacecraft, -100 deg from its x axis
%
% Mercury is at the origin and does not rotate, the Sun is on the +X axis and
% the circular polar orbit lies in the X-Y plane, run counterclockwise from
% the +X axis. Body axes: z to the centre of Mercury, x along the track,
% y opposite to the orbit normal. Nadir pointing is a rotation at -n about y.

if nargin < 1, panel = 'sun'; end
rpm = pi/30;

c.R      = 2440e3;                      % radius of Mercury, m
c.radius = 3430e3;                      % radius of the orbit, m
c.n      = sqrt(22032e9 / c.radius^3);  % orbital rate, rad/s

% Solar array
c.pressure = 1371 / 299792458 / 0.41^2; % solar radiation pressure at 0.41 AU, N/m^2
c.area     = 8;                         % m^2
c.Cs       = 0.3;                       % specular reflection coefficient
c.arm      = 2;                         % body origin to centre of pressure, m
c.panel    = panel;
c.sunlight = true;                      % false switches the sunlight off

% Spacecraft and wheels. The columns of M are the spin axes in body axes.
c.I  = 6500;                            % kg m^2, the same about every axis
c.M  = [-1/2, 1/2, 1/2; -1/2, -1/2, 1/2; sqrt(2)/2 * [1, 1, 1]];
c.Iw = 0.054;                           % kg m^2
c.max_speed  = 4000 * rpm;              % rad/s
c.max_torque = 0.511;                   % Nm
c.max_power  = 29;                      % W, drawn by one motor
c.KM = 0.118;                           % Nm/A
c.KW = 0.008 / rpm;                     % V per rad/s
c.Rw = 1.2;                             % ohm

% Controller
c.Kp = 500;                             % Nm/rad
c.Kd = 1e4;                             % Nm s/rad
c.feedforward = false;                  % true: cancel the gyroscopic torque of the wheels

% At t = 0 the spacecraft is at rest, 0.1 deg behind the nadir direction
c.theta0 = [0; 0.1; 0] * pi/180;
c.omega0 = [0; 0; 0];
c.speed0 = [1751; -121; -1000] * rpm;
end
