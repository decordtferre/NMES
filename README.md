# NMES cable models

## Versions

- Gmsh 4.15.2
- GetDP 3.5.0

## Reproduce slide results

Run from the repository root. This generates the magnetic mesh and baseline
results:

```sh
gmsh -2 magnetodynamic_formulation.geo -format msh2 -o magnetodynamic_formulation.msh
getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics
```

Baseline Onelab settings:

| Setting | Value |
|---|---:|
| Arrangement, burial, gap | Trefoil, 1 m, 0.0005 m |
| Cable radii (`r_c`, `r_sc_in`, `r_ins`, `r_sc_out`, `r_screen`, `r_sheath`) | 0.0085, 0.0093, 0.0173, 0.0181, 0.02015, 0.02275 m |
| Magnetic domain | Circular, `R_inf = 1 m` |
| Mesh factor | 1 |
| Conductor, bonding | Massive, solidly bonded |
| System | Three phase |
| Frequency, phase current | 50 Hz, 415 A RMS |
| Conductivity (`Al`, `Cu`, semicon, soil) | 3.538e7, 5.80e7, 2, 0 S/m; semicon disabled |

| Slide | Result file(s) | Baseline result |
|---|---|---|
| 1 — magnetic flux density | `res/bm.pos` | Peak \|B\| ≈ 16.5 mT |
| 2 — current density | `res/jm.pos`, `res/I_screenA.dat` | Peak Al \|J\| ≈ 2.86 A/mm²; screen current ≈ 64.7 A RMS |
| 3 — losses | `res/losses_total.dat`, `res/losses_conductors.dat`, `res/losses_sheaths.dat` | 70.320, 65.198, 5.122 kW/km |
| 4 — AC resistance | `res/R_A.dat`, `res/R_B.dat`, `res/R_C.dat` | Phase A ≈ 0.1361 Ω/km |
| 5 — inductance | `res/mag_energy.dat`, `res/L_A.dat`, `res/L_B.dat`, `res/L_C.dat` | 0.098025 J/m; ≈ 0.3794 mH/km |

Slide 3's single-point-bonded case uses the same mesh:

```sh
/usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding 0 -setnumber Freq 50
```

It gives approximately 66.020 kW/km total loss and 0.816 kW/km screen loss.
The same run gives slide 4's single-point AC resistance of about 0.1278 Ω/km.

Slide 5's frequency table uses `Flag_Bonding = 0` for single-point and `1` for
solid bonding. Run each frequency; copy `res/L_A.dat` before the next run
because result files are overwritten.

```sh
for bonding in 0 1; do
  for freq in 25 50 100 200; do
    /usr/local/bin/getdp magnetodynamic_formulation.pro -msh magnetodynamic_formulation.msh -solve Magnetodynamics -setnumber Flag_Bonding "$bonding" -setnumber Freq "$freq"
  done
done
```

Slide values in mH/km:

| Bonding | 25 Hz | 50 Hz | 100 Hz | 200 Hz |
|---|---:|---:|---:|---:|
| Single-point | 0.3862 | 0.3855 | 0.3829 | 0.3751 |
| Solidly bonded | 0.3847 | 0.3794 | 0.3618 | 0.3194 |

For the coupled Q4.8 calculation, use a larger rectangular mesh:

```sh
gmsh -2 magnetodynamic_formulation.geo -format msh2 -o thermal.msh \
  -setnumber Flag_DomainShape 0 -setnumber W_soil 12 \
  -setnumber H_soil 8 -setnumber lc_far 0.2
getdp thermal_formulation.pro -msh thermal.msh -solve MagnetoThermal \
  -setnumber Flag_DomainShape 0
```

The resulting peak core/screen temperatures are approximately 90.2/84.3 °C
and total loss is 86.9 kW/km; these do **not** exactly reproduce the slide
values of about 96/84.5 °C and 88.13 kW/km. The model uses a single mesh,
15 °C ambient, soil conductivity 1/1.2 W/(m K), and an assumed ground
convection coefficient of 5 W/(m² K). Thermal cable conductivities and
metal temperature coefficients follow the included reference paper; the
screen is approximated as a homogeneous copper annulus. These inputs are
Onelab parameters. Iteration stops at a relative magnetic residual of 1e-6
or an absolute residual of 1e-10, with at most 30 iterations. The thermal solve
currently requires zero electrical conductivity in the soil and semiconductors.

## Files

| File(s) | Purpose |
|---|---|
| `magnetodynamic_formulation.geo` | Magnetic-model cable/soil geometry, physical regions, mesh and geometry Onelab settings. |
| `magnetodynamic_formulation.pro` | Magnetic FEM formulation, excitation/material Onelab settings and post-processing. |
| `thermal_formulation.pro` | Coupled heat-conduction and magnetic solves, thermal Onelab inputs and temperature/field maps. |
| `electrodynamic_formulation.geo` | Electric-model cable/soil/defect geometry, physical regions and mesh settings. |
| `electrodynamic_formulation.pro` | Electric FEM formulation, excitation/material/cable Onelab settings and post-processing. |
| `Jacobian_Integration.pro` | Shared GetDP Jacobians and integration rules. |
| `test_nmes_cable.geo`, `test_pro.pro` | Earlier test geometry and electric formulation. |
| `extracted_assignment.txt` | Assignment text extracted for reference. |
| `electrodynamic_formulation.msh`, `magnetodynamic_formulation.msh` | Generated meshes for the two main models. |
| `healthy.msh`, `defect.msh` | Healthy and defect electric-model meshes. |
| `electrodynamic_formulation.pre`, `.res` | Preprocessed electric model and saved solution. |
| `magnetodynamic_formulation.pre`, `.res` | Preprocessed magnetic model and saved solution. |
| `p2_test`, `p2_temp`, `test_solve` (`.pre`, `.res`) | Earlier electric-model test runs. |
| `q39_sim`, `test_bonding`, `test_mag` (`.pre`, `.res`) | Earlier magnetic-model test runs. |
| `electrodynamic_formulation.db[.json]`, `magnetodynamic_formulation.db[.json]` | Saved Onelab parameter databases and JSON exports. |
| `res/az.pos`, `res/bm.pos` | Magnetic vector potential and flux-density maps. |
| `res/j.pos`, `res/jm.pos`, `res/jz.pos`, `res/rhoj2.pos` | Magnetic current-density and loss-density maps. |
| `res/losses_*.dat` | Integrated losses by part and phase. |
| `res/temperature*.pos`, `res/thermal_*.pos`, `res/thermal_losses_*.dat` | Coupled temperatures, magnetic fields and losses. |
| `res/R_*.dat`, `res/L_*.dat`, `res/mag_energy.dat` | Phase resistance, inductance and magnetic energy. |
| `res/I_screenA.dat`, `res/U_screenA.dat`, `res/U.dat` | Screen current and voltage outputs. |
| `res/v.pos`, `res/v_3ph.pos`, `res/e.pos`, `res/em*.pos`, `res/d.pos`, `res/dm.pos`, `res/j_disp.pos`, `res/j_tot.pos` | Electric potential, field, displacement and current-density maps/cuts. |
| `res/C*.dat`, `res/V0.dat`, `res/energy.dat`, `res/we0.dat` | Capacitance, applied voltage and electric-energy outputs. |
| `res/maps.opt` | Gmsh display options for generated maps. |
| `res/electric_stress_radial_cut.png`, `res/mesh_convergence.png` | Saved electric stress and mesh-convergence figures. |
| `.DS_Store` | macOS Finder metadata; not used by the models. |
| `docs/33kV_1-core_XLPE-AL-RMP-FB-ST_CU_screen_DSEN$APP_MV_DS_EN (1).pdf` | Cable datasheet. |
| `docs/Electromagnetic_and_thermal_analysis_of_high_voltage_three-phase_underground_cables_using_finite_element_method.pdf` | Reference paper. |
| `docs/NMES_Assignment_2026.pdf`, `docs/NMES_questions.pdf` | Assignment and questions. |
| `docs/slides ferre NMES.pptx` | Results presented in the slides. |
