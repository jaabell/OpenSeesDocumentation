# ladruño documentation register

Which user-visible additions on `ladruño` (the integration branch of `github.com/jaabell/OpenSees`, vs
`upstream/master`) have a page in OpenSeesDocumentation. Published at
`github.com/jaabell/OpenSeesDocumentation`, branch `ladruno-register`, path `DOCS.md` (orphan branch holding only
this file). ladruno.com/opensees/ is generated from it.

Rule: every new command or option on ladruño gets a page (or a section of an existing page) on the docs branch
with the **same name as the code branch**, pushed to `jaabell/OpenSeesDocumentation`. Update this table when a
feature lands in ladruño or gets docs. Local checkout: `~/Repositories/OpenSeesDocumentation-split/ladruno-register`
(`~/Repositories/OpenSees-split/DOCS.md` is a symlink to it). Upstreaming status is tracked separately
(`OpenSees-split/UPSTREAM.md`, local).

How to re-audit: list the new names registered on ladruño (`git diff $(git merge-base ladruño upstream/master) ladruño`
over `SRC/classTags.h`, `SRC/tcl/commands.cpp`, `SRC/interpreter/`, the `TclModelBuilder*Command.cpp` files), then
`git grep -F <name> <ref> -- source` over every `origin/*` and `upstream/master` ref in the docs repo.

Audit 2026-12-05 (ladruño `dd02f7e5c`), updated 2026-12-06 (`9696035a4`), 2026-12-18 (`4f0c75e53`) and 2026-12-23 (`5e59deb19`). Status: **yes** = page exists;
**partial** = mentioned or documented in part, no page of its own; **no**.

## Documented

| Command / option | Code branch | Docs branch | Status | Author | Description |
|---|---|---|---|---|---|
| `uniaxialMaterial LadrunoBondSlip` | feat/ladruno-bondslip | feat/ladruno-bondslip | yes | N. Mora-Bowen, J.A. Abell | Bond stress–slip law of fib Model Code 2010, with optional cyclic degradation and IMPL-EX softening |
| `ladrunoSnapshot` | feat/ladruno-concrete-snapshot | feat/ladruno-concrete-snapshot | yes | J.A. Abell | Save and restore the analysis state in memory, to retry or branch an analysis |
| `nDMaterial ASDConcrete3D -implexReport` | feat/ladruno-concrete-snapshot | feat/ladruno-concrete-snapshot (section of the ASDConcrete3D page) | yes | J.A. Abell | Report the explicit IMPL-EX stress after commit, so reactions balance the applied loads |
| `nDMaterial ASDConcrete3D -shearRetention` | feat/asdconcrete3d-shear-retention | feat/asdconcrete3d-shear-retention (section of the ASDConcrete3D page) | yes | J.A. Abell | Shear transfer across open cracks (aggregate-interlock-like) for the rotating-crack concrete; requested by J.A. Abell for the RW2 wall web, 2026-12-09 |
| ASDPlasticMaterial3D (HoekBrown, StiffSoil, backward Euler, elastic stage, zero shear…) | ASDP | ASDP | yes | J.A. Abell | Template plasticity framework for soils and rock: yield surfaces, flow rules, hardening and integration options |
| `nDMaterial PressureDependMultiYield02 -closeGap` | feat/pdmy02-close-gap | feat/pdmy02-close-gap (section of the material page) | yes | J.A. Abell | Volume opened at zero pressure must close before pressure returns |
| `nDMaterial PressureDependMultiYield02 -minStiffPress` | feat/pdmy02-min-stiff-press | feat/pdmy02-min-stiff-press (section of the material page) | yes | J.A. Abell | Moduli computed at a mean pressure of at least pMin, against mesh-dependent acceleration spikes at low confinement |
| PressureDependMultiYield02 shared surface table (memory) | feat/pdmy02-lean | feat/pdmy02-lean (section "Memory and per-material surfaces" of the material page) | yes | J.A. Abell | Surface sizes and moduli stored once per material, 736 B less per Gauss point; setParameter frictionAngle/cohesion now rebuilds the surfaces of all copies |
| `ExplicitBathe -lnvd` | feat/explicit-bathe-lnvd | feat/explicit-bathe-lnvd | yes | J.A. Abell | Local non-viscous damping for pseudo-static runs with the explicit Bathe integrator |
| Tri31 / SixNodeTri `-doInitDisp` | feat/tri-init-disp | feat/tri-init-disp | yes | J.A. Abell | Start triangles from the current displacements (stress-free activation) |
| `element tri6n ... -lumped HRZ` | feat/tri6-hrz | feat/tri6-hrz (section of the SixNodeTri page, on feat/tri-init-disp) | yes | J.A. Abell | HRZ lumped mass for the 6-node triangle (corners 3/57, mid-sides 16/57; positive, body forces with the same weights) so it runs with explicit integrators; critical step 0.59 h/c_p |
| `system Diagonal -lumped` | feat/tcl-diagonal-lumped | feat/tcl-diagonal-lumped | yes | J.A. Abell | Lumped-mass option of the Diagonal and MPIDiagonal solvers in Tcl |
| split elastic boundary | feat/split-elastic-boundary | feat/split-elastic-boundary | yes | J.A. Abell | Two half-property elastic branches in one quad or brick |
| run log | feat/esmeralda-runlog | feat/esmeralda-runlog | yes | J.A. Abell | Optional record of each run (script, errors, finish) for cluster run databases |
| `nDMaterial LadrunoConcrete3D`, `uniaxialMaterial LadrunoUniaxialJ2` | feat/ladruno-concrete-snapshot | feat/ladruno-concrete-snapshot (a page each, with verified examples) | yes | N. Mora-Bowen | CDPM2-type plastic-damage concrete with crack-band regularization, and a uniaxial Voce + Chaboche J2 material with Lemaitre damage |
| `element LadrunoEmbeddedRebar` | feat/ladruno-brick-rebar | feat/ladruno-brick-rebar (element page, example); feat/ladruno-bondslip (bond and `-yieldPen`, in the LadrunoBondSlip page) | yes | N. Mora-Bowen, J.A. Abell | Ties a rebar node to a host solid element, with a bond-slip law and yield penetration; bar nodes may have 6 DOFs (beam bars, translations tied; feat/ladruno-rebar-mixed-ndf, J.A. Abell) |
| `element LadrunoBrick` | feat/ladruno-brick-rebar | feat/ladruno-brick-rebar (element page, cantilever example) | yes | N. Mora-Bowen | 8-node hexahedron with standard, B-bar, reduced, SSP and EAS formulations, and corotational, finite-strain and hypoelastic kinematics |
| `element LadrunoCPML` | feat/ladruno-cpml | feat/ladruno-cpml (element page, strip and half-space examples) | yes | N. Mora-Bowen | Convolutional perfectly matched layer (CFS-PML) for 2D and 3D wave problems, using displacement DOFs only, plus a Biot u-p variant |
| `element LadrunoSplitAbsorbingBoundary` | feat/split-elastic-boundary | feat/split-elastic-boundary (element page) | yes | J. A. Abell | Split elastic absorbing boundary: two coincident half-property elastic branches in one quad/brick, with a passive relative-velocity connector whose taper is given per node or computed from `-box`/`-L` |
| `element BezierTet10` | feat/bezier-tet10 | feat/bezier-tet10 (element page, self-weight column example; -basis lagrange / -lumped HRZ section with lumping example) | yes | N. Mora-Bowen, P. Palacios; Lagrange/HRZ option J.A. Abell | Quadratic Bézier tetrahedron with positive lumped mass, for explicit dynamics; optional Lagrange basis with HRZ mass (less dispersion) |

## Not documented

| Command / option | Code branch | Author | Description |
|---|---|---|---|
| `integrator LadrunoHHT`, `LadrunoGeneralizedAlpha` | feat/ladruno-ddm-integrators | N. Mora-Bowen | HHT and generalized-alpha with DDM response sensitivities |
| `integrator LadrunoArcLength`, `LadrunoIndirectControl`, `LadrunoDynamicRelaxation`, `ladrunoDR` | feat/ladruno-brick-rebar | N. Mora-Bowen | Static path-following and dynamic-relaxation solvers |
| `integrator CentralDifferenceLadruno`, `constraints LadrunoProjection` | feat/ladruno-brick-rebar | N. Mora-Bowen | Leap-frog explicit integrator and its constraint handler |
| `test LadrunoStabilizedUnbalance` | feat/ladruno-brick-rebar | N. Mora-Bowen | Convergence test on the stabilized unbalanced force |
| Contact: `LadrunoContact`, `contactSurface`, `contactPlane`, `ladrunoContactForce/Info`, `ladrunoBegin/EndAugment`, `ladrunoMortarPenetration`, `ladrunoEdgePenetration`, `ladrunoMortarTieResidual` | feat/ladruno-brick-rebar | N. Mora-Bowen | Node-to-segment and mortar penalty contact with augmentation |
| `LadrunoTie` | feat/ladruno-brick-rebar | N. Mora-Bowen | Generates ties between non-matching surfaces |
| `nDMaterial LogStrain`, `LogStrain2D`, `StagedStrain`, `StagedDefGrad`, `InitDefGrad` | feat/ladruno-brick-rebar | N. Mora-Bowen, P. Palacios, J.A. Abell | Finite-strain (Hencky) wrappers and stress-free staged activation |
| `modalResponseHistory`, `frequencyResponse`, `steadyStateDynamics`, `complexEigen`, `randomResponse`, `responseSpectrumPerMode` | feat/ladruno-brick-rebar | N. Mora-Bowen | Modal-superposition, frequency-domain, complex modal and random-vibration analyses |
| `criticalTimeStep` | feat/ladruno-brick-rebar | N. Mora-Bowen | Per-element estimate of the explicit critical time step |
| `recorder Monitor`, `recorder ladruno` | feat/ladruno-brick-rebar | N. Mora-Bowen | Live HDF5 stream of nodal values, and the Ladruño results recorder |
| `element KinematicCoupling`, `DistributingCoupling` | feat/coupling-elements | N. Mora-Bowen, P. Palacios, J.A. Abell | Rigid (RBE2-type) and distributing (RBE3-type) coupling |
| `system PARDISO` | feat/pardiso-solver | N. Mora-Bowen | Intel MKL PARDISO sparse direct solver |
| `ContinuationTimeSeries`, `setArcLength` | feat/continuation-methods | M. Petracca, J.A. Abell | Continuation (arc-length) control through a time series |
| `recorder EnergyBalance` | feat/energy-balance-recorder | J.A. Abell | Records the energy terms of the model and their balance |
| `element TenNodeTetrahedronThermal`, `ThermalBoundaryTri6`, `pattern ThermalVolumetric`, `-ThermalHeatSource`, `-ThermalBoundaryConditionTemperature` | feat/thermal-tet10 | J.A. Abell, J. Larenas | Transient heat conduction with quadratic tetrahedra |
| `nDMaterial TimeVarying` | feat/timevarying-material | J.A. Abell | Material whose properties evolve in time (e.g. curing concrete) |
| `nDMaterial TimeVaryingEC` (experimental), `-allowIncrease`; `NDMaterial::getUnloadingTangent` | feat/timevarying-ec | J.A. Abell | TimeVarying with a state-evolution correction, for decreasing properties (degradation); uses the wrapped material's unloading stiffness when it provides one (ASDConcrete3D) |
| STKO aliases `ASDTet`, `ASDTet10`, `ASDEmbeddedNodeElementTet10` | feat/stko-tcl-aliases | J.A. Abell | Command names expected by STKO for tetrahedra and embedded nodes |
| H5DRM `-lysmerVelocityLoader`, cfactor hold | feat/h5drm-cfactor-hold-final | J.A. Abell | Domain reduction method input options |

Not checked: Nico may keep notes for his components in nmorabowen/OpenSees (`nmb/ladruno`); none are in OpenSeesDocumentation.
