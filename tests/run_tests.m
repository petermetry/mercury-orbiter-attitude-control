function run_tests(option)
%RUN_TESTS  Checks of the torque model, the closed loop and the momentum budget.
%
% run_tests          a few seconds in MATLAB, about a minute in GNU Octave
% run_tests('long')  also flies the closed loop until a wheel saturates

root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'src'));

torque_formula();
momentum_is_conserved();
turn_to_nadir();
budget_against_closed_loop();
if nargin > 0 && strcmp(option, 'long'), saturation(); end
fprintf('all tests passed\n');
end


function torque_formula()
% Panel torque against arm*P*A*(1 + Cs)*sin(psi)*|sin(psi)|, worked out by hand.
c   = orbiter_case('body');
phi = linspace(0, 2*pi, 721);
[torque, lit, psi] = panel_torque(phi, c);
hand  = -c.arm * c.pressure * c.area * (1 + c.Cs) * sin(psi) .* abs(sin(psi)) .* lit;
worst = max(abs(torque - hand)) / max(abs(hand));
share = mean(~lit(1:end-1));
check(worst < 1e-12, 'panel torque against the closed form: %.1e', worst);
check(abs(share - asin(c.R/c.radius)/pi) < 2e-3, 'share of the orbit in shadow: %.3f', share);
end


function momentum_is_conserved()
% Without sunlight the total angular momentum stays constant in space.
c = orbiter_case('sun');
c.sunlight = false;
c.theta0   = [0; 0; 0];
c.omega0   = [2e-4; -3e-4; 1e-4];
r = closed_loop(300, 0.05, c, 20);
H = c.I * r.omega + c.Iw * (c.M * r.speed')';            % in body axes, so compare the length
L = sqrt(sum(H.^2, 2));
check(max(abs(L/L(1) - 1)) < 1e-9, 'angular momentum without sunlight: drift %.1e', max(abs(L/L(1) - 1)));
end


function turn_to_nadir()
% Both array options settle within 4 arcsec in 5 minutes, inside the limits of the wheels.
for panel = {'sun', 'body'}
    c = orbiter_case(panel{1});
    r = closed_loop(320, 0.1, c);
    e = max(abs(r.theta), [], 2) * 180/pi*3600;
    settled = r.t(find(e > 4, 1, 'last'));
    check(settled < 300 && max(abs(r.torque(:))) <= c.max_torque + 1e-9 && max(r.power(:)) <= c.max_power + 1e-6, ...
        'turn to nadir, array fixed to the %s: %.0f s, %.3f Nm, %.1f W', panel{1}, settled, ...
        max(abs(r.torque(:))), max(r.power(:)));
end
end


function budget_against_closed_loop()
% The momentum budget gives the wheel speeds of the full simulation. It takes the
% first turn as instantaneous, which costs a few rpm.
c = orbiter_case('sun');
r = closed_loop(7200, 0.25, c, 4);
b = momentum_budget(7200, 1, c);
k = r.t > 600;
worst = max(max(abs(r.speed(k, :) - b.speed(k, :)))) * 30/pi;
check(worst < 10, 'momentum budget against the closed loop over 2 h: %.2f rpm', worst);
end


function saturation()
c = orbiter_case('sun');
r = closed_loop(20*3600, 0.25, c, 400);
b = momentum_budget(20*3600, 1, c);
check(abs(r.saturation - b.saturation) < 30, 'saturation: closed loop %.0f s, momentum budget %.0f s', ...
    r.saturation, b.saturation);
end


function check(ok, varargin)
text = sprintf(varargin{:});
if ~ok, error('run_tests:failed', 'FAILED  %s', text); end
fprintf('ok  %s\n', text);
end
