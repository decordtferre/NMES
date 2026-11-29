# NMES cable models

Tested with Gmsh 4.15.2 and GetDP 3.5.0. Commands below use `gmsh` and
`getdp`.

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
solidly bonded screens.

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

## Section 4 — coupled model

```sh
cd section4_thermal
gmsh magnetothermal.geo -2 -format msh2 -o magnetothermal.msh
getdp magnetothermal.pro -msh magnetothermal.msh -solve MagThermal -setnumber Flag_SigmaT 0
```

Move `res/` to keep the linear output, then run:

```sh
getdp magnetothermal.pro -msh magnetothermal.msh -solve MagThermal -setnumber Flag_SigmaT 1
cd ..
```

The second solve uses temperature-dependent conductivity. Section 4 defaults
differ from Section 3: `gap = 0.001 m` and
`r_sc_out = 0.0183 m`.

## Section 5 — environments

From `section5_environment/`, use the same parameters for both commands:

```sh
gmsh environment.geo -2 -format msh2 -o env.msh <parameters>
getdp environment.pro -msh env.msh -solve MagThermal <parameters>
```

| Case | Replace `<parameters>` with |
|---|---|
| Land | `-setnumber Flag_Env 0` |
| Seabed | `-setnumber Flag_Env 1 -setnumber k_env 1.42857 -setnumber sigma_env 1` |
| Water | `-setnumber Flag_Env 2 -setnumber sigma_env 4.5 -setnumber h_env 240.015` |
| HDPE pipe, air | `-setnumber Flag_Env 3 -setnumber k_env 1.42857 -setnumber sigma_env 1 -setnumber k_fill 0.246227` |
| HDPE pipe, flooded | `-setnumber Flag_Env 3 -setnumber k_env 1.42857 -setnumber sigma_env 1 -setnumber sigma_fill 4.5 -setnumber k_fill 5.84073` |
| Steel pipe, air | `-setnumber Flag_Env 3 -setnumber k_env 1.42857 -setnumber sigma_env 1 -setnumber t_pipe 0.007 -setnumber Flag_PipeSteel 1 -setnumber k_pipe 50 -setnumber k_fill 0.283525` |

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

AI use: Claude helped producing the Section 4/5 models; Copilot assisted with code
changes, verification and this README.
