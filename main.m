% Nadir pointing of a Mercury orbiter with three reaction wheels:
%   1. the turn from rest to nadir pointing with a PD controller
%   2. how long the wheels can hold it while sunlight pushes on the solar array
%
% Run this file in MATLAB or GNU Octave. It prints the tables, draws the
% plots and writes the numbers to results/.

clear; clc; close all
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'));
out = fullfile(root, 'results');
if ~exist(out, 'dir'), mkdir(out); end
fid = fopen(fullfile(out, 'summary.txt'), 'w');
say = @(varargin) [fprintf(varargin{:}), fprintf(fid, varargin{:})];

arcsec = pi/180/3600;
rpm    = pi/30;
c      = orbiter_case('sun');
say('orbit period %.1f min, nadir turns at %.1f arcsec/s, %.1f min of each orbit in shadow\n', ...
    2*pi/c.n/60, c.n/arcsec, 2*asin(c.R/c.radius)/c.n/60);

%% 1. The turn to nadir pointing
pd   = closed_loop(400, 0.1, c);
c_ff = c;  c_ff.feedforward = true;
ff   = closed_loop(400, 0.1, c_ff);

say('\nTURN TO NADIR, tolerance 4 arcsec on every axis\n');
say('%-28s %12s %12s %14s %12s %18s\n', 'controller', 'within', 'peak error', 'largest wheel', ...
    'motor power', 'error after 400 s');
say('%-28s %12s %12s %14s %12s %18s\n', '', '[s]', '[arcsec]', 'torque [Nm]', '[W]', 'roll/pitch/yaw');
cases = {'PD', pd; 'PD with feed-forward', ff};
for i = 1:2
    r = cases{i, 2};
    e = max(abs(r.theta), [], 2) / arcsec;
    say('%-28s %12.0f %12.0f %14.3f %12.1f %6.2f %5.2f %5.2f\n', cases{i, 1}, ...
        r.t(find(e > 4, 1, 'last')), max(e), max(abs(r.torque(:))), max(r.power(:)), r.theta(end, :)/arcsec);
end
h0 = c.Iw * (c.M * c.speed0);
say('gyroscopic torque of the wheels %.1e Nm: with PD alone roll and yaw settle up to %.1f arcsec off\n', ...
    c.n * hypot(h0(1), h0(3)), c.n * hypot(h0(1), h0(3)) / c.Kp / arcsec);

%% 2. Momentum build-up
b    = orbiter_case('body');
sun  = momentum_budget(20*3600, 1, c);
body = momentum_budget(14*86400, 1, b);

say('\nWHEEL SPEEDS WHILE POINTING TO NADIR, limit 4000 rpm\n');
say('%-34s %16s %16s %24s\n', 'solar array', 'mean torque', 'largest torque', 'first wheel at the limit');
label = {'fixed to the Sun line (-120 deg)', sun; 'fixed to the body (-100 deg)', body};
for i = 1:2
    r = label{i, 2};
    [~, wheel] = max(abs(r.speed(r.t == r.saturation, :)));
    orbits = floor(r.t(end)*c.n/(2*pi)) * 2*pi/c.n;                % whole orbits for the mean
    say('%-34s %13.2e Nm %13.2e Nm   wheel %d after %.1f h (%.0f orbits)\n', label{i, 1}, ...
        mean(r.torque(r.t < orbits)), max(abs(r.torque)), wheel, r.saturation/3600, r.saturation*c.n/(2*pi));
end
fclose(fid);

%% Files for the figures and animations
head = 't_s,roll_arcsec,pitch_arcsec,yaw_arcsec,w1_rpm,w2_rpm,w3_rpm,T1_Nm,T2_Nm,T3_Nm,P1_W,P2_W,P3_W';
row  = @(r) [r.t(1:5:end), r.theta(1:5:end, :)/arcsec, r.speed(1:5:end, :)/rpm, r.torque(1:5:end, :), r.power(1:5:end, :)];
write_csv(fullfile(out, 'turn_pd.csv'), head, row(pd));
write_csv(fullfile(out, 'turn_feedforward.csv'), head, row(ff));
head = 't_s,torque_Nm,lit,w1_rpm,w2_rpm,w3_rpm,hx_Nms,hy_Nms,hz_Nms';
row  = @(r, k) [r.t(k), r.torque(k), r.lit(k), r.speed(k, :)/rpm, r.h(k, :)];
write_csv(fullfile(out, 'wheels_array_to_sun.csv'), head, row(sun, 1:60:numel(sun.t)));
write_csv(fullfile(out, 'wheels_array_to_body.csv'), head, row(body, 1:300:numel(body.t)));

%% Plots
figure('Name', 'Turn to nadir');
subplot(2, 1, 1); plot(pd.t, pd.theta/arcsec); hold on; grid on
plot([0 300], [4 4], 'k--', [0 300], [-4 -4], 'k--'); xlim([0 300]); ylim([-20 60])
ylabel('error [arcsec]'); legend('roll', 'pitch', 'yaw'); title('Attitude error with the PD controller')
subplot(2, 1, 2); plot(pd.t, pd.torque); grid on; xlim([0 300])
xlabel('time [s]'); ylabel('wheel torque [Nm]'); legend('wheel 1', 'wheel 2', 'wheel 3')

figure('Name', 'Wheel speeds');
subplot(2, 1, 1); plot(sun.t/3600, sun.speed/rpm); hold on; grid on
plot([0 20], [4000 4000], 'k--', [0 20], [-4000 -4000], 'k--')
xlabel('time [h]'); ylabel('speed [rpm]'); title('Array fixed to the Sun line')
legend('wheel 1', 'wheel 2', 'wheel 3', 'Location', 'southwest')
subplot(2, 1, 2); k = 1:300:numel(body.t); plot(body.t(k)/86400, body.speed(k, :)/rpm); hold on; grid on
plot([0 14], [4000 4000], 'k--', [0 14], [-4000 -4000], 'k--')
xlabel('time [days]'); ylabel('speed [rpm]'); title('Array fixed to the body')
