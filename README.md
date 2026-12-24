# Nadir pointing of a Mercury orbiter with reaction wheels

A spacecraft on a circular polar orbit around Mercury has to keep one side towards the planet. Three reaction wheels turn it and hold it there. Sunlight, six times stronger than at Earth, pushes on the solar array, and the wheels have to take up the torque. This MATLAB simulation answers two questions: how fast does the spacecraft reach nadir pointing, and how long can the wheels hold it?

The numbers are modelled on ESA's Mercury Planetary Orbiter, part of BepiColombo.

![Seventeen hours of nadir pointing with two ways of mounting the solar array](figures/wheels.gif)

*Yellow arrow: torque of the sunlight on the array. Spacecraft not to scale.*

## Results

| solar array | mean torque of the sunlight | first wheel at 4000 rpm |
|---|---:|---:|
| fixed to the Sun line, at -120 degrees | 3.2 x 10⁻⁴ Nm | after 16.2 hours, 7 orbits |
| fixed to the spacecraft, at -100 degrees from its x axis | 1.6 x 10⁻⁵ Nm | after 12.3 days, 125 orbits |

With the array fixed to the Sun line the torque always has the same direction, and its momentum piles up in the wheels. With the array fixed to the spacecraft the torque changes direction twice per orbit. It would cancel completely, but the 36 minutes that each orbit spends in Mercury's shadow cut out more of one direction than of the other. What is left is a twentieth of the first case.

![Wheel speeds until the first wheel reaches its limit](figures/saturation.png)

The fast oscillation has nothing to do with sunlight. The wheels start with momentum in the plane of the orbit. That momentum keeps its direction in space while the spacecraft turns, so once per orbit it moves from wheel to wheel.

## The turn to nadir

![The first 140 seconds](figures/turn.gif)

The spacecraft starts at rest, 0.1 degrees behind. Nadir moves away at 152 arcsec per second, so the error first grows to 1195 arcsec while the wheels bring the spacecraft up to speed. Wheel 2 runs into both of its limits, first 0.511 Nm and then 29 W. After 126 s the error stays within the tolerance of 4 arcsec on every axis.

![Attitude error and motor power](figures/pointing.png)

With the PD controller alone, roll and yaw settle up to 2.6 arcsec off. The turning spacecraft carries the momentum of the wheels along, which takes a torque of 6.3 mNm. A PD controller can only produce it from an error. Feeding this torque forward from the measured wheel speeds removes the offset.

## Method

The panel feels the pressure P of the light on the side that faces the Sun, with normal n, area A and specular coefficient Cs:

```math
\mathbf F = -PA\,(\hat{\mathbf n}\cdot\hat{\mathbf X})\Big[(1-C_s)\,\hat{\mathbf X} + 2C_s\,(\hat{\mathbf n}\cdot\hat{\mathbf X})\,\hat{\mathbf n}\Big]
```

The torque about the orbit normal then has a simple form, where r is the arm to the centre of pressure and ψ the angle from the Sun line to the panel axis:

```math
T = r\,P\,A\,(1+C_s)\,\sin\psi\,|\sin\psi|
```

The closed loop is a rigid body with three wheels and the control law

```math
\boldsymbol\tau = -K_p\,\boldsymbol\theta - K_d\,(\boldsymbol\omega-\boldsymbol\omega_{\mathrm{ref}}) + \boldsymbol\omega\times\mathbf h_w
```

with Kp = 500 Nm/rad and Kd = 10 000 Nms/rad; the last term is the optional feed-forward. If a wheel reaches its torque or power limit, all three commands are scaled together, so the torque keeps its direction.

For the long runs the wheel speeds follow from the angular momentum alone. While the spacecraft points to nadir its own momentum is known, and the wheels hold the rest. The full simulation confirms it: with the array fixed to the Sun line it reaches the limit at 58 267 s, the momentum balance at 58 270 s.

## Run it

```matlab
main                         % tables, plots and results/
run('tests/run_tests.m')
addpath tests, run_tests('long')     % also flies the closed loop to saturation
```

It runs in MATLAB or GNU Octave, and GitHub runs the short tests in MATLAB at every push. In Octave the tests take under a minute and the long one about four. The figures and animations are drawn from `results/` in Python:

```bash
pip install -r graphics/requirements.txt
python graphics/figures.py
python graphics/animate.py          # needs ffmpeg
```

| file | purpose |
|---|---|
| `src/closed_loop.m` | spacecraft, wheels and controller, fixed-step RK4 |
| `src/momentum_budget.m` | wheel speeds over days from the angular momentum |
| `src/panel_torque.m` | torque of the sunlight, including the shadow |
| `src/limit_torques.m` | torque and power limits of the wheels |
| `src/orbiter_case.m` | constants, gains, starting conditions |

## Limits

The attitude error is treated as a small angle. The moment of inertia is the same about every axis, which also makes the gravity gradient zero. There is no sensor noise, delay or wheel friction, and the motor that turns the array is ignored. In flight, thrusters would unload the wheels before they reach the limit; here nothing does.
