# NMES cable models

Tested with Gmsh 4.15.2 and GetDP 3.5.0. Commands below use `gmsh` and
`getdp` on the PATH; on macOS, `gmsh` may instead be
`/Applications/Gmsh.app/Contents/MacOS/gmsh`. Run from this folder.
Most results are overwritten by the next run. Convergence-history files
(`hist_*.dat`) are appended; move or remove them before a new run if you
want only that run's history.

## Section 2 — electric model

From this folder, run:

```sh
cd section2_electric
gmsh electrodynamic_formulation.geo -2 -format msh2 -o electric.msh
getdp electrodynamic_formulation.pro -msh electric.msh -solve Electrodynamics
cd ..
```

For the insulation defect, add `-setnumber Flag_Defect 1` to the Gmsh
command and solve the resulting mesh with the same GetDP command.

## Section 3 — magnetic slides Q3.6–Q3.10

The defaults are 415 A RMS, 50 Hz, close trefoil, massive conductors and
solidly bonded screens. `Pa`, `Pb` and `Pc` set the phase angles in radians;
the resistance and positive-sequence inductance comparisons use the balanced
default angles.

```sh
cd section3_magnetic
gmsh magnetodynamic_formulation.geo -2 -format msh2 -o magnetic.msh
getdp magnetodynamic_formulation.pro -msh magnetic.msh -solve Magnetodynamics
```

In `res/`, slides 1–5 use `bm.pos`, `jm.pos` and `I_screenA.dat`,
`losses_*.dat`, `R_*.dat`, and `L_*.dat` and `mag_energy.dat`, respectively.
For single-point bonding (slides 3–4):

```sh
getdp magnetodynamic_formulation.pro -msh magnetic.msh -solve Magnetodynamics -setnumber Flag_Bonding 0
```

For the uniform-current, no-screen resistance on slide 4:

```sh
getdp magnetodynamic_formulation.pro -msh magnetic.msh -solve Magnetodynamics -setnumber Flag_ConductorModel 1 -setnumber Flag_Bonding 2
```

For the frequency table on slide 5 (`0`: single-point, `1`: solid bonding):

```sh
for bonding in 0 1; do
  for freq in 25 50 100 200; do
    getdp magnetodynamic_formulation.pro -msh magnetic.msh -solve Magnetodynamics -setnumber Flag_Bonding "$bonding" -setnumber Freq "$freq"
    echo "bonding=$bonding frequency=$freq Hz"; tail -1 res/L_A.dat
  done
done
```

The Section 3 commands above run from `section3_magnetic/`. Return to this
folder with `cd ..` before starting another section.
With nonzero soil conductivity or `Flag_IncludeSemicon 1`, the corresponding
conducting regions are solved with zero net axial current. This assumes
longitudinally open regions; real end connections or soil return paths can
change the result.

## Section 4 — coupled Q4.8 values shown on the slides

```sh
cd section4_thermal
gmsh magnetothermal.geo -2 -format msh2 -o magnetothermal.msh
getdp magnetothermal.pro -msh magnetothermal.msh -solve MagThermal -setnumber Flag_SigmaT 1
cd ..
```

`section4_thermal/res/` contains the magnetic maps, losses and inductance, plus
`T_cores.pos` and `T_screens.pos`. The maxima are approximately 96.0 and
84.5 °C; conductor and screen losses are 83.91 and 4.22 W/m. Divide their
sum by `3*415^2` for 0.1706 Ω/km. Use `Flag_SigmaT 0` for the linear
comparison. This model uses a 1 mm cable gap and an 18.3 mm outer-semiconductor
radius, unlike the Section 3 defaults of 0.5 mm and 18.1 mm. It requires three
cables. Soil and semiconductor conductivity are zero by default; when enabled,
each conducting region is modelled with zero net axial current.
`k_ins`, `k_semicon` and `k_PE` independently set the thermal conductivities
of XLPE, the semiconductors and PE; all default to 1/3.5 W/(m K).
`P_source.dat` reports the Joule heat deposited inside the thermal domain.

## Section 5 — environments

From `section5_environment/`, use the same parameters for both commands:

```sh
gmsh environment.geo -2 -format msh2 -o env.msh <parameters>
getdp environment.pro -msh env.msh -solve MagThermal <parameters>
```

| Case | Replace `<parameters>` with | Peak core temperature |
|---|---|---:|
| Land | `-setnumber Flag_Env 0` | 95.99 °C |
| Seabed | `-setnumber Flag_Env 1 -setnumber k_env 1.42857 -setnumber sigma_env 1` | 63.13 °C |
| Water | `-setnumber Flag_Env 2 -setnumber sigma_env 4.5 -setnumber h_env 240.015` | 26.81 °C |
| HDPE pipe, air | `-setnumber Flag_Env 3 -setnumber k_env 1.42857 -setnumber sigma_env 1 -setnumber k_fill 0.246227` | 95.53 °C |
| HDPE pipe, flooded | `-setnumber Flag_Env 3 -setnumber k_env 1.42857 -setnumber sigma_env 1 -setnumber sigma_fill 4.5 -setnumber k_fill 5.84073` | 67.87 °C |
| Steel pipe, air | `-setnumber Flag_Env 3 -setnumber k_env 1.42857 -setnumber sigma_env 1 -setnumber t_pipe 0.007 -setnumber Flag_PipeSteel 1 -setnumber k_pipe 50 -setnumber k_fill 0.283525` | 83.00 °C |

`h_env` and `k_fill` are prescribed effective heat-transfer inputs; the
GetDP model does not calculate convection in the water or pipe. The peak is
the maximum in `res/T_cores.pos`. This model requires three cables. When
semiconductor conductivity is enabled, each layer has zero net axial current.
The same `k_ins`, `k_semicon` and `k_PE` thermal parameters apply here.

The magnetic models expose the relative permeabilities as `mur_Al`, `mur_Cu`,
`mur_sc`, `mur_XLPE`, `mur_PE` and `mur_soil`; their default is 1. Section 5
also has `mur_fill`, `mur_hdpe` and `mur_pipe` for the filling and pipe.

## Files

- `section2_electric/electrodynamic_formulation.geo` / `.pro`: electric
  geometry and formulation.
- `section3_magnetic/magnetodynamic_formulation.geo` / `.pro`: magnetic
  geometry and formulation.
- `Jacobian_Integration.pro`: integration rules and Jacobians for the electric
  and magnetic models.
- `section4_thermal/magnetothermal.geo` / `.pro`: coupled slide model; `mt_data.pro`
  contains shared geometry data, `mqs_formulation.pro` and
  `thermal_formulation.pro` contain the formulations, and
  `Jacobian_Integration.pro` contains integration rules.
- `section5_environment/environment.geo` / `.pro`: environment model; `env_data.pro`
  contains its inputs, while its `mqs_formulation.pro`,
  `thermal_formulation.pro` and `Jacobian_Integration.pro` provide its
  formulations and integration rules. It also includes `section4_thermal/mt_data.pro`.

AI use: Claude produced the Section 4/5 models; Copilot assisted with code
changes, verification and this README.
