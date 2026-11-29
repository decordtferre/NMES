// =========================================================================
// Magnetic formulation for Section 5. The conducting medium, pipe filling
// and steel pipe wall are modelled as regions with zero net axial current.
// =========================================================================
// NMES 2026: 2D Magnetoquasistatic Formulation (a-v formulation)
// Adapted for NKT 33 kV XLPE-AL 1x240+50 mm² Cable (Section 3: Q3.1 - Q3.11)
// Laying conditions: cables in trefoil buried at depth = 1.0 m (ground at y = 0).
// Domain truncation: underground domain (R_inf <= 1.0 m, or rectangular soil box)
// =========================================================================

Include "Jacobian_Integration.pro";

// [Section 4] Parameters of sigma(T); unused when Flag_SigmaT = 0.
DefineConstant[
  Flag_SigmaT = {0, Choices{0="Constant sigma (linear)", 1="sigma(T) (nonlinear)"},
    Name "Model/4 Temperature-dependent conductivity"},
  alpha_Al = {0.00390, Name "Materials/4 Al temperature coefficient [1/K]"},
  alpha_Cu = {0.00386, Name "Materials/5 Cu temperature coefficient [1/K]"},
  T_ref    = {20.0,    Name "Materials/6 Reference temperature of sigma [C]"},
  TagT     = 77         // tag of the temperature field read with GmshRead
];

DefineConstant[
  // 1. Excitation & Frequency (Q3.1, Q3.10)
  Freq  = {50.0,  Name "Excitation/0 Frequency [Hz]"},
  I_rms = {450.0, Name "Excitation/1 RMS phase current [A]"},
  Pa = {0, Name "Excitation/2 Phase A angle [rad]"},
  Pb = {-2*Pi/3, Name "Excitation/3 Phase B angle [rad]"},
  Pc = {-4*Pi/3, Name "Excitation/4 Phase C angle [rad]"},

  // 2. Conductor & Bonding Models (Q3.2, Q3.3, Q3.9, Q3.11)
  Flag_ConductorModel = {0, Choices{0="Massive (eddy currents allowed)", 1="Stranded (uniform J)"}, Name "Model/0 Phase conductor model (Q3.2)"},
  Flag_Bonding        = {1, Choices{0="Single-point bonded (I_screen = 0)", 1="Solidly bonded (U_screen = 0)", 2="Open/Non-conducting screen"}, Name "Model/1 Screen bonding (Q3.3)"},
  Flag_SingleCable    = {0, Choices{0="3-phase system (3 cables)", 1="Single cable (Phase A only)"}, Name "Model/2 System configuration"},
  Flag_IncludeSemicon = {0, Choices{0="Neglect semicon conductivity", 1="Include semicon conductivity"}, Name "Model/3 Semicon simplification (Q3.4)"},

  // 3. FEM Order (Q3.5)
  Flag_Degree_a = {1, Choices{1="Order 1 (linear)", 2="Order 2 (quadratic)"}, Name "FEM/0 Order of magnetic vector potential a"},

  // 4. Material Properties (Q1.1 / Appendix C)
  sigma_Al   = {3.77e7, Name "Materials/0 Aluminium conductivity [S/m]"},
  sigma_Cu   = {5.99e7, Name "Materials/1 Copper screen conductivity [S/m]"},
  sigma_sc   = {2.0,    Name "Materials/2 Semicon conductivity [S/m]"},
  sigma_soil = {0.0,    Name "Materials/3 Soil conductivity [S/m]"},
  mur_Al = {1, Name "Magnetic materials/0 Aluminium relative permeability"},
  mur_Cu = {1, Name "Magnetic materials/1 Copper relative permeability"},
  mur_sc = {1, Name "Magnetic materials/2 Semiconductor relative permeability"},
  mur_XLPE = {1, Name "Magnetic materials/3 XLPE relative permeability"},
  mur_PE = {1, Name "Magnetic materials/4 PE relative permeability"},
  mur_soil = {1, Name "Magnetic materials/5 Medium relative permeability"},
  mur_fill = {1, Name "Magnetic materials/6 Pipe filling relative permeability"},
  mur_hdpe = {1, Name "Magnetic materials/7 HDPE pipe relative permeability"}
];
If (sigma_sc < 0 || sigma_soil < 0 || sigma_fill < 0 || sigma_pipe < 0 ||
    mur_Al <= 0 || mur_Cu <= 0 || mur_sc <= 0 || mur_XLPE <= 0 ||
    mur_PE <= 0 || mur_soil <= 0 || mur_fill <= 0 || mur_hdpe <= 0 || mur_pipe <= 0)
  Error["Conductivities must be non-negative and relative permeabilities positive"];
EndIf
If (Flag_Env == 3 && Flag_PipeSteel == 1 && sigma_pipe == 0)
  Error["A conducting steel pipe requires positive electrical conductivity"];
EndIf

Group {
  // Individual Physical Regions from magnetodynamic_formulation.geo
  Core_A   = Region[101];
  Core_B   = Region[102];
  Core_C   = Region[103];

  Screen_A = Region[141];
  Screen_B = Region[142];
  Screen_C = Region[143];

  Semicon_A = Region[{111, 131}];
  Semicon_B = Region[{112, 132}];
  Semicon_C = Region[{113, 133}];

  Ins_A = Region[{121, 151}];
  Ins_B = Region[{122, 152}];
  Ins_C = Region[{123, 153}];

  Soil    = Region[300];
  XLPE    = Region[{121, 122, 123}];
  PE      = Region[{151, 152, 153}];
  Bnd_Mag = Region[402];

  // [Section 5] Pipe filling and wall (empty unless Flag_Env = 3)
  Fill     = Region[{}];
  PipeWall = Region[{}];
  If (Flag_Env == 3)
    Fill     = Region[320];
    PipeWall = Region[330];
  EndIf

  // Armour and Pipe (Q3.8: absent for 33 kV unarmoured single-core cables)
  Armour  = Region[{}];
  Pipe    = Region[{}] ;
  // [Section 5] A steel pipe is a conductor; an HDPE pipe is not
  If (Flag_Env == 3 && Flag_PipeSteel == 1)
    Pipe = Region[{PipeWall}];
  EndIf
  // [Section 5] Conducting environment: medium and filling with sigma > 0
  EnvC = Region[{}];
  If (sigma_soil > 0)
    EnvC += Region[{Soil}];
  EndIf
  If (Flag_Env == 3 && sigma_fill > 0)
    EnvC += Region[{Fill}];
  EndIf

  If (Flag_SingleCable == 1)
    Cores   = Region[{Core_A}];
    Screens = Region[{Screen_A}];
    Semicon = Region[{Semicon_A}];
    Ins     = Region[{Ins_A}];
  Else
    Cores   = Region[{Core_A, Core_B, Core_C}];
    Screens = Region[{Screen_A, Screen_B, Screen_C}];
    Semicon = Region[{Semicon_A, Semicon_B, Semicon_C}];
    Ins     = Region[{Ins_A, Ins_B, Ins_C}];
  EndIf

  If (Flag_IncludeSemicon == 1 && sigma_sc > 0)
    EnvC += Region[{Semicon}];
  EndIf

  // Active conducting screens (if Flag_Bonding == 2, screens treated as non-conducting to isolate core losses)
  If (Flag_Bonding == 2)
    ActiveScreens = Region[{}];
  Else
    ActiveScreens = Region[{Screens}];
  EndIf

  // Conductor model selection (Q3.2: Massive vs. Stranded)
  If (Flag_ConductorModel == 0)
    // Massive conductors: eddy currents allowed in Cores and ActiveScreens
    DomainC_Mag      = Region[{Cores, ActiveScreens, EnvC, Pipe}];      // [Section 5] EnvC, Pipe
    DomainCWithI_Mag = Region[{Cores, ActiveScreens, EnvC, Pipe}];
    DomainS_Mag      = Region[{}];
  Else
    // Stranded phase conductors: uniform J in Cores; eddy currents only in ActiveScreens
    DomainC_Mag      = Region[{ActiveScreens, EnvC, Pipe}];             // [Section 5] EnvC, Pipe
    DomainCWithI_Mag = Region[{ActiveScreens, EnvC, Pipe}];
    DomainS_Mag      = Region[{Cores}];
  EndIf

  DomainS0_Mag = Region[{}]; // Unused (DomainS_Mag with Current_2D constraint is used)
  Domain_Mag   = Region[{Cores, Screens, Semicon, Ins, Soil, Fill, PipeWall}];  // [Section 5] Fill, PipeWall
}

Function {
  mu0 = 4.e-7 * Pi;
  nu[Cores] = 1. / (mu0 * mur_Al);
  nu[Screens] = 1. / (mu0 * mur_Cu);
  nu[Semicon] = 1. / (mu0 * mur_sc);
  nu[XLPE] = 1. / (mu0 * mur_XLPE);
  nu[PE] = 1. / (mu0 * mur_PE);
  nu[Soil] = 1. / (mu0 * mur_soil);
  nu[Fill] = 1. / (mu0 * mur_fill);
  If (Flag_Env == 3)
    If (Flag_PipeSteel == 1)
      nu[PipeWall] = 1. / (mu0 * mur_pipe);
    Else
      nu[PipeWall] = 1. / (mu0 * mur_hdpe);
    EndIf
  EndIf

  // [Section 4] sigma(T), eq. (12) of the assignment. With Flag_SigmaT = 1 the
  // temperature is read from the last thermal solution, loaded as Gmsh field
  // TagT by the magneto-thermal resolution. With Flag_SigmaT = 0 this is
  // exactly the original constant conductivity.
  If (Flag_SigmaT == 1)
    sigma[Cores]   = sigma_Al / (1 + alpha_Al * (ScalarField[XYZ[]]{TagT} - T_ref));
    sigma[Screens] = sigma_Cu / (1 + alpha_Cu * (ScalarField[XYZ[]]{TagT} - T_ref));
  Else
    sigma[Cores]   = sigma_Al;
    sigma[Screens] = sigma_Cu;
  EndIf
  sigma[Soil]    = sigma_soil;
  // [Section 5] filling and pipe wall
  If (Flag_Env == 3)
    sigma[Fill] = sigma_fill;
    If (Flag_PipeSteel == 1)
      sigma[PipeWall] = sigma_pipe;
    Else
      sigma[PipeWall] = 0.0;
    EndIf
  EndIf
  If (Flag_IncludeSemicon == 1)
    sigma[Semicon] = sigma_sc;
  Else
    sigma[Semicon] = 0.0;
  EndIf

  // Stranded conductor parameters (1 equivalent turn over core cross-section)
  Ns[Cores] = 1.0;
  Sc[Cores] = SurfaceArea[];

  // Source current density for optional DomainS0_Mag
  js0[DomainS0_Mag] = Vector[0.0, 0.0, 0.0];

  // Peak current phasors, balanced by default (Appendix A)
  I_peak = Sqrt[2.0] * I_rms;
  Ia_re = I_peak * Cos[Pa]; Ia_im = I_peak * Sin[Pa];
  Ib_re = I_peak * Cos[Pb]; Ib_im = I_peak * Sin[Pb];
  Ic_re = I_peak * Cos[Pc]; Ic_im = I_peak * Sin[Pc];
}

Constraint {
  // Far-field magnetic vector potential Dirichlet BC: n x a = 0 => az = 0
  { Name MagneticVectorPotential_2D;
    Case {
      { Region Bnd_Mag; Value 0.0; }
    }
  }

  // Imposed net currents (Phase cores + Single-point bonded screens)
  { Name Current_2D;
    Case {
      { Region Core_A; Value Complex[Ia_re, Ia_im]; }
      If (Flag_SingleCable == 0)
        { Region Core_B; Value Complex[Ib_re, Ib_im]; }
        { Region Core_C; Value Complex[Ic_re, Ic_im]; }
      EndIf

      // [Section 5] The medium, the filling and the pipe carry no net current
      If (sigma_soil > 0)
        { Region Soil; Value Complex[0.0, 0.0]; }
      EndIf
      If (Flag_Env == 3 && sigma_fill > 0)
        { Region Fill; Value Complex[0.0, 0.0]; }
      EndIf
      If (Flag_Env == 3 && Flag_PipeSteel == 1)
        { Region PipeWall; Value Complex[0.0, 0.0]; }
      EndIf
      If (Flag_IncludeSemicon == 1 && sigma_sc > 0)
        { Region Semicon; Value Complex[0.0, 0.0]; }
      EndIf

      // Single-point bonding: net axial current in each screen is zero (I_screen = 0)
      If (Flag_Bonding == 0)
        { Region Screen_A; Value Complex[0.0, 0.0]; }
        If (Flag_SingleCable == 0)
          { Region Screen_B; Value Complex[0.0, 0.0]; }
          { Region Screen_C; Value Complex[0.0, 0.0]; }
        EndIf
      EndIf
    }
  }

  // Imposed voltage per unit length (Solidly bonded screens: U_screen = 0)
  { Name Voltage_2D;
    Case {
      If (Flag_Bonding == 1)
        { Region Screen_A; Value Complex[0.0, 0.0]; }
        If (Flag_SingleCable == 0)
          { Region Screen_B; Value Complex[0.0, 0.0]; }
          { Region Screen_C; Value Complex[0.0, 0.0]; }
        EndIf
      EndIf
    }
  }
}

FunctionSpace {
  { Name Hcurl_a_Mag_2D; Type Form1P;
    BasisFunction {
      { Name se; NameOfCoef ae; Function BF_PerpendicularEdge;
        Support Domain_Mag; Entity NodesOf[ All ]; }
      If (Flag_Degree_a == 2)
        { Name se2; NameOfCoef ae2; Function BF_PerpendicularEdge_2E;
          Support Domain_Mag; Entity EdgesOf[ All ]; }
      EndIf
    }
    Constraint {
      { NameOfCoef ae;
        EntityType NodesOf; NameOfConstraint MagneticVectorPotential_2D; }
      If (Flag_Degree_a == 2)
        { NameOfCoef ae2;
          EntityType EdgesOf; NameOfConstraint MagneticVectorPotential_2D; }
      EndIf
    }
  }

  { Name Hregion_i_2D; Type Vector;
    BasisFunction {
      { Name sr; NameOfCoef ir; Function BF_RegionZ;
        Support DomainS_Mag; Entity DomainS_Mag; }
    }
    GlobalQuantity {
      { Name Is; Type AliasOf;        NameOfCoef ir; }
      { Name Us; Type AssociatedWith; NameOfCoef ir; }
    }
    Constraint {
      { NameOfCoef Us; EntityType Region; NameOfConstraint Voltage_2D; }
      { NameOfCoef Is; EntityType Region; NameOfConstraint Current_2D; }
    }
  }

  { Name Hregion_u_Mag_2D; Type Form1P;
    BasisFunction {
      { Name sr; NameOfCoef ur; Function BF_RegionZ;
        Support DomainC_Mag; Entity DomainC_Mag; }
    }
    GlobalQuantity {
      { Name U; Type AliasOf;        NameOfCoef ur; }
      { Name I; Type AssociatedWith; NameOfCoef ur; }
    }
    Constraint {
      { NameOfCoef U; EntityType Region; NameOfConstraint Voltage_2D; }
      { NameOfCoef I; EntityType Region; NameOfConstraint Current_2D; }
    }
  }
}

Formulation {
  { Name Magnetodynamic_a_2D; Type FemEquation;
    Quantity {
      { Name a;  Type Local; NameOfSpace Hcurl_a_Mag_2D; }

      // Massive conductors & screens
      { Name ur; Type Local;  NameOfSpace Hregion_u_Mag_2D; }
      { Name I;  Type Global; NameOfSpace Hregion_u_Mag_2D [I]; }
      { Name U;  Type Global; NameOfSpace Hregion_u_Mag_2D [U]; }

      // Stranded conductors
      { Name ir; Type Local;  NameOfSpace Hregion_i_2D; }
      { Name Us; Type Global; NameOfSpace Hregion_i_2D [Us]; }
      { Name Is; Type Global; NameOfSpace Hregion_i_2D [Is]; }
    }

    Equation {
      Galerkin { [ nu[] * Dof{d a}, {d a} ];
        In Domain_Mag; Jacobian Vol; Integration I1; }
      Galerkin { DtDof [ sigma[] * Dof{a}, {a} ];
        In DomainC_Mag; Jacobian Vol; Integration I1; }

      Galerkin { [ sigma[] * Dof{ur}, {a} ];
        In DomainC_Mag; Jacobian Vol; Integration I1; }
      Galerkin { DtDof [ sigma[] * Dof{a}, {ur} ];
        In DomainC_Mag; Jacobian Vol; Integration I1; }
      Galerkin { [ sigma[] * Dof{ur}, {ur} ];
        In DomainC_Mag; Jacobian Vol; Integration I1; }

      GlobalTerm { [ Dof{I}, {U} ]; In DomainCWithI_Mag; }

      Galerkin { [ -js0[], {a} ];
        In DomainS0_Mag; Jacobian Vol; Integration I1; }

      Galerkin { [ -Ns[]/Sc[] * Dof{ir}, {a} ];
        In DomainS_Mag; Jacobian Vol; Integration I1; }
      Galerkin { DtDof [ Ns[]/Sc[] * Dof{a}, {ir} ];
        In DomainS_Mag; Jacobian Vol; Integration I1; }

      Galerkin { [ Ns[]/Sc[] / sigma[] * Ns[]/Sc[] * Dof{ir}, {ir} ];
        In DomainS_Mag; Jacobian Vol; Integration I1; }
      GlobalTerm { [ Dof{Us}, {Is} ]; In DomainS_Mag; }
    }
  }
}

Resolution {
  { Name Magnetodynamics;
    System {
      { Name Sys_Mag; NameOfFormulation Magnetodynamic_a_2D;
        Type Complex; Frequency Freq; }
    }
    Operation {
      CreateDir["res"];
      InitSolution[Sys_Mag];
      Generate[Sys_Mag]; Solve[Sys_Mag]; SaveSolution[Sys_Mag];
      PostOperation[Mag_Maps];
      PostOperation[Mag_Global];
    }
  }
}

PostProcessing {
  { Name Magnetodynamic_a_2D; NameOfFormulation Magnetodynamic_a_2D;
    PostQuantity {
      { Name a;  Value { Term { [ {a} ];         In Domain_Mag; Jacobian Vol; } } }
      { Name az; Value { Term { [ CompZ[{a}] ];  In Domain_Mag; Jacobian Vol; } } }
      { Name b;  Value { Term { [ {d a} ];       In Domain_Mag; Jacobian Vol; } } }
      { Name bm; Value { Term { [ Norm[{d a}] ]; In Domain_Mag; Jacobian Vol; } } }

      // Total current density j (Appendix A eq. 8)
      { Name j; Value {
          Term { [ -sigma[] * (Dt[{a}] + {ur}) ]; In DomainC_Mag; Jacobian Vol; }
          Term { [ Ns[]/Sc[] * {ir} ];            In DomainS_Mag; Jacobian Vol; }
        } }
      { Name jz; Value {
          Term { [ CompZ[-sigma[] * (Dt[{a}] + {ur})] ]; In DomainC_Mag; Jacobian Vol; }
          Term { [ CompZ[Ns[]/Sc[] * {ir}] ];            In DomainS_Mag; Jacobian Vol; }
        } }
      { Name jm; Value {
          Term { [ Norm[-sigma[] * (Dt[{a}] + {ur})] ]; In DomainC_Mag; Jacobian Vol; }
          Term { [ Norm[Ns[]/Sc[] * {ir}] ];            In DomainS_Mag; Jacobian Vol; }
        } }

      // Time-averaged Joule loss density p = |j|^2 / (2*sigma) [W/m^3] (Appendix A eq. 9)
      { Name rhoj2; Value {
          Term { [ 0.5 * sigma[] * SquNorm[Dt[{a}] + {ur}] ];   In DomainC_Mag; Jacobian Vol; }
          Term { [ 0.5 / sigma[] * SquNorm[Ns[]/Sc[] * {ir}] ]; In DomainS_Mag; Jacobian Vol; }
        } }

      // Time-averaged Joule losses per unit length [W/m = kW/km] (Q3.8: conductors, sheaths, armour, pipe, environment)
      { Name JouleLosses; Value {
          Integral { [ 0.5 * sigma[] * SquNorm[Dt[{a}] + {ur}] ];   In DomainC_Mag; Jacobian Vol; Integration I1; }
          Integral { [ 0.5 / sigma[] * SquNorm[Ns[]/Sc[] * {ir}] ]; In DomainS_Mag; Jacobian Vol; Integration I1; }
        } }

      // Time-averaged magnetic energy per unit length [J/m]
      { Name MagEnergy; Value {
          Integral { [ 0.25 * nu[] * SquNorm[{d a}] ]; In Domain_Mag; Jacobian Vol; Integration I1; }
        } }

      // Global terminal voltage per unit length U [V/m] and net current I [A] (peak phasors)
      { Name U; Value {
          Term { [ {U} ];  In DomainC_Mag; }
          Term { [ {Us} ]; In DomainS_Mag; }
        } }
      { Name I; Value {
          Term { [ {I} ];  In DomainC_Mag; }
          Term { [ {Is} ]; In DomainS_Mag; }
        } }

      // Per-phase apparent resistance [Ohm/km] and inductance [mH/km]
      { Name R_per_km; Value {
          Term { [ -Re[{U}/{I}] * 1e3 ];  In DomainC_Mag; }
          Term { [ -Re[{Us}/{Is}] * 1e3 ]; In DomainS_Mag; }
        } }
      { Name mL_per_km; Value {
          Term { [ -1e6 * Im[{U}/{I}] / (2.0 * Pi * Freq) ];  In DomainC_Mag; }
          Term { [ -1e6 * Im[{Us}/{Is}] / (2.0 * Pi * Freq) ]; In DomainS_Mag; }
        } }
    }
  }
}

PostOperation {
  // 1. Field Maps (Q3.6, Q3.7)
  { Name Mag_Maps; NameOfPostProcessing Magnetodynamic_a_2D;
    Operation {
      Print[ az, OnElementsOf Domain_Mag,
        Name "Flux lines: Az [T m]", File "res/az.pos" ];
      Echo[Str["View[PostProcessing.NbViews-1].RangeType = 3;",
               "View[PostProcessing.NbViews-1].NbIso = 25;",
               "View[PostProcessing.NbViews-1].IntervalsType = 1;"
              ], File "res/maps.opt"];

      Print[ bm, OnElementsOf Domain_Mag,
        Name "|B| [T]", File "res/bm.pos" ];
      Echo[Str["View[PostProcessing.NbViews-1].RangeType = 3;",
               "View[PostProcessing.NbViews-1].ShowTime = 0;",
               "View[PostProcessing.NbViews-1].IntervalsType = 2;"
              ], File "res/maps.opt"];

      Print[ jm, OnElementsOf Region[{DomainC_Mag, DomainS_Mag}],
        Name "|J| [A/m^2]", File "res/jm.pos" ];
      Echo[Str["View[PostProcessing.NbViews-1].RangeType = 3;",
               "View[PostProcessing.NbViews-1].ShowTime = 0;",
               "View[PostProcessing.NbViews-1].IntervalsType = 2;"
              ], File "res/maps.opt"];

      Print[ jz, OnElementsOf Region[{DomainC_Mag, DomainS_Mag}],
        Name "Jz [A/m^2]", File "res/jz.pos" ];
      Echo[Str["View[PostProcessing.NbViews-1].RangeType = 3;",
               "View[PostProcessing.NbViews-1].IntervalsType = 2;"
              ], File "res/maps.opt"];

      Print[ rhoj2, OnElementsOf Region[{DomainC_Mag, DomainS_Mag}],
        Name "Joule loss density [W/m^3]", File "res/rhoj2.pos" ];
      Echo[Str["View[PostProcessing.NbViews-1].RangeType = 3;",
               "View[PostProcessing.NbViews-1].ShowTime = 0;",
               "View[PostProcessing.NbViews-1].IntervalsType = 2;"
              ], File "res/maps.opt"];
    }
  }

  // 2. Global Quantities: Losses (Q3.8), R_AC (Q3.9), L (Q3.10), Screen I/U (Q3.3)
  po  = "{01Losses (Q3.8) [kW/km]/";
  po2 = "{02Per-unit-length R & L (Q3.9, Q3.10)/";
  po3 = "{03Screen global quantities (Q3.3)/";
  { Name Mag_Global; NameOfPostProcessing Magnetodynamic_a_2D;
    Operation {
      // Q3.8 Time-averaged Joule losses in each conducting part [W/m = kW/km]
      Print[ JouleLosses[Region[{DomainC_Mag, DomainS_Mag, Semicon, Soil}]], OnGlobal, Format Table,
        SendToServer StrCat[po, "0Total conducting domain"],
        Units "kW/km", File "res/losses_total.dat" ];

      // 1. Conductors (all Al cores & individual phases)
      Print[ JouleLosses[Cores], OnGlobal, Format Table,
        SendToServer StrCat[po, "1Conductors (all Al cores)"],
        Units "kW/km", File "res/losses_conductors.dat" ];
      Print[ JouleLosses[Cores], OnGlobal, Format Table,
        File "res/losses_cores.dat" ];

      Print[ JouleLosses[Core_A], OnGlobal, Format Table,
        SendToServer StrCat[po, "1aConductor Phase A"],
        Units "kW/km", File "res/losses_coreA.dat" ];

      If (Flag_SingleCable == 0)
        Print[ JouleLosses[Core_B], OnGlobal, Format Table,
          SendToServer StrCat[po, "1bConductor Phase B"],
          Units "kW/km", File "res/losses_coreB.dat" ];
        Print[ JouleLosses[Core_C], OnGlobal, Format Table,
          SendToServer StrCat[po, "1cConductor Phase C"],
          Units "kW/km", File "res/losses_coreC.dat" ];
      EndIf

      // 2. Sheaths / Screens (all Cu screens & individual phases)
      If (Flag_Bonding != 2)
        Print[ JouleLosses[ActiveScreens], OnGlobal, Format Table,
          SendToServer StrCat[po, "2Sheaths (all Cu screens)"],
          Units "kW/km", File "res/losses_sheaths.dat" ];
        Print[ JouleLosses[ActiveScreens], OnGlobal, Format Table,
          File "res/losses_screens.dat" ];

        Print[ JouleLosses[Screen_A], OnGlobal, Format Table,
          SendToServer StrCat[po, "2aSheath Phase A"],
          Units "kW/km", File "res/losses_screenA.dat" ];

        If (Flag_SingleCable == 0)
          Print[ JouleLosses[Screen_B], OnGlobal, Format Table,
            SendToServer StrCat[po, "2bSheath Phase B"],
            Units "kW/km", File "res/losses_screenB.dat" ];
          Print[ JouleLosses[Screen_C], OnGlobal, Format Table,
            SendToServer StrCat[po, "2cSheath Phase C"],
            Units "kW/km", File "res/losses_screenC.dat" ];
        EndIf
      EndIf

      // 3. Armour (absent for 33 kV unarmoured single-core cables: 0 kW/km)
      Print[ JouleLosses[Armour], OnGlobal, Format Table,
        SendToServer StrCat[po, "3Armour (unarmoured)"],
        Units "kW/km", File "res/losses_armour.dat" ];

      // 4. Pipe (absent for single-core cable: 0 kW/km)
      Print[ JouleLosses[Pipe], OnGlobal, Format Table,
        SendToServer StrCat[po, "4Pipe (no pipe)"],
        Units "kW/km", File "res/losses_pipe.dat" ];

      // 5. Environment (Soil domain)
      Print[ JouleLosses[Soil], OnGlobal, Format Table,
        SendToServer StrCat[po, "5Environment (soil)"],
        Units "kW/km", File "res/losses_environment.dat" ];
      // [Section 5] Filling of the pipe (sea water when flooded)
      Print[ JouleLosses[Fill], OnGlobal, Format Table,
        SendToServer StrCat[po, "5bPipe filling"],
        Units "kW/km", File "res/losses_fill.dat" ];

      // 6. Semiconducting layers
      Print[ JouleLosses[Semicon], OnGlobal, Format Table,
        SendToServer StrCat[po, "6Semiconducting layers"],
        Units "kW/km", File "res/losses_semicon.dat" ];

      // Per-phase AC resistance [Ohm/km] & inductance [mH/km] (Q3.9, Q3.10)
      Print[ R_per_km, OnRegion Core_A, Format Table,
        SendToServer StrCat[po2, "0R_phaseA"],
        Units "Ohm/km", File "res/R_A.dat" ];
      Print[ mL_per_km, OnRegion Core_A, Format Table,
        SendToServer StrCat[po2, "1L_phaseA"],
        Units "mH/km", File "res/L_A.dat" ];

      If (Flag_SingleCable == 0)
        Print[ R_per_km, OnRegion Core_B, Format Table,
          SendToServer StrCat[po2, "0R_phaseB"],
          Units "Ohm/km", File "res/R_B.dat" ];
        Print[ R_per_km, OnRegion Core_C, Format Table,
          SendToServer StrCat[po2, "0R_phaseC"],
          Units "Ohm/km", File "res/R_C.dat" ];

        Print[ mL_per_km, OnRegion Core_B, Format Table,
          SendToServer StrCat[po2, "1L_phaseB"],
          Units "mH/km", File "res/L_B.dat" ];
        Print[ mL_per_km, OnRegion Core_C, Format Table,
          SendToServer StrCat[po2, "1L_phaseC"],
          Units "mH/km", File "res/L_C.dat" ];
      EndIf

      // Total magnetic energy [J/m] (for L_pos = 2*W_m / (3*I_rms^2))
      Print[ MagEnergy[Domain_Mag], OnGlobal, Format Table,
        SendToServer StrCat[po2, "2Magnetic energy W_m"],
        Units "J/m", File "res/mag_energy.dat" ];

      // Screen net current [A] and induced voltage [V/m] (Q3.3)
      If (Flag_Bonding != 2)
        Print[ I, OnRegion Screen_A, Format Table,
          SendToServer StrCat[po3, "0I_screenA"],
          Units "A", File "res/I_screenA.dat" ];
        Print[ U, OnRegion Screen_A, Format Table,
          SendToServer StrCat[po3, "1U_screenA"],
          Units "V/m", File "res/U_screenA.dat" ];
      EndIf
    }
  }
}