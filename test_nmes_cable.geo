SetFactory("OpenCASCADE");

// ============================================================
// Parameters: 33 kV XLPE-AL 1x240+50 mm² from NKT Datasheet
// ============================================================
DefineConstant[
  // Conductor: 240 mm² solid aluminium -> d = 17.0 mm
  r_c       = {0.0085,  Name "Cable/0 Conductor radius [m]"},
  // Inner semicon: 0.8 mm thickness -> r = 8.5 + 0.8 = 9.3 mm
  r_sc_in   = {0.0093,  Name "Cable/1 Inner semicon radius [m]"},
  // XLPE insulation: 8.0 mm thickness -> r = 9.3 + 8.0 = 17.3 mm (d = 34.6 mm)
  r_ins     = {0.0173,  Name "Cable/2 Insulation radius [m]"},
  // Outer semicon: 0.8 mm thickness -> r = 17.3 + 0.8 = 18.1 mm
  r_sc_out  = {0.0181,  Name "Cable/3 Outer semicon radius [m]"},
  // Copper screen: d = 40.3 mm -> r = 20.15 mm
  r_screen  = {0.02015, Name "Cable/4 Copper screen radius [m]"},
  // Outer PE sheath: d = 45.5 mm -> r = 22.75 mm (thickness 2.3 mm)
  r_sheath  = {0.02275, Name "Cable/5 Outer sheath radius [m]"},

  // Laying parameters from datasheet
  gap       = {0.0005,  Name "Laying/0 Gap between cables [m]"},
  depth     = {1.0,     Name "Laying/1 Burial depth (center of trefoil) [m]"},
  W_soil    = {4.0,     Name "Domain/0 Soil domain width [m]"},
  H_soil    = {3.0,     Name "Domain/1 Soil domain depth [m]"},

  // Switches
  Flag_Soil   = {1, Choices{0="Cables only", 1="Cables + Ground 1m deep"}, Name "Model/0 Include ground domain?"},
  Flag_Defect = {0, Choices{0="Healthy cable", 1="With gas void in XLPE"}, Name "Model/1 Include defect in insulation?"},
  r_void      = {0.0010, Name "Defect/0 Void radius [m]"},
  d_void      = {0.0133, Name "Defect/1 Void radial distance from center [m]"},

  // Mesh size controls
  lc_cable  = {0.0015, Name "Mesh/0 Cable elements [m]"},
  lc_soil   = {0.05,   Name "Mesh/1 Soil far-field [m]"},
  lc_void   = {0.0002, Name "Mesh/2 Defect elements [m]"}
];

// Trefoil center coordinates
// Centered at (0, -depth)
s = 2*r_sheath + gap; // centre-to-centre distance
xc0 = 0.0;             yc0 = -depth + s/Sqrt(3);
xc1 = -s/2.0;          yc1 = -depth - s/(2.0*Sqrt(3));
xc2 =  s/2.0;          yc2 = -depth - s/(2.0*Sqrt(3));

xc = {xc0, xc1, xc2};
yc = {yc0, yc1, yc2};

// Create concentric disks for each cable
For k In {0:2}
  b = 100*(k+1);
  Disk(b+1) = {xc[k], yc[k], 0, r_sheath};
  Disk(b+2) = {xc[k], yc[k], 0, r_screen};
  Disk(b+3) = {xc[k], yc[k], 0, r_sc_out};
  Disk(b+4) = {xc[k], yc[k], 0, r_ins};
  Disk(b+5) = {xc[k], yc[k], 0, r_sc_in};
  Disk(b+6) = {xc[k], yc[k], 0, r_c};
EndFor

// Optional defect (gas void) in cable 0 insulation
If (Flag_Defect == 1)
  Disk(999) = {xc0, yc0 + d_void, 0, r_void};
EndIf

// Soil domain (ground surface at y = 0, extends to y = -H_soil, x in [-W_soil/2, W_soil/2])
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

