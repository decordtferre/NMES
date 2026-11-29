// magnetothermal.geo -- one mesh for the coupled magneto-thermal model.
//
// The cable geometry and its physical tags are built exactly as in the
// Section 3 file (section3/magnetodynamic_formulation.geo),
// so their formulation runs on this mesh unchanged. Added for Section 4:
//   * a thermal soil rectangle around the EM circle, ground surface at y = 0;
//   * a growing mesh size in the soil.
//
// Physical surfaces (k = 0,1,2 = phases A,B,C):
//   101+k Al core   111+k conductor screen   121+k XLPE   131+k insulation screen
//   141+k Cu screen 151+k PE sheath   300 soil inside the EM circle
//   310 soil outside the EM circle (thermal only)
// Physical curves:
//   402 EM circle (a = 0)   410 ground surface   411 lateral sides   412 bottom

SetFactory("OpenCASCADE");
Include "mt_data.pro";

Geometry.Tolerance = 1e-9;
Mesh.Algorithm = 6;
Mesh.MeshSizeMax = lc_box*MeshFactor;
Mesh.MeshSizeExtendFromBoundary = 1;

// Section 3 element sizes (Section 3, Q3.5), scaled by the global factor
lc_core   = 0.0015*MeshFactor;
lc_screen = 0.0008*MeshFactor;
lc_ins    = 0.0025*MeshFactor;
lc_far    = 0.0500*MeshFactor;

// --- Cable centres: equilateral trefoil, centroid at (0, -depth) ---------------
s = 2.0*r_sheath + gap;
n_cables = 3;
xc[] = {0.0, -s/2.0, s/2.0};
yc[] = {-depth + s/Sqrt(3.0), -depth - s/(2.0*Sqrt(3.0)), -depth - s/(2.0*Sqrt(3.0))};

// --- Concentric disks for each cable (same construction as Section 3) ---------
surf_list[] = {};
For k In {0:n_cables-1}
  b = 100*(k + 1);
  Disk(b+1) = {xc[k], yc[k], 0, r_sheath};
  Disk(b+2) = {xc[k], yc[k], 0, r_screen};
  Disk(b+3) = {xc[k], yc[k], 0, r_sc_out};
  Disk(b+4) = {xc[k], yc[k], 0, r_ins};
  Disk(b+5) = {xc[k], yc[k], 0, r_sc_in};
  Disk(b+6) = {xc[k], yc[k], 0, r_c};
  surf_list[] += {b+1:b+6};
EndFor

// --- EM circle and thermal rectangle -------------------------------------------
If (R_inf >= depth)
  Error("R_inf must be smaller than the depth, so the EM circle stays below ground");
EndIf
Disk(1) = {0.0, -depth, 0, R_inf};
Rectangle(2) = {-W_th/2.0, -H_th, 0, W_th, H_th};
surf_list[] += {1, 2};

BooleanFragments{ Surface{surf_list[]}; Delete; }{}
SyncModel;

// --- Physical groups by position (as in Section 3) ----------------------------
e = 1e-5;
allCables[] = {}; allCores[] = {}; allScreens[] = {};
For k In {0:n_cables-1}
  x = xc[k]; y = yc[k];
  s_c[]      = Surface In BoundingBox{x-r_c-e,      y-r_c-e,      -e, x+r_c+e,      y+r_c+e,      e};
  s_sc_in[]  = Surface In BoundingBox{x-r_sc_in-e,  y-r_sc_in-e,  -e, x+r_sc_in+e,  y+r_sc_in+e,  e};
  s_ins[]    = Surface In BoundingBox{x-r_ins-e,    y-r_ins-e,    -e, x+r_ins+e,    y+r_ins+e,    e};
  s_sc_out[] = Surface In BoundingBox{x-r_sc_out-e, y-r_sc_out-e, -e, x+r_sc_out+e, y+r_sc_out+e, e};
  s_screen[] = Surface In BoundingBox{x-r_screen-e, y-r_screen-e, -e, x+r_screen+e, y+r_screen+e, e};
  s_sheath[] = Surface In BoundingBox{x-r_sheath-e, y-r_sheath-e, -e, x+r_sheath+e, y+r_sheath+e, e};
  s_sheath[] -= s_screen[];
  s_screen[] -= s_sc_out[];
  s_sc_out[] -= s_ins[];
  s_ins[]    -= s_sc_in[];
  s_sc_in[]  -= s_c[];
  Physical Surface(101+k) = {s_c[]};
  Physical Surface(111+k) = {s_sc_in[]};
  Physical Surface(121+k) = {s_ins[]};
  Physical Surface(131+k) = {s_sc_out[]};
  Physical Surface(141+k) = {s_screen[]};
  Physical Surface(151+k) = {s_sheath[]};
  allCores[]   += {s_c[]};
  allScreens[] += {s_screen[]};
  allCables[]  += {s_sheath[], s_screen[], s_sc_out[], s_ins[], s_sc_in[], s_c[]};
EndFor

// Soil inside the EM circle (300) and outside it (310)
inDisk[] = Surface In BoundingBox{-R_inf-e, -depth-R_inf-e, -e, R_inf+e, -depth+R_inf+e, e};
soilEM[] = inDisk[];
soilEM[] -= allCables[];
Physical Surface(300) = {soilEM[]};
soilTh[] = Surface{:};
soilTh[] -= inDisk[];
Physical Surface(310) = {soilTh[]};

// EM circle: curves inside the circle's box, minus the cable curves
cIn[] = Curve In BoundingBox{-R_inf-e, -depth-R_inf-e, -e, R_inf+e, -depth+R_inf+e, e};
cCab[] = Boundary{ Surface{allCables[]}; };
cCab[] = Abs(cCab[]);
cIn[] -= cCab[];
Physical Curve(402) = {cIn[]};

// Outer boundaries of the thermal rectangle
cTop[]  = Curve In BoundingBox{-W_th/2-e, -e, -e, W_th/2+e, e, e};
cBot[]  = Curve In BoundingBox{-W_th/2-e, -H_th-e, -e, W_th/2+e, -H_th+e, e};
cLeft[] = Curve In BoundingBox{-W_th/2-e, -H_th-e, -e, -W_th/2+e, e, e};
cRight[]= Curve In BoundingBox{W_th/2-e, -H_th-e, -e, W_th/2+e, e, e};
Physical Curve(410) = {cTop[]};
Physical Curve(411) = {cLeft[], cRight[]};
Physical Curve(412) = {cBot[]};

// --- Mesh sizes ------------------------------------------------------------------
// Inside the cables: the Section 3 sizes. Outside: grows linearly with the
// distance to the trefoil, up to lc_box.
MeshSize{ PointsOf{ Surface{allCables[]}; } }  = lc_ins;
MeshSize{ PointsOf{ Surface{allScreens[]}; } } = lc_screen;
MeshSize{ PointsOf{ Surface{allCores[]}; } }   = lc_core;
MeshSize{ PointsOf{ Curve{cIn[]}; } }          = lc_far;
MeshSize{ PointsOf{ Curve{cTop[], cBot[], cLeft[], cRight[]}; } } = lc_box*MeshFactor;

Field[1] = MathEval;
Field[1].F = Sprintf("%.10g + %.10g*max(0, sqrt(x*x + (y + %.10g)^2) - %.10g)",
                     lc_ins, growth*MeshFactor, depth, s);
Field[2] = MathEval;
Field[2].F = Sprintf("%.10g", lc_box*MeshFactor);
Field[3] = Min;
Field[3].FieldsList = {1, 2};
Background Field = 3;
Mesh.MeshSizeFromPoints = 1;
