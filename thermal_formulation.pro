// Steady-state coupled magneto-thermal calculation on a rectangular soil mesh.
Flag_Thermal = 1;

DefineConstant[
  T_ambient = {15, Name "Thermal/4 Ambient temperature [C]"},
  h_ground = {5, Name "Thermal/5 Ground convection [W/(m^2 K)]"},
  k_Al = {237, Name "Thermal/6 Aluminium conductivity [W/(m K)]"},
  k_Cu = {400, Name "Thermal/7 Screen conductivity [W/(m K)]"},
  k_semicon = {10, Name "Thermal/8 Semicon conductivity [W/(m K)]"},
  k_XLPE = {0.46, Name "Thermal/9 XLPE conductivity [W/(m K)]"},
  k_PE = {0.46, Name "Thermal/10 PE conductivity [W/(m K)]"},
  k_soil = {0.8333333333333333, Name "Thermal/11 Soil conductivity [W/(m K)]"},
  tol_thermal = {1.e-6, Name "Thermal/12 Relative residual tolerance"},
  max_iterations = {30, Name "Thermal/13 Maximum iterations"},
  tol_absolute = {1.e-10, Name "Thermal/14 Absolute residual tolerance"}
];

Group {
  ThermalDomain = Region[{101, 102, 103, 111, 112, 113, 121, 122, 123,
                          131, 132, 133, 141, 142, 143, 151, 152, 153, 300}];
  Ground = Region[401];
  Far = Region[402];
  ThermalSupport = Region[{ThermalDomain, Ground, Far}];
}

Constraint {
  { Name Temperature;
    Case {
      { Region ThermalDomain; Type Init; Value T_ambient; }
      { Region Far; Type Assign; Value T_ambient; }
    }
  }
}

FunctionSpace {
  { Name Hgrad_Thermal; Type Form0;
    BasisFunction {
      { Name sn; NameOfCoef tn; Function BF_Node;
        Support ThermalSupport; Entity NodesOf[All]; }
    }
    Constraint {
      { NameOfCoef tn; EntityType NodesOf; NameOfConstraint Temperature; }
    }
  }
}

Include "magnetodynamic_formulation.pro";

If (Flag_DomainShape != 0)
  Error["MagnetoThermal requires a rectangular mesh and Flag_DomainShape=0"];
EndIf
If (Flag_IncludeSemicon != 0 || sigma_soil != 0)
  Error["MagnetoThermal currently requires zero semicon and soil electrical conductivity"];
EndIf
If (h_ground <= 0 || k_Al <= 0 || k_Cu <= 0 || k_semicon <= 0 ||
    k_XLPE <= 0 || k_PE <= 0 || k_soil <= 0 || tol_thermal <= 0 ||
    tol_absolute <= 0 || max_iterations < 1)
  Error["Thermal conductivities, convection, tolerance and maximum iterations must be positive"];
EndIf

Group {
  XLPE = Region[{121, 122, 123}];
  PE = Region[{151, 152, 153}];
}

Function {
  kappa[Cores] = k_Al;
  kappa[Screens] = k_Cu;
  kappa[Semicon] = k_semicon;
  kappa[XLPE] = k_XLPE;
  kappa[PE] = k_PE;
  kappa[Soil] = k_soil;
}

Formulation {
  { Name HeatConduction; Type FemEquation;
    Quantity {
      { Name T; Type Local; NameOfSpace Hgrad_Thermal; }
      { Name a; Type Local; NameOfSpace Hcurl_a_Mag_2D; }
      { Name ur; Type Local; NameOfSpace Hregion_u_Mag_2D; }
      { Name ir; Type Local; NameOfSpace Hregion_i_2D; }
    }
    Equation {
      Galerkin { [ kappa[] * Dof{d T}, {d T} ];
        In Domain_Mag; Jacobian Vol; Integration I1; }
      Galerkin { [ h_ground * Dof{T}, {T} ];
        In Ground; Jacobian Sur; Integration I1; }
      Galerkin { [ -h_ground * T_ambient, {T} ];
        In Ground; Jacobian Sur; Integration I1; }
      Galerkin { [ -0.5 * sigma[{T}] * <a>[SquNorm[Dt[{a}] + {ur}]], {T} ];
        In DomainC_Mag; Jacobian Vol; Integration I1; }
      Galerkin { [ -0.5 / sigma[{T}] * <ir>[SquNorm[Ns[] / Sc[] * {ir}]], {T} ];
        In DomainS_Mag; Jacobian Vol; Integration I1; }
    }
  }
}

Resolution {
  { Name MagnetoThermal;
    System {
      { Name Sys_Mag; NameOfFormulation Magnetodynamic_a_2D;
        Type Complex; Frequency Freq; }
      { Name Sys_The; NameOfFormulation HeatConduction; }
    }
    Operation {
      CreateDir["res"];
      InitSolution[Sys_The];
      Generate[Sys_Mag]; Solve[Sys_Mag];
      Generate[Sys_The]; Solve[Sys_The];
      Generate[Sys_Mag]; GetResidual[Sys_Mag, $res0];
      Evaluate[$res = $res0, $scale = Max[$res0, 1.e-30], $iter = 0];
      While[$res > tol_absolute && $res / $scale > tol_thermal && $iter < max_iterations] {
        Solve[Sys_Mag];
        Generate[Sys_The]; Solve[Sys_The];
        Generate[Sys_Mag]; GetResidual[Sys_Mag, $res];
        Evaluate[$iter = $iter + 1];
        Print[{$iter, $res, $res / $scale}, Format "Iteration %g: residual %g, relative %g"];
      }
      Test[$res > tol_absolute && $res / $scale > tol_thermal] {
        Error["Magneto-thermal iteration did not converge"];
      }
      SaveSolution[Sys_Mag]; SaveSolution[Sys_The];
      PostOperation[ThermalResults];
    }
  }
}

PostProcessing {
  { Name Thermal; NameOfFormulation HeatConduction;
    Quantity {
      { Name Temperature; Value {
        Term { [ {T} ]; In Domain_Mag; Jacobian Vol; }
      } }
      { Name MagneticFluxDensity; Value {
        Term { [ <a>[Norm[{d a}]] ]; In Domain_Mag; Jacobian Vol; }
      } }
      { Name CurrentDensity; Value {
        Term { [ sigma[{T}] * <a>[Norm[Dt[{a}] + {ur}]] ];
          In DomainC_Mag; Jacobian Vol; }
        Term { [ <ir>[Norm[Ns[] / Sc[] * {ir}]] ];
          In DomainS_Mag; Jacobian Vol; }
      } }
      { Name Losses; Value {
        Integral { [ 0.5 * sigma[{T}] * <a>[SquNorm[Dt[{a}] + {ur}]] ];
          In DomainC_Mag; Jacobian Vol; Integration I1; }
        Integral { [ 0.5 / sigma[{T}] * <ir>[SquNorm[Ns[] / Sc[] * {ir}]] ];
          In DomainS_Mag; Jacobian Vol; Integration I1; }
      } }
    }
  }
}

PostOperation {
  { Name ThermalResults; NameOfPostProcessing Thermal;
    Operation {
      Print[Temperature, OnElementsOf Domain_Mag, File "res/temperature.pos"];
      Print[Temperature, OnElementsOf Cores, File "res/temperature_cores.pos"];
      Print[Temperature, OnElementsOf Screens, File "res/temperature_screens.pos"];
      Print[MagneticFluxDensity, OnElementsOf Domain_Mag, File "res/thermal_bm.pos"];
      Print[CurrentDensity, OnElementsOf Region[{DomainC_Mag, DomainS_Mag}],
        File "res/thermal_jm.pos"];
      Print[Losses[Cores], OnGlobal, Format Table, File "res/thermal_losses_cores.dat"];
      Print[Losses[Screens], OnGlobal, Format Table, File "res/thermal_losses_screens.dat"];
      Print[Losses[Region[{Cores, Screens}]], OnGlobal, Format Table,
        File "res/thermal_losses_total.dat"];
    }
  }
}
