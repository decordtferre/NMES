
Include "Jacobian_Integration.pro";

// ============================================================
// 1. Group Definitions (Koppeling met Physical tags uit Gmsh)
// ============================================================
Group {
  // Cores (Aluminium conductors)
  Domain_Core0 = Region[ 101 ];
  Domain_Core1 = Region[ 102 ];
  Domain_Core2 = Region[ 103 ];
  Domain_Cores = Region[ {Domain_Core0, Domain_Core1, Domain_Core2} ];

  // Inner semiconductors
  Domain_ScIn0 = Region[ 111 ];
  Domain_ScIn1 = Region[ 112 ];
  Domain_ScIn2 = Region[ 113 ];
  Domain_ScIn  = Region[ {Domain_ScIn0, Domain_ScIn1, Domain_ScIn2} ];

  // XLPE Insulation
  Domain_Ins0  = Region[ 121 ];
  Domain_Ins1  = Region[ 122 ];
  Domain_Ins2  = Region[ 123 ];
  Domain_Ins   = Region[ {Domain_Ins0, Domain_Ins1, Domain_Ins2} ];

  // Outer semiconductors
  Domain_ScOut0 = Region[ 131 ];
  Domain_ScOut1 = Region[ 132 ];
  Domain_ScOut2 = Region[ 133 ];
  Domain_ScOut  = Region[ {Domain_ScOut0, Domain_ScOut1, Domain_ScOut2} ];

  // Optional Defect in Cable 0
  Domain_Defect = Region[ 191 ];

  // Individual Phase domains
  Domain_Phase0 = Region[ {Domain_Core0, Domain_ScIn0, Domain_Ins0, Domain_ScOut0, Domain_Defect} ];
  Domain_Phase1 = Region[ {Domain_Core1, Domain_ScIn1, Domain_Ins1, Domain_ScOut1} ];
  Domain_Phase2 = Region[ {Domain_Core2, Domain_ScIn2, Domain_Ins2, Domain_ScOut2} ];

  // Full active electrodynamic domain
  Domain_Ele = Region[ {Domain_Phase0, Domain_Phase1, Domain_Phase2} ];

  // Grounded Screen Boundaries
  Bnd_Screen0 = Region[ 201 ];
  Bnd_Screen1 = Region[ 202 ];
  Bnd_Screen2 = Region[ 203 ];
  Bnd_GroundedScreen = Region[ {Bnd_Screen0, Bnd_Screen1, Bnd_Screen2} ];

  DomainDummy = Region[ {Domain_Core0} ];
}

// ============================================================
// 2. Material & Electrical Functions
// ============================================================
Function {
  eps0 = 8.854187817e-12;

  // Relative permittivities
  epsilon[ Domain_Cores ]  = 1.0 * eps0;
  epsilon[ Domain_ScIn ]   = 10.0 * eps0;
  epsilon[ Domain_Ins ]    = 2.3 * eps0;
  epsilon[ Domain_ScOut ]  = 10.0 * eps0;
  epsilon[ Domain_Defect ] = 1.0 * eps0; // Gas void (air: eps_r = 1.0)

  // Conductivities [S/m]
  sigma[ Domain_Cores ]  = 3.30e7;  // Aluminium at 20°C
  sigma[ Domain_ScIn ]   = 1.0;     // Semiconductor
  sigma[ Domain_Ins ]    = 1.0e-14; // XLPE insulation
  sigma[ Domain_ScOut ]  = 1.0;     // Semiconductor
  sigma[ Domain_Defect ] = 1.0e-15; // Gas void

  Freq = 50.0;
  omega = 2 * Pi * Freq;

  // 33 kV rated line-to-line RMS voltage:
  // Phase-to-ground RMS = 33000 / Sqrt(3) = 19052.56 V
  // Phase-to-ground peak amplitude:
  V0 = (33000.0 / Sqrt[3]) * Sqrt[2];

  Pa = 0.0;
  Pb = -2*Pi/3;
  Pc =  2*Pi/3;

  // Dimensions for post-processing radial cut
  r_c       = 0.0085;
  r_sc_in   = 0.0093;
  r_ins     = 0.0173;
  r_sc_out  = 0.0181;
  r_screen  = 0.02015;
  r_sheath  = 0.02275;
  gap       = 0.0005;
  depth     = 1.0;
  s         = 2*r_sheath + gap;
  yc0       = -depth + s/Sqrt[3]; // Y center of Phase 0 (-0.9734418876)

  Flag_Degree_v = 1;
}

// ============================================================
// 3. Boundary Conditions (Dirichlet Constraints)
// ============================================================
Constraint {
  { Name ElectricScalarPotential; Type Assign;
    Case {
      { Region Domain_Core0; Value Complex[ V0 * Cos[Pa], V0 * Sin[Pa] ]; }
      { Region Domain_Core1; Value Complex[ V0 * Cos[Pb], V0 * Sin[Pb] ]; }
      { Region Domain_Core2; Value Complex[ V0 * Cos[Pc], V0 * Sin[Pc] ]; }
      { Region Bnd_GroundedScreen; Value Complex[ 0, 0 ]; }
    }
  }

  { Name ZeroElectricScalarPotential; Type Assign;
    Case {
      { Region Bnd_GroundedScreen; Value Complex[ 0, 0 ]; }
    }
  }
}

// ============================================================
// 4. Function Space
// ============================================================
FunctionSpace {
  { Name Hgrad_v_Ele; Type Form0;
    BasisFunction {
      { Name sn; NameOfCoef vn; Function BF_Node;
        Support Domain_Ele; Entity NodesOf[ All ]; }
      If (Flag_Degree_v == 2)
        { Name sn2; NameOfCoef vn2; Function BF_Node_2E;
          Support Domain_Ele; Entity EdgesOf[ All ]; }
      EndIf
    }
    Constraint {
      { NameOfCoef vn; EntityType NodesOf;
        NameOfConstraint ElectricScalarPotential; }
      If (Flag_Degree_v == 2)
        { NameOfCoef vn2; EntityType EdgesOf;
          NameOfConstraint ZeroElectricScalarPotential; }
      EndIf
    }
  }
}

// ============================================================
// 5. Formulation
// ============================================================
Formulation {
  { Name Electrodynamics_v; Type FemEquation;
    Quantity {
      { Name v; Type Local; NameOfSpace Hgrad_v_Ele; }
    }
    Equation {
      Galerkin { [ sigma[] * Dof{d v} , {d v} ] ;
        In Domain_Ele; Jacobian Vol ; Integration I1 ; }
      Galerkin { DtDof[ epsilon[] * Dof{d v} , {d v} ];
        In Domain_Ele; Jacobian Vol; Integration I1; }
    }
  }
}

// ============================================================
// 6. Resolution
// ============================================================
Resolution {
  { Name Electrodynamics;
    System {
      { Name Sys_Ele; NameOfFormulation Electrodynamics_v;
        Type Complex; Frequency Freq; }
    }
    Operation {
      CreateDir["res"];
      Generate[Sys_Ele]; Solve[Sys_Ele]; SaveSolution[Sys_Ele];
      PostOperation[Ele_Maps];
      PostOperation[Ele_Cuts];
    }
  }
}

// ============================================================
// 7. Post-Processing & Output
// ============================================================
PostProcessing {
  { Name EleDyn_v; NameOfFormulation Electrodynamics_v;
    Quantity {
      { Name v; Value { Term { [ {v} ]; In Domain_Ele; Jacobian Vol; } } }
      { Name e; Value { Term { [ -{d v} ]; In Domain_Ele; Jacobian Vol; } } }
      { Name em; Value { Term { [ Norm[-{d v}] ]; In Domain_Ele; Jacobian Vol; } } }
      { Name em_kV_mm; Value { Term { [ Norm[-{d v}] * 1e-6 ]; In Domain_Ele; Jacobian Vol; } } }

      // Displacement flux and current density
      { Name d; Value { Term { [ -epsilon[] * {d v} ]; In Domain_Ele; Jacobian Vol; } } }
      { Name dm; Value { Term { [ Norm[-epsilon[] * {d v}] ]; In Domain_Ele; Jacobian Vol; } } }
      { Name j_disp; Value { Term { [ Norm[-epsilon[] * {d v}] * omega ]; In Domain_Ele; Jacobian Vol; } } }

      // Conduction current density
      { Name j; Value { Term { [ -sigma[] * {d v} ]; In Domain_Ele; Jacobian Vol; } } }
      { Name jm; Value { Term { [ Norm[-sigma[] * {d v}] ]; In Domain_Ele; Jacobian Vol; } } }

      // Total current density
      { Name j_tot; Value { Term { [ Norm[ -sigma[] * {d v} - Complex[0, omega]*epsilon[] * {d v} ] ]; In Domain_Ele; Jacobian Vol; } } }

      // Electric Energy in Phase 0
      { Name ElectricEnergy0; Value {
          Integral {
            [ 0.5 * epsilon[] * SquNorm[{d v}] ];
            In Domain_Phase0; Jacobian Vol; Integration I1;
          }
        }
      }

      // Capacitance: C = 2*We / V0^2 (in F/m)
      { Name C_phase0; Value {
          Term { Type Global; [ 2 *  / (V0 * V0) ]; In DomainDummy; }
        }
      }

      // Capacitance in uF/km: C * 1e9
      { Name C_uF_km; Value {
          Term { Type Global; [ 2 *  / (V0 * V0) * 1e9 ]; In DomainDummy; }
        }
      }
    }
  }
}

PostOperation {
  po0 = "{01Capacitance/";

  { Name Ele_Maps; NameOfPostProcessing EleDyn_v;
    Operation {
      Print[ v,         OnElementsOf Domain_Ele, Name "Electric potential v [V]", File "res/v.pos" ];
      Print[ e,         OnElementsOf Domain_Ele, Name "Electric field E [V/m]",   File "res/e.pos" ];
      Print[ em,        OnElementsOf Domain_Ele, Name "|E| [V/m]",                File "res/em.pos" ];
      Print[ em_kV_mm,  OnElementsOf Domain_Ele, Name "|E| [kV/mm]",              File "res/em_kV_mm.pos" ];
      Print[ j_disp,    OnElementsOf Domain_Ele, Name "|J_disp| [A/m^2]",         File "res/j_disp.pos" ];
      Print[ jm,        OnElementsOf Domain_Ele, Name "|J_cond| [A/m^2]",         File "res/jm.pos" ];
      Print[ j_tot,     OnElementsOf Domain_Ele, Name "|J_tot| [A/m^2]",          File "res/j_tot.pos" ];

      // Global values
      Print[ ElectricEnergy0[Domain_Phase0], OnGlobal, Format Table, StoreInVariable ,
        SendToServer StrCat[po0,"0Electric energy Phase 0 [J/m]"], File "res/energy.dat" ];
      Print[ C_phase0, OnRegion DomainDummy, Format Table,
        SendToServer StrCat[po0,"1Capacitance [F/m]"], Units "F/m", File "res/C_F_m.dat" ];
      Print[ C_uF_km, OnRegion DomainDummy, Format Table,
        SendToServer StrCat[po0,"2Capacitance [uF/km]"], Units "uF/km", File "res/C_uF_km.dat" ];
    }
  }

  { Name Ele_Cuts; NameOfPostProcessing EleDyn_v;
    Operation {
      // Radial cut through Phase 0 along the y-axis passing through the center of Cable 0
      // From conductor center (0, yc0) up to outer screen (0, yc0 + r_sc_out)
      Print[ em_kV_mm, OnLine { {0, yc0, 0} {0, yc0 + r_sc_out, 0} } {500},
        Name "|E| [kV/mm] radial cut", File "res/em_cut.pos" ];
    }
  }
}
