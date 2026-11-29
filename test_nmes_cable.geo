// Legacy electric test geometry: reuse the complete cable geometry.
DefineConstant[
  lc_soil = {0.05, Name "Mesh/1 Soil far-field [m]"},
  lc_void = {0.0002, Name "Mesh/2 Defect elements [m]"}
];
Include "electrodynamic_formulation.geo";
