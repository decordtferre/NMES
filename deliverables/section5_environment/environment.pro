// environment.pro -- Section 5: the coupled magneto-thermal model of Section 4 for a
// submarine cable buried in the seabed, laid directly in water, or in a pipe.
//
//   gmsh environment.geo -2 -o environment.msh -setnumber Flag_Env 1
//   getdp environment.pro -msh environment.msh -solve MagThermal -setnumber Flag_Env 1
//
// Give the same -setnumber values to gmsh and getdp.
// Default: sigma(T) (nonlinear), as in Q4.7.
//
// Same resolution as Section 4 (section4_thermal/magnetothermal.pro); what changes is the
// environment: thermal regions, boundary conditions, and the conducting medium.

Include "env_data.pro";

DefineConstant[ ResDir = "res/" ];

// --- Section 1 data for the Section 3 parameters (as in Section 4) ---------------
A_scr = Pi*(r_screen^2 - r_sc_out^2);
DefineConstant[
  I_rms    = {415.0,   Name "Excitation/1 RMS phase current [A]"},
  sigma_Al = {3.538e7, Name "Materials/0 Aluminium conductivity [S/m]"},
  A_screen_cu = {50e-6, Name "Cable/6 Copper screen metallic area [m2]"},
  sigma_Cu_bulk = {5.80e7, Name "Materials/6 Copper conductivity [S/m]"},
  k_Cu_bulk = {400.0, Name "Thermal/10 Copper conductivity [W/m/K]"},
  // the medium around the cables (sea water, sediment) may conduct
  sigma_soil = {sigma_env, Name "Materials/3 Conductivity of the medium [S/m]"},
  Flag_SigmaT = {1, Choices{0="Constant sigma (linear)", 1="sigma(T) (nonlinear)"},
    Name "Model/4 Temperature-dependent conductivity"}
];
sigma_Cu = sigma_Cu_bulk*A_screen_cu/A_scr;
k_scr = k_Cu_bulk*A_screen_cu/A_scr;

DefineConstant[
  T_amb  = {T_env, Name "Thermal/0 Ambient temperature [C]"},
  h_conv = {h_env, Name "Thermal/1 Heat transfer coefficient [W/m2/K]"},
  k_Al   = {237.0,  Name "Thermal/4 Al conductivity [W/m/K]"},
  k_ins  = {1/3.5,  Name "Thermal/6 XLPE conductivity [W/m/K]"},
  NL_tol   = {1e-6, Name "Thermal/8 Tolerance on the relative temperature increment"},
  NL_itmax = {60,   Name "Thermal/9 Maximum number of coupling iterations"},
  k_semicon = {1/3.5, Name "Thermal/11 Semiconductor conductivity [W/m/K]"},
  k_PE = {1/3.5, Name "Thermal/12 PE conductivity [W/m/K]"},
  Flag_Maps = 1
];
If (NL_tol <= 0 || NL_itmax < 1 || I_rms <= 0 || k_Al <= 0 ||
    k_Cu_bulk <= 0 || k_ins <= 0 || k_semicon <= 0 || k_PE <= 0)
  Error["Current, tolerance and thermal conductivities must be positive; iteration limit must be at least 1"];
EndIf

Include "mqs_formulation.pro";

If (Flag_SingleCable != 0)
  Error["Section 5 requires three cables"];
EndIf

// --- Thermal regions --------------------------------------------------------------
Group {
  SoilTh   = Region[{}];
  Sur_Top  = Region[{}]; Sur_Bot = Region[{}];
  Sheaths_Sur = Region[420];
  Pipe_In  = Region[{}]; Pipe_Out = Region[{}];
  If (Flag_Env != 2)
    SoilTh  = Region[310];
    Sur_Top = Region[410];
    Sur_Bot = Region[412];
  EndIf
  If (Flag_Env == 3)
    Pipe_In  = Region[421];
    Pipe_Out = Region[422];
  EndIf

  If (Flag_Env == 2)
    // In water: the cables are the thermal domain; heat leaves by convection at
    // the surface of each sheath
    Domain_The = Region[{Cores, Screens, Semicon, Ins}];
    Sur_Conv   = Region[{Sheaths_Sur}];
  Else
    Domain_The = Region[{Domain_Mag, SoilTh}];
    Sur_Conv   = Region[{}];
    If (Flag_Env == 0)
      Sur_Conv = Region[{Sur_Top}];             // land: convection to the air
    EndIf
  EndIf
  Sur_Probe = Region[{Sheaths_Sur, Pipe_In, Pipe_Out}];
  DomainDummyT = Region[123456];
}

Function {
  kappa[Cores]   = k_Al;
  kappa[Screens] = k_scr;
  kappa[Semicon] = k_semicon;
  kappa[XLPE]    = k_ins;
  kappa[PE]      = k_PE;
  If (Flag_Env != 2)
    kappa[Soil]   = k_env;
    kappa[SoilTh] = k_env;
  EndIf
  If (Flag_Env == 3)
    kappa[Fill]     = k_fill;
    kappa[PipeWall] = k_pipe;
  EndIf
}

Constraint {
  { Name Temperature; Type Assign;
    Case {
      If (Flag_Env != 2)
        { Region Sur_Bot; Value T_amb; }        // deep ground or seabed
      EndIf
      If (Flag_Env == 1 || Flag_Env == 3)
        { Region Sur_Top; Value T_amb; }        // seabed at the water temperature
      EndIf
    }
  }
  { Name InitTemperature; Type Init;
    Case { { Region Domain_The; Value T_amb; } }
  }
}

Include "thermal_formulation.pro";

// --- Coupled resolution: as Section 4 ----------------------------------------------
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
      InitSolution[Sys_The];
      Evaluate[$it = 0, $dT = NL_tol + 1];
      If (Flag_SigmaT == 1)
        PostOperation[Th_WriteT];
        GmshRead[StrCat[ResDir, "T_field.pos"], TagT];
      EndIf
      While[ $it < NL_itmax && $dT > NL_tol ] {
        Generate[Sys_Mag]; Solve[Sys_Mag];
        Generate[Sys_The]; Solve[Sys_The];
        Evaluate[$it = $it + 1];
        If (Flag_SigmaT == 1)
          PostOperation[Th_Increment];
          Test[$rise2 > 0] {
            Evaluate[$dT = Sqrt[$dT2/$rise2]];
          } {
            Evaluate[$dT = Sqrt[$dT2]];
          }
        Else
          Evaluate[$dT = 0];
        EndIf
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
      PostOperation[Mag_Global];
      If (Flag_Maps)
        PostOperation[Th_Maps];
        PostOperation[Mag_Maps];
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
      // Mean temperature of the sheath surfaces and of the pipe walls (IEC ladder)
      Print[ TintS[Sheaths_Sur], OnGlobal, Format Table, File StrCat[ResDir, "TintS_sheath.dat"] ];
      Print[ LenS[Sheaths_Sur],  OnGlobal, Format Table, File StrCat[ResDir, "LenS_sheath.dat"] ];
      If (Flag_Env == 3)
        Print[ TintS[Pipe_In],  OnGlobal, Format Table, File StrCat[ResDir, "TintS_pipein.dat"] ];
        Print[ LenS[Pipe_In],   OnGlobal, Format Table, File StrCat[ResDir, "LenS_pipein.dat"] ];
        Print[ TintS[Pipe_Out], OnGlobal, Format Table, File StrCat[ResDir, "TintS_pipeout.dat"] ];
        Print[ LenS[Pipe_Out],  OnGlobal, Format Table, File StrCat[ResDir, "LenS_pipeout.dat"] ];
      EndIf
      Print[ T, OnElementsOf Cores, File StrCat[ResDir, "T_cores.pos"] ];
      Print[ T, OnElementsOf Region[{Screens}], File StrCat[ResDir, "T_screens.pos"] ];
      Print[ T, OnElementsOf Region[{Ins}], File StrCat[ResDir, "T_ins.pos"] ];
      If (Flag_Env != 2)
        Print[ T, OnLine { {-W_th/2 + 1e-6, -1e-6, 0} {W_th/2 - 1e-6, -1e-6, 0} } {2000},
          Format Table, File StrCat[ResDir, "T_surface.dat"] ];
        Print[ T, OnLine { {1e-6, -1e-6, 0} {1e-6, -H_th + 1e-6, 0} } {2000},
          Format Table, File StrCat[ResDir, "T_vertical.dat"] ];
      EndIf
    }
  }
  { Name Th_Maps; NameOfPostProcessing Thermal_T;
    Operation {
      Print[ T, OnElementsOf Domain_The, File StrCat[ResDir, "T.pos"] ];
      Print[ Q, OnElementsOf Region[{DomainC_Mag, DomainS_Mag}], File StrCat[ResDir, "Q.pos"] ];
    }
  }
}
