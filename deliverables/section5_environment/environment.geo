// environment.geo -- one mesh per environment for Section 5 (additional
// investigation: a submarine cable buried in the seabed, laid in water, or in a pipe).
//
// The cables and their physical tags are those of Section 4 (and Section 3), so the
// same formulations run on it. What changes with Flag_Env (env_data.pro):
//   0, 1  buried: EM circle + thermal rectangle, as in Section 4
//   2     in water: EM circle only; the thermal domain is the cables themselves
//   3     in a pipe buried in the seabed: as 1, plus the pipe wall and its filling
//
// Physical surfaces (k = 0,1,2 = phases A,B,C):
//   101+k Al core   111+k conductor screen   121+k XLPE   131+k insulation screen
//   141+k Cu screen 151+k PE sheath
//   300 medium inside the EM circle (soil, sediment or water)
//   310 soil or sediment outside the EM circle (thermal only; not in water)
//   320 filling of the pipe (air or water)   330 pipe wall
// Physical curves:
//   402 EM circle (a = 0)   410 ground surface or seabed   411 sides   412 bottom
//   420 outer surface of the three PE sheaths   421 pipe inner wall   422 pipe outer wall

SetFactory("OpenCASCADE");
Include "env_data.pro";

Geometry.Tolerance = 1e-9;
Mesh.Algorithm = 6;
Mesh.MeshSizeMax = lc_box*MeshFactor;
Mesh.MeshSizeExtendFromBoundary = 1;

lc_core   = 0.0015*MeshFactor;
lc_screen = 0.0008*MeshFactor;
lc_ins    = 0.0025*MeshFactor;
lc_far    = 0.0500*MeshFactor;
// Pipe wall: steel needs elements well below its skin depth (about 2 mm)
lc_pipe   = (Flag_PipeSteel ? 0.0008 : 0.0025)*MeshFactor;

Flag_Pipe  = (Flag_Env == 3);
Flag_Water = (Flag_Env == 2);

// --- Cable centres: equilateral trefoil, centroid at (0, -depth) ---------------
s = 2.0*r_sheath + gap;
n_cables = 3;
xc[] = {0.0, -s/2.0, s/2.0};
yc[] = {-depth + s/Sqrt(3.0), -depth - s/(2.0*Sqrt(3.0)), -depth - s/(2.0*Sqrt(3.0))};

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

// --- Pipe around the trefoil ---------------------------------------------------------
r_trefoil = s/Sqrt(3.0) + r_sheath;          // radius of the circle around the trefoil
If (Flag_Pipe)
  If (r_pipe_in < r_trefoil + 0.5e-3)
    Error("The pipe (inner radius %g m) is too small for the trefoil (%g m)", r_pipe_in, r_trefoil);
  EndIf
  If (R_pipe_out >= R_inf)
    Error("The pipe must fit inside the EM circle");
  EndIf
  Disk(10) = {0.0, -depth, 0, r_pipe_in};
  Disk(11) = {0.0, -depth, 0, R_pipe_out};
  surf_list[] += {10, 11};
EndIf

// --- EM circle and, except in water, the thermal rectangle ---------------------------
If (R_inf >= depth)
  Error("R_inf must be smaller than the depth, so the EM circle stays below ground");
EndIf
Disk(1) = {0.0, -depth, 0, R_inf};
surf_list[] += {1};
If (!Flag_Water)
  Rectangle(2) = {-W_th/2.0, -H_th, 0, W_th, H_th};
  surf_list[] += {2};
EndIf

BooleanFragments{ Surface{surf_list[]}; Delete; }{}
SyncModel;

// --- Physical groups by position ------------------------------------------------------
e = 1e-5;
allCables[] = {}; allCores[] = {}; allScreens[] = {}; cSheath[] = {};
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
  // outer surface of the sheath: curves in the sheath's box, minus those of the screen
  cs[] = Curve In BoundingBox{x-r_sheath-e, y-r_sheath-e, -e, x+r_sheath+e, y+r_sheath+e, e};
  ci[] = Curve In BoundingBox{x-r_screen-e, y-r_screen-e, -e, x+r_screen+e, y+r_screen+e, e};
  cs[] -= ci[];
  cSheath[] += cs[];
EndFor
Physical Curve(420) = {cSheath[]};
cCab[] = Boundary{ Surface{allCables[]}; };
cCab[] = Abs(cCab[]);

inPipe[] = {}; wall[] = {}; cPipeIn[] = {}; cPipeOut[] = {};
If (Flag_Pipe)
  inPipe[] = Surface In BoundingBox{-r_pipe_in-e, -depth-r_pipe_in-e, -e, r_pipe_in+e, -depth+r_pipe_in+e, e};
  wall[]   = Surface In BoundingBox{-R_pipe_out-e, -depth-R_pipe_out-e, -e, R_pipe_out+e, -depth+R_pipe_out+e, e};
  wall[]  -= inPipe[];
  fill[]   = inPipe[];
  fill[]  -= allCables[];
  Physical Surface(320) = {fill[]};
  Physical Surface(330) = {wall[]};
  cPipeIn[]  = Curve In BoundingBox{-r_pipe_in-e, -depth-r_pipe_in-e, -e, r_pipe_in+e, -depth+r_pipe_in+e, e};
  cPipeIn[] -= cCab[];
  cPipeOut[] = Curve In BoundingBox{-R_pipe_out-e, -depth-R_pipe_out-e, -e, R_pipe_out+e, -depth+R_pipe_out+e, e};
  cPipeOut[] -= cPipeIn[];
  cPipeOut[] -= cCab[];
  Physical Curve(421) = {cPipeIn[]};
  Physical Curve(422) = {cPipeOut[]};
EndIf

// Medium inside the EM circle (300) and outside it (310)
inDisk[] = Surface In BoundingBox{-R_inf-e, -depth-R_inf-e, -e, R_inf+e, -depth+R_inf+e, e};
medEM[] = inDisk[];
medEM[] -= allCables[];
medEM[] -= inPipe[];
medEM[] -= wall[];
Physical Surface(300) = {medEM[]};
If (!Flag_Water)
  medTh[] = Surface{:};
  medTh[] -= inDisk[];
  Physical Surface(310) = {medTh[]};
EndIf

// EM circle: curves inside the circle's box, minus the cable and pipe curves
cIn[] = Curve In BoundingBox{-R_inf-e, -depth-R_inf-e, -e, R_inf+e, -depth+R_inf+e, e};
cIn[] -= cCab[];
cIn[] -= cPipeIn[];
cIn[] -= cPipeOut[];
Physical Curve(402) = {cIn[]};

If (!Flag_Water)
  cTop[]  = Curve In BoundingBox{-W_th/2-e, -e, -e, W_th/2+e, e, e};
  cBot[]  = Curve In BoundingBox{-W_th/2-e, -H_th-e, -e, W_th/2+e, -H_th+e, e};
  cLeft[] = Curve In BoundingBox{-W_th/2-e, -H_th-e, -e, -W_th/2+e, e, e};
  cRight[]= Curve In BoundingBox{W_th/2-e, -H_th-e, -e, W_th/2+e, e, e};
  Physical Curve(410) = {cTop[]};
  Physical Curve(411) = {cLeft[], cRight[]};
  Physical Curve(412) = {cBot[]};
  MeshSize{ PointsOf{ Curve{cTop[], cBot[], cLeft[], cRight[]}; } } = lc_box*MeshFactor;
EndIf

// --- Mesh sizes --------------------------------------------------------------------------
MeshSize{ PointsOf{ Surface{allCables[]}; } }  = lc_ins;
MeshSize{ PointsOf{ Surface{allScreens[]}; } } = lc_screen;
MeshSize{ PointsOf{ Surface{allCores[]}; } }   = lc_core;
MeshSize{ PointsOf{ Curve{cIn[]}; } }          = lc_far;

Field[1] = MathEval;
Field[1].F = Sprintf("%.10g + %.10g*max(0, sqrt(x*x + (y + %.10g)^2) - %.10g)",
                     lc_ins, growth*MeshFactor, depth, s);
Field[2] = MathEval;
Field[2].F = Sprintf("%.10g", lc_box*MeshFactor);
fl[] = {1, 2};
If (Flag_Pipe)
  Field[4] = MathEval;
  Field[4].F = Sprintf("%.10g", lc_pipe);
  Field[5] = Restrict;
  Field[5].InField = 4;
  Field[5].SurfacesList = {wall[]};
  Field[5].CurvesList = {cPipeIn[], cPipeOut[]};
  fl[] += {5};
EndIf
Field[3] = Min;
Field[3].FieldsList = {fl[]};
Background Field = 3;
Mesh.MeshSizeFromPoints = 1;
