function [T, power] = limit_torques(T, speed, c)
%LIMIT_TORQUES  Scale the wheel torques to the torque and power limits.
%
% T: torques of the wheels on the spacecraft [Nm]; the motors feel -T.
% speed: wheel speeds [rad/s].   power: electrical power of each motor [W].
%
% One common factor for all wheels keeps the direction of the total torque.
% Motor: i = torque/KM, power = (KW*speed + R*i)*i. The limit applies to power
% drawn; a wheel that is being slowed down feeds power back.

current = -T / c.KM;
emf     = c.KW * speed .* sign(current);                 % positive: works against the current
largest = (-emf + sqrt(emf.^2 + 4*c.Rw*c.max_power)) / (2*c.Rw);
largest = min(largest, c.max_torque / c.KM);
factor  = min([1; largest ./ max(abs(current), eps)]);

T       = factor * T;
current = factor * current;
power   = (c.KW * speed + c.Rw * current) .* current;
end
