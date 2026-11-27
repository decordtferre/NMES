SetFactory("OpenCASCADE");

// =========================================================================
// NMES 2026: 33 kV XLPE-AL 1x240+50 mm² Cable Model (Magnetoquasistatics)
// Compatible with magnetodynamic_formulation.pro (Section 3: Q3.1 - Q3.11)
// =========================================================================

DefineConstant[
  // 1. Cable Radial Dimensions (NKT 33 kV 1x240 mm² Al core, 50 mm² Cu screen)
  r_c       = {0.0085,  Name "Cable/0 Conductor radius [m] (d=17.0mm)"},
  r_sc_in   = {0.0093,  Name "Cable/1 Inner semicon radius [m] (t=0.8mm)"},
  r_ins     = {0.0173,  Name "Cable/2 Insulation radius [m] (d_ins=34.6mm)"},
  r_sc_out  = {0.0181,  Name "Cable/3 Outer semicon radius [m] (t=0.8mm)"},
  r_screen  = {0.02015, Name "Cable/4 Copper screen radius [m] (d_screen=40.3mm)"},
  r_sheath  = {0.02275, Name "Cable/5 Outer sheath radius [m] (d_outer=45.5mm)"},

  // 2. Laying Arrangement & Configuration (Q3.1, Q3.11)
  Flag_Arrangement = {0, Choices{0="3 cables (Trefoil)", 1="3 cables (Flat horizontal)", 2="1 cable (Single)"}, Name "Model/0 Cable arrangement"},
  gap       = {0.0005,  Name "Laying/0 Gap between outer sheaths [m]"},
  depth     = {1.0,     Name "Laying/1 Burial depth below ground surface [m]"},

  // 3. Surrounding Magnetic Domain & Truncation (Q3.1)
  // Cables are buried in trefoil formation 1.0 m underground (ground surface at y = 0).
  // A circular truncation centered on the cable cluster (0, -depth) cannot have a radius
  // exceeding the burial depth (1.0 m) without unphysically crossing the ground surface into the air.
  Flag_DomainShape = {1, Choices{0="Rectangular soil box", 1="Circular far-field disk (underground)"}, Name "Domain/0 Truncation boundary shape"},
  R_inf     = {1.0,     Name "Domain/1 Circular truncation radius [m] (<=1.0m for 1m burial depth)"},
  W_soil    = {4.0,     Name "Domain/2 Rectangular width [m]"},
  H_soil    = {3.0,     Name "Domain/3 Rectangular depth below y=0 [m]"},
  H_air     = {0.0,     Name "Domain/4 Rectangular height above y=0 [m] (0 for underground)"},

  // 4. Mesh Characteristic Lengths (Q3.5: Element size vs skin depths: delta_Al = 11.97 mm, delta_Cu = 9.35 mm, delta_Cu_eff = 20.74 mm)
  MeshFactor = {1.0, Choices{0.4="1 (Very Fine: 0.4x)", 0.7="2 (Fine: 0.7x)", 1.0="3 (Nominal: 1.0x)", 1.6="4 (Coarse: 1.6x)", 2.5="5 (Very Coarse: 2.5x)"}, Name "Mesh/0 Global mesh refinement factor (Q3.5)"},
  lc_core_ref   = 0.0015,  // Base Al core element size [m] (nominal lc/delta_Al = 0.13)
  lc_screen_ref = 0.0008,  // Base Cu screen element size [m] (nominal ~2.5 elements across thickness)
  lc_ins_ref    = 0.0025,  // Base XLPE insulation element size [m]
  lc_far_ref    = 0.0500,  // Base Far-field boundary element size [m]

  lc_core   = {lc_core_ref * MeshFactor,   Name "Mesh/1 Al core elements [m]"},
  lc_screen = {lc_screen_ref * MeshFactor, Name "Mesh/2 Cu screen elements [m]"},
  lc_ins    = {lc_ins_ref * MeshFactor,    Name "Mesh/3 Insulation & sheath elements [m]"},
  lc_far    = {lc_far_ref * MeshFactor,    Name "Mesh/4 Far-field boundary elements [m]"}
];

// --- Cable Center Coordinates ---
s = 2.0 * r_sheath + gap; // Center-to-center spacing

If (Flag_Arrangement == 2)
  // Single cable centered at (0, -depth)
  n_cables = 1;
  xc0 = 0.0;
  yc0 = -depth;
  xc = {xc0};
  yc = {yc0};
ElseIf (Flag_Arrangement == 1)
  // Flat horizontal arrangement centered at (0, -depth)
  n_cables = 3;
  xc0 = -s;   yc0 = -depth; // Phase A (left)
  xc1 = 0.0;  yc1 = -depth; // Phase B (center)
  xc2 =  s;   yc2 = -depth; // Phase C (right)
  xc = {xc0, xc1, xc2};
  yc = {yc0, yc1, yc2};
Else
  // Equilateral trefoil arrangement with cluster centroid at (0, -depth)
  n_cables = 3;
  xc0 = 0.0;
  yc0 = -depth + s / Sqrt(3.0);         // Phase A (top)
  xc1 = -s / 2.0;
  yc1 = -depth - s / (2.0 * Sqrt(3.0)); // Phase B (bottom-left)
  xc2 =  s / 2.0;
  yc2 = -depth - s / (2.0 * Sqrt(3.0)); // Phase C (bottom-right)
  xc = {xc0, xc1, xc2};
  yc = {yc0, yc1, yc2};
EndIf

// --- Concentric Disks for Each Cable ---
surf_list[] = {};
For k In {0:n_cables-1}
  b = 100 * (k + 1);
  Disk(b+1) = {xc[k], yc[k], 0, r_sheath}; // Outer PE sheath
  Disk(b+2) = {xc[k], yc[k], 0, r_screen}; // Copper screen
  Disk(b+3) = {xc[k], yc[k], 0, r_sc_out}; // Outer semicon
  Disk(b+4) = {xc[k], yc[k], 0, r_ins};    // XLPE insulation
  Disk(b+5) = {xc[k], yc[k], 0, r_sc_in};  // Inner semicon
  Disk(b+6) = {xc[k], yc[k], 0, r_c};      // Aluminium core
  surf_list[] += {b+1:b+6};
EndFor

// --- Surrounding Magnetic Domain (Soil domain, magnetically mu_r = 1) ---
// Cables are buried 1.0 m underground (depth = 1.0 m, ground surface at y = 0).
// For circular truncation, R_inf cannot exceed depth (1.0 m) so the domain stays underground.
If (Flag_DomainShape == 1)
  If (R_inf > depth)
    Printf("Warning: Circular truncation radius R_inf (%.2f m) exceeds burial depth (%.2f m); clamping R_inf to %.2f m to stay underground.", R_inf, depth, depth);
    R_inf = depth;
  EndIf
  // Circular truncation boundary centered on cable cluster at (0, -depth), reaching at most y = 0
  Disk(1) = {0.0, -depth, 0, R_inf};
  surf_list[] += {1};
Else
  // Rectangular soil domain: ground surface at y = 0, extending down to y = -H_soil
  Rectangle(1) = {-W_soil/2.0, -H_soil, 0, W_soil, H_soil + H_air};
  surf_list[] += {1};
EndIf

BooleanFragments{ Surface{surf_list[]}; Delete; }{}

// --- Physical Groups Selection by Position ---
e = 1e-5;
allCables[]  = {};
allCores[]   = {};
allScreens[] = {};

For k In {0:n_cables-1}
  x = xc[k]; y = yc[k];
  s_c[]      = Surface In BoundingBox{x-r_c-e,      y-r_c-e,      -e, x+r_c+e,      y+r_c+e,      e};
  s_sc_in[]  = Surface In BoundingBox{x-r_sc_in-e,  y-r_sc_in-e,  -e, x+r_sc_in+e,  y+r_sc_in+e,  e};
  s_ins[]    = Surface In BoundingBox{x-r_ins-e,    y-r_ins-e,    -e, x+r_ins+e,    y+r_ins+e,    e};
  s_sc_out[] = Surface In BoundingBox{x-r_sc_out-e, y-r_sc_out-e, -e, x+r_sc_out+e, y+r_sc_out+e, e};
  s_screen[] = Surface In BoundingBox{x-r_screen-e, y-r_screen-e, -e, x+r_screen+e, y+r_screen+e, e};
  s_sheath[] = Surface In BoundingBox{x-r_sheath-e, y-r_sheath-e, -e, x+r_sheath+e, y+r_sheath+e, e};

  // Form concentric annular rings
  s_sheath[] -= s_screen[];
  s_screen[] -= s_sc_out[];
  s_sc_out[] -= s_ins[];
  s_ins[]    -= s_sc_in[];
  s_sc_in[]  -= s_c[];

  // Physical Surfaces per phase (0: Phase A, 1: Phase B, 2: Phase C)
  Physical Surface(101+k) = {s_c[]};      // Aluminium Cores: 101, 102, 103
  Physical Surface(111+k) = {s_sc_in[]};  // Inner Semicon:   111, 112, 113
  Physical Surface(121+k) = {s_ins[]};    // XLPE Insulation: 121, 122, 123
  Physical Surface(131+k) = {s_sc_out[]}; // Outer Semicon:   131, 132, 133
  Physical Surface(141+k) = {s_screen[]}; // Copper Screen:   141, 142, 143
  Physical Surface(151+k) = {s_sheath[]}; // PE Outer Sheath: 151, 152, 153

  allCores[]   += {s_c[]};
  allScreens[] += {s_screen[]};
  allCables[]  += {s_sheath[], s_screen[], s_sc_out[], s_ins[], s_sc_in[], s_c[]};

  // Screen outer boundary curve (optional reference)
  c_screen[] = Curve In BoundingBox{x-r_screen-e, y-r_screen-e, -e, x+r_screen+e, y+r_screen+e, e};
  c_sc_out[] = Curve In BoundingBox{x-r_sc_out-e, y-r_sc_out-e, -e, x+r_sc_out+e, y+r_sc_out+e, e};
  c_screen[] -= c_sc_out[];
  Physical Curve(201+k) = {c_screen[]};
EndFor

// Surrounding Soil / Air Domain
allSurfs[] = Surface{:};
s_ext[] = allSurfs[];
s_ext[] -= allCables[];
Physical Surface(300) = {s_ext[]}; // Surrounding non-magnetic environment

// Outer Truncation Boundary (Dirichlet Az = 0)
allCurves[] = Curve{:};
inCurves[]  = Boundary{ Surface{allCables[]}; };
bndCurves[] = allCurves[];
bndCurves[] -= inCurves[];
Physical Curve(402) = {bndCurves[]}; // Far-field truncation boundary
If (Flag_DomainShape == 0)
  c_ground[] = Curve In BoundingBox{-W_soil/2.0-e, -e, -e, W_soil/2.0+e, e, e};
  c_thermal_far[] = bndCurves[];
  c_thermal_far[] -= c_ground[];
  Physical Curve(401) = {c_ground[]};       // Ground surface for thermal convection
  Physical Curve(402) = {c_thermal_far[]}; // Thermal side and bottom truncation
EndIf

// --- Local Mesh Sizing (Skin-depth aware) ---
MeshSize{ PointsOf{ Surface{allCables[]}; } }  = lc_ins;
MeshSize{ PointsOf{ Surface{allScreens[]}; } } = lc_screen;
MeshSize{ PointsOf{ Surface{allCores[]}; } }   = lc_core;
MeshSize{ PointsOf{ Curve{bndCurves[]}; } }    = lc_far;