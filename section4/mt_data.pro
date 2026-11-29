// mt_data.pro -- data of the coupled magneto-thermal model (Section 4).
// Included by magnetothermal.geo AND magnetothermal.pro, so geometry and physics
// always agree. Every value is a Onelab parameter; override any of them on the
// command line with  -setnumber <name> <value>  (same value for gmsh and getdp).
//
// Geometry names follow the Section 3 file. Values follow Section 1 of
// the report (Q1.1 Tables 1 and 2), which differ from the defaults of the Section 3 file
// where noted with [S1].

DefineConstant[
  // --- Cable radii [m] (NKT 33 kV 1x240+50, Section 1 Table 1) ---------------
  r_c      = {0.0085,  Name "Cable/0 Conductor radius [m]"},
  r_sc_in  = {0.0093,  Name "Cable/1 Conductor screen outer radius [m]"},
  r_ins    = {0.0173,  Name "Cable/2 XLPE outer radius [m]"},
  r_sc_out = {0.0183,  Name "Cable/3 Insulation screen outer radius [m] [S1: 1.0 mm]"},
  r_screen = {0.02015, Name "Cable/4 Cu screen outer radius [m]"},
  r_sheath = {0.02275, Name "Cable/5 PE sheath outer radius [m]"},

  // --- Laying ------------------------------------------------------------------
  gap      = {0.001,   Name "Laying/0 Gap between sheaths [m] [S1: 1 mm]"},
  depth    = {1.0,     Name "Laying/1 Depth of the trefoil centre below ground [m]"},

  // --- Domains -----------------------------------------------------------------
  // EM: the Section 3 circle around the trefoil, kept below the ground surface
  // (a circle of exactly 1.0 m would touch the ground line, which cannot be meshed).
  R_inf    = {0.9,     Name "Domain/1 Radius of the EM circle [m]"},
  // Thermal: rectangle with the ground surface on top
  // 40 m x 20 m: within 0.1 K of the converged value (domain study, Q4.3)
  W_th     = {40.0,    Name "Domain/2 Width of the thermal domain [m]"},
  H_th     = {20.0,    Name "Domain/3 Depth of the thermal domain below ground [m]"},

  // --- Mesh ----------------------------------------------------------------------
  // 0.5: within 0.1 K of the finest mesh (mesh study, Q4.3); 1.0 is the
  // nominal Section 3 mesh
  MeshFactor = {0.5,   Name "Mesh/0 Global mesh factor"},
  lc_box     = {1.0,   Name "Mesh/1 Largest element in the thermal domain [m]"},
  growth     = {0.12,  Name "Mesh/2 Growth of the element size with distance"}
];
