SetFactory("OpenCASCADE");

// =========================================================================
// NMES 2026: 33 kV XLPE-AL 1x240+50 mm² Cable Model (Trefoil, 1m Burial)
// Geometrical parameters extracted from NKT 33 kV Single Core Cable Datasheet
// =========================================================================

DefineConstant[
  // 1. Cable Radial Dimensions (for 240 mm² aluminium core, 50 mm² Cu screen)
  r_c       = {0.0085,  Name "Cable/0 Conductor radius [m] (d=17.0mm)"},
  r_sc_in   = {0.0093,  Name "Cable/1 Inner semicon radius [m] (t=0.8mm)"},
  r_ins     = {0.0173,  Name "Cable/2 Insulation radius [m] (d_ins=34.6mm)"},
  r_sc_out  = {0.0181,  Name "Cable/3 Outer semicon radius [m] (t=0.8mm)"},
  r_screen  = {0.02015, Name "Cable/4 Copper screen radius [m] (d_screen=40.3mm)"},
  r_sheath  = {0.02275, Name "Cable/5 Outer sheath radius [m] (d_outer=45.5mm)"},

  // 2. Laying Arrangement (from Datasheet rating: ground 15°C, depth 1.0 m, trefoil S=D)
  gap       = {0.0005,  Name "Laying/0 Gap between cables [m]"},
  depth     = {1.0,     Name "Laying/1 Burial depth below ground surface [m]"},

  // 3. Environment & Surrounding Domain
  Flag_Soil = {1, Choices{0="Cables only (for pure electrodynamics)", 1="Cables + Soil 1m deep"}, Name "Model/0 Include ground domain?"},
  W_soil    = {4.0,     Name "Domain/0 Soil domain width [m]"},
  H_soil    = {3.0,     Name "Domain/1 Soil domain depth [m]"},

  // 4. Defect in Insulation (Milestone 1 - Q2.5)
  Flag_Defect = {0, Choices{0="Healthy cable", 1="With gas void in XLPE"}, Name "Model/1 Include defect in insulation?"},
  r_void      = {0.0010, Name "Defect/0 Void radius [m]"},
  d_void      = {0.0133, Name "Defect/1 Void radial distance from core center [m]"},

  // 5. Mesh Characteristic Lengths
  lc_cable  = {0.0015, Name "Mesh/0 Cable elements [m]"},
  lc_soil   = {0.15,   Name "Mesh/1 Soil far-field [m]"},
  lc_void   = {0.0003, Name "Mesh/2 Defect elements [m]"}
];

// --- Trefoil center coordinates ---
// Center-to-center distance touching: s = 2*r_sheath + gap
s = 2*r_sheath + gap;

// Cable cluster centroid is located at (0, -depth)
// Top cable (Phase 0 / A):
xc0 = 0.0;
yc0 = -depth + s/Sqrt(3);

// Bottom-left cable (Phase 1 / B):
xc1 = -s/2.0;
yc1 = -depth - s/(2.0*Sqrt(3));

// Bottom-right cable (Phase 2 / C):
xc2 =  s/2.0;
yc2 = -depth - s/(2.0*Sqrt(3));

xc = {xc0, xc1, xc2};
yc = {yc0, yc1, yc2};

// --- Concentric Disks for Each Cable ---
For k In {0:2}
  b = 100*(k+1);
  Disk(b+1) = {xc[k], yc[k], 0, r_sheath}; // Outer PE sheath
  Disk(b+2) = {xc[k], yc[k], 0, r_screen}; // Copper screen
  Disk(b+3) = {xc[k], yc[k], 0, r_sc_out}; // Outer semicon
  Disk(b+4) = {xc[k], yc[k], 0, r_ins};    // XLPE insulation
  Disk(b+5) = {xc[k], yc[k], 0, r_sc_in};  // Inner semicon
  Disk(b+6) = {xc[k], yc[k], 0, r_c};      // Aluminium core
EndFor

// Optional Gas Void Defect in Cable 0 XLPE Insulation
If (Flag_Defect == 1)
  Disk(999) = {xc0, yc0 + d_void, 0, r_void};
EndIf

// Soil Domain: ground surface at y = 0, depth extends down to y = -H_soil
If (Flag_Soil == 1)
  Rectangle(1) = {-W_soil/2.0, -H_soil, 0, W_soil, H_soil};
  If (Flag_Defect == 1)
    BooleanFragments{ Surface{1, 999, 101:106, 201:206, 301:306}; Delete; }{}
  Else
    BooleanFragments{ Surface{1, 101:106, 201:206, 301:306}; Delete; }{}
  EndIf
Else
  If (Flag_Defect == 1)
    BooleanFragments{ Surface{999, 101:106, 201:206, 301:306}; Delete; }{}
  Else
    BooleanFragments{ Surface{101:106, 201:206, 301:306}; Delete; }{}
  EndIf
EndIf

// --- Physical Groups Selection by Position ---
e = 1e-5;
allCables[] = {};

For k In {0:2}
  x = xc[k]; y = yc[k];
  s_c[]      = Surface In BoundingBox{x-r_c-e,      y-r_c-e,      -e, x+r_c+e,      y+r_c+e,      e};
  s_sc_in[]  = Surface In BoundingBox{x-r_sc_in-e,  y-r_sc_in-e,  -e, x+r_sc_in+e,  y+r_sc_in+e,  e};
  s_ins[]    = Surface In BoundingBox{x-r_ins-e,    y-r_ins-e,    -e, x+r_ins+e,    y+r_ins+e,    e};
  s_sc_out[] = Surface In BoundingBox{x-r_sc_out-e, y-r_sc_out-e, -e, x+r_sc_out+e, y+r_sc_out+e, e};
  s_screen[] = Surface In BoundingBox{x-r_screen-e, y-r_screen-e, -e, x+r_screen+e, y+r_screen+e, e};
  s_sheath[] = Surface In BoundingBox{x-r_sheath-e, y-r_sheath-e, -e, x+r_sheath+e, y+r_sheath+e, e};

  If (Flag_Defect == 1 && k == 0)
    s_void[] = Surface In BoundingBox{xc0-r_void-e, yc0+d_void-r_void-e, -e, xc0+r_void+e, yc0+d_void+r_void+e, e};
    s_ins[] -= s_void[];
    Physical Surface(191) = {s_void[]}; // Defect void (air bubble)
  EndIf

  // Subtraction to form concentric annular rings
  s_sheath[] -= s_screen[];
  s_screen[] -= s_sc_out[];
  s_sc_out[] -= s_ins[];
  If (Flag_Defect == 1 && k == 0)
    s_sc_out[] -= s_void[];
  EndIf
  s_ins[]    -= s_sc_in[];
  s_sc_in[]  -= s_c[];

  // Physical Surfaces for each phase (0: Phase A, 1: Phase B, 2: Phase C)
  Physical Surface(101+k) = {s_c[]};      // Aluminium Cores: 101, 102, 103
  Physical Surface(111+k) = {s_sc_in[]};  // Inner Semicon:   111, 112, 113
  Physical Surface(121+k) = {s_ins[]};    // XLPE Insulation: 121, 122, 123
  Physical Surface(131+k) = {s_sc_out[]}; // Outer Semicon:   131, 132, 133
  Physical Surface(141+k) = {s_screen[]}; // Copper Screen:   141, 142, 143
  Physical Surface(151+k) = {s_sheath[]}; // PE Outer Sheath: 151, 152, 153

  allCables[] += {s_sheath[], s_screen[], s_sc_out[], s_ins[], s_sc_in[], s_c[]};
  If (Flag_Defect == 1 && k == 0)
    allCables[] += {s_void[]};
  EndIf

  // Grounded Screen Boundary Curves (at outer semicon / copper screen)
  c_screen[] = Curve In BoundingBox{x-r_screen-e, y-r_screen-e, -e, x+r_screen+e, y+r_screen+e, e};
  c_sc_out[] = Curve In BoundingBox{x-r_sc_out-e, y-r_sc_out-e, -e, x+r_sc_out+e, y+r_sc_out+e, e};
  c_screen[] -= c_sc_out[];
  Physical Curve(201+k) = {c_screen[]};   // Grounded Screen boundary: 201, 202, 203
EndFor

// Soil domain and surrounding boundaries
If (Flag_Soil == 1)
  allSurfs[] = Surface{:};
  s_soil[] = allSurfs[];
  s_soil[] -= allCables[];
  Physical Surface(300) = {s_soil[]};     // Soil domain

  // Outer boundaries
  c_ground[] = Curve In BoundingBox{-W_soil/2-e, -e, -e, W_soil/2+e, e, e};
  c_bottom[] = Curve In BoundingBox{-W_soil/2-e, -H_soil-e, -e, W_soil/2+e, -H_soil+e, e};
  c_left[]   = Curve In BoundingBox{-W_soil/2-e, -H_soil-e, -e, -W_soil/2+e, e, e};
  c_right[]  = Curve In BoundingBox{ W_soil/2-e, -H_soil-e, -e,  W_soil/2+e, e, e};

  Physical Curve(401) = {c_ground[]};                    // Ground surface (y = 0)
  Physical Curve(402) = {c_bottom[], c_left[], c_right[]}; // Far-field truncation boundary
EndIf

// --- Local Mesh Sizing ---
MeshSize{ PointsOf{ Surface{allCables[]}; } } = lc_cable;
If (Flag_Defect == 1)
  MeshSize{ PointsOf{ Surface{s_void[]}; } } = lc_void;
EndIf
If (Flag_Soil == 1)
  pts_far[] = PointsOf{ Curve{c_bottom[], c_left[], c_right[], c_ground[]}; };
  MeshSize{ pts_far[] } = lc_soil;
EndIf
