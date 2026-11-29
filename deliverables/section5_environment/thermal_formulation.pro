// COPY of section4/thermal_formulation.pro for Section 5. One change, marked
// [Section 5]: the curves Sur_Probe (sheath surfaces, pipe walls) are added to the
// support of T, so mean temperatures can be printed on them.
//
// thermal_formulation.pro -- steady heat conduction, eq. (10) and (11):
//   -div(kappa grad T) = Q    in the whole thermal domain
//   -kappa dT/dn = h (T - T_amb)   on the ground surface (convective)
// with the heat source Q = time-averaged Joule loss density of the MQS solution,
// eq. (9). The MQS fields are complex phasors; the cast <a>[ ... ] evaluates the
// expression in the complex system of {a} and returns the real time average to
// this real (thermal) system. No Dof{} of the MQS system appears here: the
// source is computed from the last MQS solution.
//
// Uses from the MQS formulation: function spaces Hcurl_a_Mag_2D, Hregion_u_Mag_2D,
// Hregion_i_2D, groups DomainC_Mag, DomainS_Mag, functions sigma[], Ns[], Sc[].

FunctionSpace {
  { Name Hgrad_T; Type Form0;
    BasisFunction {
      // The support includes the convective surface: without it the boundary
      // term below has no basis functions and is silently ignored.
      { Name sn; NameOfCoef Tn; Function BF_Node;
        Support Region[{Domain_The, Sur_Conv, Sur_Probe}]; Entity NodesOf[ All ]; }  // [Section 5] Sur_Probe
    }
    Constraint {
      { NameOfCoef Tn; EntityType NodesOf; NameOfConstraint Temperature; }
      { NameOfCoef Tn; EntityType NodesOf; NameOfConstraint InitTemperature; }
    }
  }
}

Formulation {
  { Name Thermal_T; Type FemEquation;
    Quantity {
      { Name T;  Type Local; NameOfSpace Hgrad_T; }
      // MQS quantities, read from the last MQS solution (no Dof)
      { Name a;  Type Local; NameOfSpace Hcurl_a_Mag_2D; }
      { Name ur; Type Local; NameOfSpace Hregion_u_Mag_2D; }
      { Name ir; Type Local; NameOfSpace Hregion_i_2D; }
    }
    Equation {
      // Conduction
      Galerkin { [ kappa[] * Dof{d T}, {d T} ];
        In Domain_The; Jacobian Vol; Integration I1; }

      // Convection at the ground surface: h (T - T_amb)
      Galerkin { [ h_conv * Dof{T}, {T} ];
        In Sur_Conv; Jacobian Sur; Integration I1; }
      Galerkin { [ -h_conv * T_amb, {T} ];
        In Sur_Conv; Jacobian Sur; Integration I1; }

      // Joule heat source, eq. (9): p = |j|^2/(2 sigma) with the TOTAL current
      // density. Massive conductors and screens: j = -sigma (i w a + ur).
      Galerkin { [ -<a>[ 0.5 * sigma[] * SquNorm[ Dt[{a}] + {ur} ] ], {T} ];
        In DomainC_Mag; Jacobian Vol; Integration I1; }
      // Stranded conductors (if used): j = Ns/Sc * ir
      Galerkin { [ -<a>[ 0.5 / sigma[] * SquNorm[ Ns[]/Sc[] * {ir} ] ], {T} ];
        In DomainS_Mag; Jacobian Vol; Integration I1; }
    }
  }
}

PostProcessing {
  { Name Thermal_T; NameOfFormulation Thermal_T;
    Quantity {
      { Name T; Value { Term { [ {T} ]; In Region[{Domain_The, Sur_Conv, Sur_Probe}]; Jacobian Vol; } } }
      // [Section 5] Integrals of T and of 1 along curves, for mean surface temperatures
      { Name TintS; Value { Integral { [ {T} ]; In Sur_Probe; Jacobian Sur; Integration I1; } } }
      { Name LenS;  Value { Integral { [ 1 ];   In Sur_Probe; Jacobian Sur; Integration I1; } } }
      { Name q; Value { Term { [ -kappa[] * {d T} ]; In Domain_The; Jacobian Vol; } } }
      { Name qm; Value { Term { [ Norm[ -kappa[] * {d T} ] ]; In Domain_The; Jacobian Vol; } } }

      // Heat source density [W/m^3] and its integral [W/m]
      { Name Q; Value {
          Term { [ <a>[ 0.5 * sigma[] * SquNorm[ Dt[{a}] + {ur} ] ] ]; In DomainC_Mag; Jacobian Vol; }
          Term { [ <a>[ 0.5 / sigma[] * SquNorm[ Ns[]/Sc[] * {ir} ] ] ]; In DomainS_Mag; Jacobian Vol; }
        } }
      { Name Psource; Value {
          Integral { [ <a>[ 0.5 * sigma[] * SquNorm[ Dt[{a}] + {ur} ] ] ];
            In DomainC_Mag; Jacobian Vol; Integration I1; }
          Integral { [ <a>[ 0.5 / sigma[] * SquNorm[ Ns[]/Sc[] * {ir} ] ] ];
            In DomainS_Mag; Jacobian Vol; Integration I1; }
        } }

      // Heat leaving through the ground surface [W/m] (convective case)
      { Name Pconv; Value {
          Integral { [ h_conv * ({T} - T_amb) ]; In Sur_Conv; Jacobian Sur; Integration I1; }
        } }

      // Integrals for mean temperatures: Int T and area
      { Name Tint; Value { Integral { [ {T} ]; In Domain_The; Jacobian Vol; Integration I1; } } }
      { Name Area; Value { Integral { [ 1 ]; In Domain_The; Jacobian Vol; Integration I1; } } }

      // Convergence of the coupling: L2 norms of the temperature increment and of
      // the temperature rise. The previous temperature is the Gmsh field TagT.
      { Name dT2; Value { Integral { [ SquNorm[ {T} - ScalarField[XYZ[]]{TagT} ] ];
            In Domain_The; Jacobian Vol; Integration I1; } } }
      { Name rise2; Value { Integral { [ SquNorm[ {T} - T_amb ] ];
            In Domain_The; Jacobian Vol; Integration I1; } } }

      // Run-time values for the convergence history
      { Name it; Value { Term { Type Global; [ $it ]; In DomainDummyT; } } }
      { Name dT; Value { Term { Type Global; [ $dT ]; In DomainDummyT; } } }
    }
  }
}
