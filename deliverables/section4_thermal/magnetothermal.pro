// magnetothermal.pro -- coupled magneto-thermal analysis (Section 4).
//
//   gmsh magnetothermal.geo -2 -o magnetothermal.msh
//   getdp magnetothermal.pro -msh magnetothermal.msh -solve MagThermal
//
// Linear case (constant sigma at 20 C): -setnumber Flag_SigmaT 0  (default)
// Nonlinear case, sigma(T) of eq. (12):  -setnumber Flag_SigmaT 1
//
// The MQS part is run with the Section 1 data below.

Include "mt_data.pro";

DefineConstant[ ResDir = "res/" ];

// --- Section 1 data for the Section 3 parameters --------------------------------
// DefineConstant keeps the first definition, so these values replace the
// defaults of the Section 3 file (450 A, Appendix C conductivities).
A_scr = Pi*(r_screen^2 - r_sc_out^2);          // modelled screen annulus [m^2]
DefineConstant[
  I_rms    = {415.0,   Name "Excitation/1 RMS phase current [A]"},
  sigma_Al = {3.538e7, Name "Materials/0 Aluminium conductivity [S/m]"},
  A_screen_cu = {50e-6, Name "Cable/6 Copper screen metallic area [m2]"},
  sigma_Cu_bulk = {5.80e7, Name "Materials/6 Copper conductivity [S/m]"},
  k_Cu_bulk = {400.0, Name "Thermal/10 Copper conductivity [W/m/K]"}
];
// Spread the copper area uniformly over the modelled screen annulus.
sigma_Cu = sigma_Cu_bulk*A_screen_cu/A_scr;
k_scr = k_Cu_bulk*A_screen_cu/A_scr;

// --- Thermal data -------------------------------------------------------------
DefineConstant[
  T_amb  = {15.0,  Name "Thermal/0 Ambient temperature, ground and air [C]"},
  h_conv = {12.5,  Name "Thermal/1 Heat transfer coefficient at the ground surface [W/m2/K]"},
  Flag_TopBC = {0, Choices{0="Convection h (T - T_amb)", 1="Dirichlet T = T_amb"},
    Name "Thermal/2 Ground surface condition"},
  Flag_BottomBC = {0, Choices{0="Dirichlet T = T_amb (deep ground)", 1="Adiabatic"},
    Name "Thermal/3 Bottom condition"},
  k_Al   = {237.0,  Name "Thermal/4 Al conductivity [W/m/K]"},
  k_ins  = {1/3.5,  Name "Thermal/6 XLPE conductivity [W/m/K]"},
  k_soil = {1/1.2,  Name "Thermal/7 Soil conductivity [W/m/K]"},
  NL_tol   = {1e-6, Name "Thermal/8 Tolerance on the relative temperature increment"},
  NL_itmax = {50,   Name "Thermal/9 Maximum number of coupling iterations"},
  k_semicon = {1/3.5, Name "Thermal/11 Semiconductor conductivity [W/m/K]"},
  k_PE = {1/3.5, Name "Thermal/12 PE conductivity [W/m/K]"},
  Flag_Maps = 1
];
If (NL_tol <= 0 || NL_itmax < 1 || I_rms <= 0 || k_Al <= 0 ||
    k_Cu_bulk <= 0 || k_ins <= 0 || k_semicon <= 0 || k_PE <= 0 || k_soil <= 0)
  Error["Current, tolerance and thermal conductivities must be positive; iteration limit must be at least 1"];
EndIf

// --- MQS model (Section 3) -------------------------------------------------------
Include "mqs_formulation.pro";

If (Flag_SingleCable != 0)
  Error["Section 4 requires three cables"];
EndIf

// --- Thermal regions and data ------------------------------------------------
Group {
  SoilTh   = Region[310];            // soil outside the EM circle
  Sur_Top  = Region[410];            // ground surface
  Sur_Side = Region[411];
  Sur_Bot  = Region[412];
  Domain_The = Region[{Domain_Mag, SoilTh}];
  Sur_Conv = Region[{}];
  If (Flag_TopBC == 0)
    Sur_Conv = Region[{Sur_Top}];
  EndIf
  DomainDummyT = Region[123456];
}

Function {
  kappa[Cores]   = k_Al;
  kappa[Screens] = k_scr;
  kappa[Semicon] = k_semicon;
  kappa[XLPE]    = k_ins;
  kappa[PE]      = k_PE;
  kappa[Soil]    = k_soil;
  kappa[SoilTh]  = k_soil;
}

Constraint {
  { Name Temperature; Type Assign;
    Case {
      If (Flag_BottomBC == 0)
        { Region Sur_Bot; Value T_amb; }
      EndIf
      If (Flag_TopBC == 1)
        { Region Sur_Top; Value T_amb; }
      EndIf
    }
  }
  { Name InitTemperature; Type Init;
    Case { { Region Domain_The; Value T_amb; } }
  }
}

Include "thermal_formulation.pro";

// --- Coupled resolution -------------------------------------------------------
// Linear: one MQS solve, one thermal solve.
// Nonlinear: Picard iteration. Each pass solves MQS with sigma(T) of the last
// temperature, then the thermal problem with the new losses, until
//   || T_k - T_(k-1) ||_L2 / || T_k - T_amb ||_L2 < NL_tol   (whole domain).
Resolution {
  { Name MagThermal;
    System {
      { Name Sys_Mag; NameOfFormulation Magnetodynamic_a_2D;
        Type Complex; Frequency Freq; }
      { Name Sys_The; NameOfFormulation Thermal_T; }
    }
    Operation {
      CreateDir[ResDir]; CreateDir["res"];
      InitSolution[Sys_Mag];
      InitSolution[Sys_The];                  // T = T_amb everywhere
      Evaluate[$it = 0, $dT = NL_tol + 1];
      If (Flag_SigmaT == 1)
        PostOperation[Th_WriteT];             // first guess: T = T_amb
        GmshRead[StrCat[ResDir, "T_field.pos"], TagT];
      EndIf
      While[ $it < NL_itmax && $dT > NL_tol ] {
        Generate[Sys_Mag]; Solve[Sys_Mag];
        Generate[Sys_The]; Solve[Sys_The];
        Evaluate[$it = $it + 1];
        If (Flag_SigmaT == 1)
          PostOperation[Th_Increment];        // uses the previous T (field TagT)
          Test[$rise2 > 0] {
            Evaluate[$dT = Sqrt[$dT2/$rise2]];
          } {
            Evaluate[$dT = Sqrt[$dT2]];
          }
        Else
          Evaluate[$dT = 0];
        EndIf
        // History before the field update, so that sigma[] in the loss integrals
        // is the one the MQS problem of this iteration was solved with
        PostOperation[Th_History];
        PostOperation[Mag_History];
        If (Flag_SigmaT == 1)
          PostOperation[Th_WriteT];
          GmshClearAll[];
          GmshRead[StrCat[ResDir, "T_field.pos"], TagT];
        EndIf
      }
      Test[$dT > NL_tol] {
        Error["Magneto-thermal iteration did not converge"];
      }
      SaveSolution[Sys_Mag]; SaveSolution[Sys_The];
      PostOperation[Th_Global];
      PostOperation[Mag_Global];              // Section 3 losses, R, L
      If (Flag_Maps)
        PostOperation[Th_Maps];
        PostOperation[Mag_Maps];              // Section 3 field maps
      EndIf
    }
  }
}

PostOperation {
  { Name Th_WriteT; NameOfPostProcessing Thermal_T;
    Operation {
      Print[ T, OnElementsOf Domain_The, File StrCat[ResDir, "T_field.pos"] ];
    }
  }
  { Name Th_Increment; NameOfPostProcessing Thermal_T;
    Operation {
      Print[ dT2[Domain_The], OnGlobal, Format Table, StoreInVariable $dT2,
        File StrCat[ResDir, "dT2.dat"] ];
      Print[ rise2[Domain_The], OnGlobal, Format Table, StoreInVariable $rise2,
        File StrCat[ResDir, "rise2.dat"] ];
    }
  }
  { Name Th_History; NameOfPostProcessing Thermal_T;
    Operation {
      Print[ it, OnRegion DomainDummyT, Format Table, File > StrCat[ResDir, "hist_it.dat"] ];
      Print[ dT, OnRegion DomainDummyT, Format Table, File > StrCat[ResDir, "hist_dT.dat"] ];
      Print[ Tint[Core_A], OnGlobal, Format Table, File > StrCat[ResDir, "hist_TintA.dat"] ];
      Print[ Psource[Domain_The], OnGlobal, Format Table, File > StrCat[ResDir, "hist_P.dat"] ];
    }
  }
  { Name Mag_History; NameOfPostProcessing Magnetodynamic_a_2D;
    Operation {
      Print[ JouleLosses[Cores], OnGlobal, Format Table, File > StrCat[ResDir, "hist_Pcores.dat"] ];
      Print[ JouleLosses[ActiveScreens], OnGlobal, Format Table, File > StrCat[ResDir, "hist_Pscreens.dat"] ];
    }
  }
  { Name Th_Global; NameOfPostProcessing Thermal_T;
    Operation {
      Print[ Psource[Domain_The], OnGlobal, Format Table, File StrCat[ResDir, "P_source.dat"] ];
      Print[ Pconv[Sur_Conv], OnGlobal, Format Table, File StrCat[ResDir, "P_conv.dat"] ];
      Print[ Tint[Core_A], OnGlobal, Format Table, File StrCat[ResDir, "TintA.dat"] ];
      Print[ Tint[Core_B], OnGlobal, Format Table, File StrCat[ResDir, "TintB.dat"] ];
      Print[ Tint[Core_C], OnGlobal, Format Table, File StrCat[ResDir, "TintC.dat"] ];
      Print[ Area[Core_A], OnGlobal, Format Table, File StrCat[ResDir, "AreaA.dat"] ];
      // Temperature at the nodes of the conductors and on the ground surface
      Print[ T, OnElementsOf Cores, File StrCat[ResDir, "T_cores.pos"] ];
      Print[ T, OnElementsOf Region[{Screens}], File StrCat[ResDir, "T_screens.pos"] ];
      Print[ T, OnElementsOf Region[{Ins}], File StrCat[ResDir, "T_ins.pos"] ];
      Print[ T, OnLine { {-W_th/2 + 1e-6, -1e-6, 0} {W_th/2 - 1e-6, -1e-6, 0} } {2000},
        Format Table, File StrCat[ResDir, "T_surface.dat"] ];
      Print[ T, OnLine { {1e-6, -1e-6, 0} {1e-6, -H_th + 1e-6, 0} } {2000},
        Format Table, File StrCat[ResDir, "T_vertical.dat"] ];
    }
  }
  { Name Th_Maps; NameOfPostProcessing Thermal_T;
    Operation {
      Print[ T, OnElementsOf Domain_The, File StrCat[ResDir, "T.pos"] ];
      Print[ Q, OnElementsOf Region[{DomainC_Mag, DomainS_Mag}], File StrCat[ResDir, "Q.pos"] ];
      Print[ qm, OnElementsOf Domain_The, File StrCat[ResDir, "qm.pos"] ];
    }
  }
}
