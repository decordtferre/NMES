// Jacobian_Integration.pro -- Jacobian mappings and numerical integration
// shared by all the formulations.
//
// NOTE: the assignment refers to a file with this name, but it was not among
// the starter files received, so it is written here from the GetDP tutorials.

Jacobian {
  { Name Vol; Case { { Region All; Jacobian Vol; } } }
  { Name Sur; Case { { Region All; Jacobian Sur; } } }
}

Integration {
  { Name I1;
    Case {
      { Type Gauss;
        Case {
          { GeoElement Point;      NumberOfPoints 1; }
          { GeoElement Line;       NumberOfPoints 3; }
          { GeoElement Line2;      NumberOfPoints 4; }
          { GeoElement Triangle;   NumberOfPoints 4; }
          { GeoElement Triangle2;  NumberOfPoints 12; }
          { GeoElement Quadrangle; NumberOfPoints 4; }
        }
      }
    }
  }
}
