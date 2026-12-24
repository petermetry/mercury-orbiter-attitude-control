function run = closed_loop(duration, step, c, keep)
%CLOSED_LOOP  Simulate spacecraft, three wheels and PD controller with a fixed-step RK4.
%
% State: attitude error theta (small angles, body relative to the nadir frame),
% angular rate omega and wheel speeds. keep: store every keep-th step.
% Stops early if a wheel reaches its maximum speed (run.saturation, in s).

if nargin < 4, keep = 1; end
steps = round(duration / step);
rows  = floor(steps / keep) + 1;
run.t = zeros(rows, 1);   run.theta = zeros(rows, 3);   run.speed = zeros(rows, 3);
run.torque = zeros(rows, 3);   run.power = zeros(rows, 3);   run.omega = zeros(rows, 3);
run.saturation = NaN;

y = [c.theta0; c.omega0; c.speed0];
allocation = inv(c.M);
row = 0;
for k = 0:steps
    t = k * step;
    [k1, T, power] = rates(t, y, c, allocation);
    if mod(k, keep) == 0
        row = row + 1;
        run.t(row) = t;
        run.theta(row, :) = y(1:3)';   run.omega(row, :) = y(4:6)';   run.speed(row, :) = y(7:9)';
        run.torque(row, :) = T';   run.power(row, :) = power';
    end
    if max(abs(y(7:9))) >= c.max_speed
        run.saturation = t;
        break
    end
    k2 = rates(t + step/2, y + step/2*k1, c, allocation);
    k3 = rates(t + step/2, y + step/2*k2, c, allocation);
    k4 = rates(t + step,   y + step*k3,   c, allocation);
    y  = y + step/6 * (k1 + 2*k2 + 2*k3 + k4);
end

for name = {'t', 'theta', 'omega', 'speed', 'torque', 'power'}
    run.(name{1}) = run.(name{1})(1:row, :);
end
end


function [d, T, power] = rates(t, y, c, allocation)
theta = y(1:3);   omega = y(4:6);   speed = y(7:9);
target = [0; -c.n; 0];
h    = c.Iw * (c.M * speed);                             % momentum of the wheels
gyro = cross3(omega, h);                                 % omega x (I omega) = 0 for equal inertias

command = -c.Kp*theta - c.Kd*(omega - target);
if c.feedforward, command = command + gyro; end
[T, power] = limit_torques(allocation * command, speed, c);

d = [omega - target + cross3(theta, target); ...
     (c.M*T - gyro + [0; panel_torque(c.n*t, c); 0]) / c.I; ...
     -T / c.Iw];
end


function w = cross3(u, v)
w = [u(2)*v(3) - u(3)*v(2); u(3)*v(1) - u(1)*v(3); u(1)*v(2) - u(2)*v(1)];
end
