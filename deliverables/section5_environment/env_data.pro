// env_data.pro -- data of the environment study (Section 5).
// Included by environment.geo AND environment.pro, after the Section 4 data.
// Every value is a Onelab parameter: override with  -setnumber <name> <value>
// (the same value for gmsh and getdp).

Include "../section4_thermal/mt_data.pro";

DefineConstant[
  // --- Which environment ---------------------------------------------------------
  Flag_Env = {0, Choices{
      0="Land: buried in soil (Section 4 reference)",
      1="Sea: buried in the seabed",
      2="Sea: laid directly in water",
      3="Sea: in a pipe buried in the seabed"},
    Name "Environment/0 Environment"},

  // --- Medium around the cables: soil, sediment or water ---------------------------
  k_env     = {1/1.2, Name "Environment/1 Thermal conductivity of the soil or sediment [W/m/K]"},
  sigma_env = {0.0,   Name "Environment/2 Electrical conductivity of the medium [S/m]"},

  // --- Surface of the medium ---------------------------------------------------------
  // Land: convection to air at the ground surface. Seabed: the water above keeps
  // the seabed at the water temperature (Dirichlet). In water: convection from
  // each cable sheath to the water.
  T_env  = {15.0, Name "Environment/3 Air, ground or water temperature [C]"},
  h_env  = {12.5, Name "Environment/4 Heat transfer coefficient [W/m2/K]"},

  // --- Pipe (Flag_Env = 3), centred on the trefoil -----------------------------------
  // HDPE 160 mm SDR 11: outer diameter 160 mm, wall 14.6 mm, inner diameter 130.8 mm
  r_pipe_in = {0.0654, Name "Pipe/0 Inner radius [m]"},
  t_pipe    = {0.0146, Name "Pipe/1 Wall thickness [m]"},
  Flag_PipeSteel = {0, Choices{0="HDPE (non-magnetic, insulating)", 1="Steel"},
    Name "Pipe/2 Pipe material"},
  k_pipe     = {1/3.5, Name "Pipe/3 Thermal conductivity of the wall [W/m/K]"},
  sigma_pipe = {5.0e6, Name "Pipe/4 Electrical conductivity of steel [S/m]"},
  mur_pipe   = {200,   Name "Pipe/5 Relative permeability of steel"},
  // Filling of the pipe: air or water. Its conductivity is an EFFECTIVE value
  // that includes convection and radiation.
  k_fill     = {0.15, Name "Pipe/6 Effective thermal conductivity of the filling [W/m/K]"},
  sigma_fill = {0.0,  Name "Pipe/7 Electrical conductivity of the filling [S/m]"}
];

R_pipe_out = r_pipe_in + t_pipe;
