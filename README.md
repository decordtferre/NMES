# NMES cable finite-element models

This repository contains 2D Gmsh/GetDP models for electric-field and
magnetoquasistatic analysis of a 33 kV, 1-core, 240 mm² aluminium / 50 mm²
copper-screen XLPE cable.

## Tool versions used

The models were run with:

- Gmsh **4.15.2**
- GetDP **3.5.0**

On the macOS machine used for these results, the executables are
`/Applications/Gmsh.app/Contents/MacOS/gmsh` and `/usr/local/bin/getdp`.
If the executables are on `PATH`, `gmsh` and `getdp` can be used instead.

## Reproduce the slide results

Run the following from the repository root. The first command creates the
magnetic mesh. The second solves the default magnetodynamic case and writes the
field maps and global quantities to `res/`.

```sh
/Applications/Gmsh.app/Contents/MacOS/gmsh -2 magnetodynamic_formulation.geo -format msh2 -o magnetodynamic_formulation.msh
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics
```

Default Onelab settings for the slide baseline:

| Parameter | Value |
|---|---:|
| Cable arrangement | 3 cables, trefoil |
| Outer-sheath gap | 0.0005 m |
| Burial depth | 1.0 m |
| Magnetic domain | Circular underground disk |
| Truncation radius | 1.0 m |
| Global mesh factor | 1.0 (nominal) |
| Conductor model | Massive |
| Screen bonding | Solidly bonded |
| System | Three phase |
| Frequency | 50 Hz |
| Phase current | 415 A RMS |
| Aluminium conductivity | 3.538e7 S/m |
| Copper conductivity | 5.80e7 S/m |
| Semicon conductivity | 2.0 S/m (disabled in the baseline) |
| Soil conductivity | 0 S/m |

The relevant Onelab parameters are defined in
[`magnetodynamic_formulation.geo`](./magnetodynamic_formulation.geo) and
[`magnetodynamic_formulation.pro`](./magnetodynamic_formulation.pro). Keep the
geometry and formulation settings consistent (in particular, the default
three-cable geometry and three-phase formulation) when changing them.

### Results by slide

All five slides use the baseline solve above; the following files provide the
corresponding computed result. The slide's rounded values are shown for
comparison.

| Slide | Result shown | Generated result / slide value |
|---|---|---|
| 1 — magnetic flux density | `res/bm.pos`; peak \|B\| about **16.5 mT** at the core rim | Magnetic flux-density map |
| 2 — current density | `res/jm.pos`; peak Al \|J\| about **2.86 A/mm²**. `res/I_screenA.dat` gives the screen phasor; its magnitude divided by √2 is about **64.7 A RMS**. | Current-density map and screen current |
| 3 — Joule losses | `res/losses_total.dat`: **70.320 kW/km**; `res/losses_conductors.dat`: **65.198 kW/km**; `res/losses_sheaths.dat`: **5.122 kW/km**. | Total, conductor and screen losses |
| 4 — AC resistance | `res/R_A.dat`: **0.1361 Ω/km** for phase A. | Per-phase AC resistance |
| 5 — inductance | `res/mag_energy.dat`: **0.098025 J/m**; `res/L_A.dat`, `res/L_B.dat`, and `res/L_C.dat`: about **0.3794 mH/km**. | Magnetic energy and phase inductances |

The magnetodynamic post-processing also writes per-phase loss and R/L files,
screen voltage/current, and maps for flux potential, current density and loss
density. Those files are listed under [Generated results](#generated-results).

### Single-point bonding and frequency table

Slide 3's single-point-bonded comparison and slide 5's frequency sweep use the
same mesh. Run each command from the repository root; each solve replaces the
matching files in `res/`, so copy or record each result before running the next
case.

Single-point-bonded 50 Hz case (slide 3):

```sh
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 0 -setnumber Freq 50
```

This produces about **66.020 kW/km** total loss and **0.3855 mH/km**
inductance. The slide's screen-loss comparison is in `res/losses_sheaths.dat`.

For the frequency table on slide 5, use the commands below for single-point
bonding (`Flag_Bonding 0`) and repeat with `Flag_Bonding 1` for solid bonding.
The mesh is unchanged by frequency or bonding.

```sh
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 0 -setnumber Freq 25
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 0 -setnumber Freq 50
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 0 -setnumber Freq 100
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 0 -setnumber Freq 200
```

For the solidly bonded row, use the same commands with
`-setnumber Flag_Bonding 1`:

```sh
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 1 -setnumber Freq 25
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 1 -setnumber Freq 50
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 1 -setnumber Freq 100
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 1 -setnumber Freq 200
```

The inductance is written to `res/L_A.dat` (phases B and C are in the
corresponding `L_B.dat` and `L_C.dat` files). The slide values in mH/km are:

| Bonding | 25 Hz | 50 Hz | 100 Hz | 200 Hz |
|---|---:|---:|---:|---:|
| Single-point | 0.3862 | 0.3855 | 0.3829 | 0.3751 |
| Solidly bonded | 0.3847 | 0.3794 | 0.3618 | 0.3194 |

### Electric model

The separate electrodynamic model can be meshed and run with:

```sh
/Applications/Gmsh.app/Contents/MacOS/gmsh -2 electrodynamic_formulation.geo -format msh2 -o electrodynamic_formulation.msh
/usr/local/bin/getdp electrodynamic_formulation.pro -msh electrodynamic_formulation.msh -solve Electrodynamics
```

It writes electric-field/current-density maps, the radial field cut, energy,
and capacitance results to `res/`. This model is not used to generate the five
magnetodynamic slide results above.

## Onelab parameter coverage and reproducibility limits

The magnetodynamic geometry exposes the cable radii, arrangement, spacing,
burial/domain dimensions and mesh sizing as Onelab parameters. Its GetDP
formulation exposes frequency, RMS current, conductor/bonding/system choices,
FEM order, and the listed conductivities.

The electric geometry exposes its cable dimensions, soil and defect settings,
and mesh sizes. **However, the current `electrodynamic_formulation.pro` keeps
its excitation, material properties and several geometry values as literals,
not Onelab parameters.** The magnetodynamic formulation also hard-codes the
nominal copper-screen area and the two radii used to compute its effective
conductivity. These values are documented in the source, but are not all
editable through Onelab in the current code.

The slides also include coupled temperature-dependent conductivity results
(Q4.8), temperatures, and decompositions such as DC/skin/proximity/sheath
resistance. This repository does not contain a thermal solver, temperature
field, or temperature-dependent material law; those annotations and derived
breakdowns therefore cannot be regenerated by the commands above. The
magnetodynamic baseline uses the 20 °C conductivities listed in its
formulation. This README records the current behavior and does not change it.

## Files

### Model inputs

| File | Purpose |
|---|---|
| `magnetodynamic_formulation.geo` | Cable and soil geometry, physical regions, mesh sizing and geometry Onelab parameters for the magnetic model. |
| `magnetodynamic_formulation.pro` | GetDP magnetodynamic equations, excitation/material parameters, constraints, and field/global post-processing. |
| `electrodynamic_formulation.geo` | Cable, soil and optional void geometry, physical regions and mesh sizing for the electric model. |
| `electrodynamic_formulation.pro` | GetDP electric-potential formulation, fixed material/excitation inputs, and electric-field/capacitance post-processing. |
| `Jacobian_Integration.pro` | Shared element Jacobian and numerical integration definitions included by the GetDP formulations. |
| `test_nmes_cable.geo` | Earlier/test cable geometry. |
| `test_pro.pro` | Earlier/test GetDP electric formulation. |
| `extracted_assignment.txt` | Text extracted from the assignment material for reference. |
| `.DS_Store` | macOS Finder folder metadata; not read by either model. |

### Generated meshes and GetDP/Onelab state

Meshes (`*.msh`) are generated by Gmsh from the corresponding geometry; the
committed meshes are snapshots and can be regenerated with the commands above.
`healthy.msh` and `defect.msh` are healthy-cable and void-defect electric
meshes. `electrodynamic_formulation.msh` and
`magnetodynamic_formulation.msh` are the named meshes for the two main models.

GetDP `*.pre` files are preprocessed problem data and `*.res` files are saved
solution data. The tracked named pairs are:

| Pair | Purpose |
|---|---|
| `electrodynamic_formulation.pre` / `.res` | Saved electric-model preprocessing and solution. |
| `magnetodynamic_formulation.pre` / `.res` | Saved magnetic-model preprocessing and solution. |
| `p2_test.pre` / `.res`, `p2_temp.pre` / `.res` | Earlier electric-model test solutions. |
| `q39_sim.pre` / `.res` | Earlier magnetodynamic simulation. |
| `test_solve.pre` / `.res` | Earlier electric-model test solve. |
| `test_bonding.pre` / `.res`, `test_mag.pre` / `.res` | Earlier magnetodynamic bonding/model tests. |

`electrodynamic_formulation.db` and `magnetodynamic_formulation.db` are saved
Onelab parameter databases; the corresponding `.db.json` files are their JSON
representations.

### Generated results

All files below are written under `res/`. Re-running either GetDP model may
replace files with matching names.

| Files | Contents |
|---|---|
| `az.pos`, `bm.pos` | Magnetic vector potential and magnetic-flux-density maps. |
| `jm.pos`, `jz.pos`, `j.pos`, `rhoj2.pos` | Magnetic-model current-density and Joule-loss-density maps. |
| `mag_energy.dat`, `R_A.dat`, `R_B.dat`, `R_C.dat`, `L_A.dat`, `L_B.dat`, `L_C.dat` | Magnetic energy, per-phase AC resistance and per-phase inductance. |
| `losses_total.dat`, `losses_conductors.dat`, `losses_cores.dat`, `losses_coreA.dat`, `losses_coreB.dat`, `losses_coreC.dat` | Total/conductor/core losses, including per-phase core losses. |
| `losses_sheaths.dat`, `losses_screens.dat`, `losses_screenA.dat`, `losses_screenB.dat`, `losses_screenC.dat` | Total screen/sheath losses and per-phase screen losses. |
| `losses_armour.dat`, `losses_pipe.dat`, `losses_environment.dat`, `losses_semicon.dat` | Losses in armour, pipe, soil/environment and semiconducting layers. |
| `I_screenA.dat`, `U_screenA.dat`, `U.dat` | Screen current and voltage, and voltage global quantity. |
| `v.pos`, `e.pos`, `em.pos`, `em_kV_mm.pos`, `d.pos`, `dm.pos`, `j_disp.pos`, `j_tot.pos` | Electric potential, electric field, displacement and electric current-density maps. |
| `energy.dat`, `we0.dat`, `V0.dat`, `C.dat`, `C_F_m.dat`, `C_uF_km.dat` | Electric energy, applied voltage and capacitance outputs (some are retained from earlier runs). |
| `em_cut.pos`, `em_cut_healthy.pos`, `em_cut_defect.pos` | Electric-field radial-cut data for the main, healthy and defect cases. |
| `em_3ph.pos`, `v_3ph.pos` | Three-phase electric-field/potential post-processing maps. |
| `maps.opt` | Gmsh view options generated with the magnetic maps. |
| `electric_stress_radial_cut.png`, `mesh_convergence.png` | Saved electric-field cut and mesh-convergence figures. |

### Reference documents

Files in `docs/`:

| File | Purpose |
|---|---|
| `33kV_1-core_XLPE-AL-RMP-FB-ST_CU_screen_DSEN$APP_MV_DS_EN (1).pdf` | Cable manufacturer datasheet. |
| `Electromagnetic_and_thermal_analysis_of_high_voltage_three-phase_underground_cables_using_finite_element_method.pdf` | Reference paper on electromagnetic and thermal cable analysis. |
| `NMES_Assignment_2026.pdf` | Course assignment. |
| `NMES_questions.pdf` | Assignment questions. |
| `slides ferre NMES.pptx` | Five-slide result deck described in this README. |
