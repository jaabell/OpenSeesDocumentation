.. _LadrunoCPML:

LadrunoCPML Element
^^^^^^^^^^^^^^^^^^^

This command is used to construct a convolutional perfectly matched layer (C-PML) element: a layer of elements
placed around a truncated elastic domain that absorbs the waves leaving it, for 2D (plane strain) and 3D wave
propagation problems. It uses the non-split, complex-frequency-shifted (CFS) formulation of Matzen (2011) and Xie
et al. (2014).

Unlike the :ref:`PML` elements, the element has only displacement degrees of freedom (``-ndf 2`` in 2D, ``-ndf 3``
in 3D), so the layer shares nodes with an ordinary solid mesh with no ``equalDOF`` or extra nodal unknowns. The memory
variables of the stretching live at the Gauss points and the element matrices are symmetric, so the symmetric
solvers can be used. Inside the interior domain the element reduces exactly to a linear elastic solid element.

.. tabs::

   .. tab:: Tcl

      .. function:: element LadrunoCPML $eleTag $n1 ... $nk (-E $E -nu $nu -rho $rho | -mat $matTag <-rho $rho>) (-box $xmin $xmax $ymin $ymax <$zmin $zmax> | -plane -x0 $x0 $y0 <$z0> -n $nx $ny <$nz>) -L $L <-m $m> <-R0 $R0> <-kappaMax $kappaMax> <-alphaMax $alphaMax | -f0 $f0> <-thick $t> <-lumped> <-stage $stage> <-shape $shape> <-b $bx $by <$bz>>

   .. tab:: Python

      .. code-block:: python

         ops.element('LadrunoCPML', eleTag, *eleNodes, '-mat', matTag,
                     '-box', xmin, xmax, ymin, ymax, '-L', L, ...)

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $eleTag, |integer|, unique element tag.
   $n1 ... $nk, k |integer|, "element nodes; the number of nodes and the model dimension give the element shape (see below)."
   -E $E -nu $nu -rho $rho, 3 |float|, "Young's modulus, Poisson's ratio (-1 < nu < 0.5) and mass density of the layer."
   -mat $matTag, |integer|, "alternatively, take E, nu and rho from an ``ElasticIsotropic`` nDMaterial (the only type accepted). They are copied when the element is created. ``-rho`` overrides the material density."
   -box ..., 4 or 6 |float|, "the interior domain as a box: the layer is the region outside it (see Layer geometry)."
   -plane -x0 ... -n ..., 2+2 or 3+3 |float|, "alternatively, a planar layer: a point on its inner face and its outward normal. ``-normal`` is an alias of ``-n``."
   -L $L, |float|, "layer thickness. With ``-box`` one value applies to every direction; ``-L $Lx $Ly <$Lz>`` or ``-Lx``, ``-Ly``, ``-Lz`` give one per direction."
   -m $m, |float|, "exponent of the grading profile (default 2). ``-mDeg`` is an alias."
   -R0 $R0, |float|, "target reflection coefficient of the continuous layer at normal incidence, 0 < R0 < 1 (default 1e-4)."
   -kappaMax $kappaMax, |float|, "maximum real coordinate stretching, >= 1 (default 5). ``-kappa`` is an alias."
   -alphaMax $alphaMax, |float|, "maximum frequency shift, >= 0, in rad/s (default :math:`10\pi`). ``-alpha`` is an alias."
   -f0 $f0, |float|, "alternatively, a dominant frequency in Hz; sets :math:`\alpha_{max} = \pi f_0`."
   -thick $t, |float|, "2D only: element thickness (default 1). ``-thickness`` is an alias."
   -lumped, , "HRZ (diagonally scaled) lumped mass, applied consistently to the whole stretched inertia operator (default consistent mass)."
   -stage $stage, |integer|, "0: plain elastic element, for a static gravity stage; 1: absorbing layer (default 1). See Staging."
   -shape $shape, |string|, "``T6`` (default) or ``BT6`` (Bezier) for 6-node triangles, ``TET10`` (default) or ``BTET10`` (Bezier) for 10-node tetrahedra. Other values only check the node count."
   -b $bx $by <$bz>, 2 or 3 |float|, "body force per unit volume (default 0). ``-body`` is an alias."

Element shapes and node order
"""""""""""""""""""""""""""""

.. csv-table::
   :header: "Model", "Nodes", "Shape", "Gauss points", "Node order"
   :widths: 8, 8, 25, 10, 40

   2D, 3, T3 linear triangle, 1, counter-clockwise
   2D, 4, Q4 bilinear quadrilateral, 4, "counter-clockwise, as :ref:`quad`"
   2D, 6, T6 quadratic triangle (``-shape BT6``: Bezier triangle), 3, "corners 1-3, then mid-edge nodes 4 (edge 1-2), 5 (2-3), 6 (3-1)"
   3D, 4, TET4 linear tetrahedron, 1, as :ref:`FourNodeTetrahedron`
   3D, 8, H8 trilinear hexahedron, 8, "as :ref:`stdBrick`"
   3D, 10, TET10 quadratic tetrahedron (``-shape BTET10``: Bezier), 4, "as :ref:`TenNodeTetrahedron` (gmsh order)"
   3D, 20, H20 serendipity hexahedron, 8, "as :ref:`TwentyNodeBrick`"

Formulation
"""""""""""

Along each direction :math:`m` the layer stretches the coordinate in the frequency domain:

.. math::

   s_m(\omega) = \kappa_m + \frac{d_m}{\alpha_m + i\omega}

where, at each Gauss point, :math:`\bar\xi_m \in [0, 1]` is its depth into the layer divided by the layer thickness
:math:`L_m`:

.. math::

   d_m = d_0\,\bar\xi_m^{\,m}, \qquad
   d_0 = -\frac{(m+1)\,V_p \ln R_0}{2 L_m}, \qquad
   \kappa_m = 1 + (\kappa_{max} - 1)\,\bar\xi_m^{\,m}, \qquad
   \alpha_m = \alpha_{max}\,(1 - \bar\xi_m)

with :math:`V_p = \sqrt{(\lambda + 2\mu)/\rho}`. Outside the layer (:math:`\bar\xi_m = 0`) there is no stretching
and the element is a plain elastic element. The damping :math:`d_m` absorbs propagating waves; :math:`\kappa_m > 1`
also damps evanescent waves and waves near grazing incidence; the frequency shift :math:`\alpha_m > 0` (the "CFS"
part) suppresses the slow late-time growth of the unshifted PML and absorbs low frequencies less, so set ``-f0``
near the dominant frequency of the input, or use the default.

The stretched elastodynamic equation is written in the time domain without auxiliary fields: each rational factor of
:math:`s_m` is a first-order filter, integrated exactly over a step for a piecewise-linear input (recursive
convolution). The element therefore contributes a stiffness, a damping and a mass matrix that depend on the time
step, all symmetric, and needs no special solver.

Layer geometry
""""""""""""""

``-box $xmin $xmax $ymin $ymax <$zmin $zmax>``
   The bounds of the interior (physical) domain. The depth of a Gauss point into the layer is measured separately in
   each direction, so face, edge and corner regions of the layer are handled by the same element. To leave a free
   surface or a symmetry plane unstretched, put the corresponding bound beyond the mesh: for a free surface at
   :math:`y = 0`, use :math:`y_{max} = 10^6`.

``-plane -x0 $x0 $y0 <$z0> -n $nx $ny <$nz>``
   A single planar layer of any orientation: the depth is :math:`\max(0, \mathbf{n}\cdot(\mathbf{x} - \mathbf{x}_0))`
   along the outward normal :math:`\mathbf{n}`. Positional values are also accepted:
   ``-plane $x0 $y0 <$z0> $nx $ny <$nz> <$L>``.

All elements of a layer should be given the same box (or plane) and thickness. A layer of 8 to 10 elements is a
good start; the examples below show the effect of the thickness.

Staging
"""""""

A layer created with ``-stage 0`` behaves as a plain elastic element (no absorption), so that a static gravity stage
can be run with it in place. Switch it to the absorbing layer after the static stage with either

.. code-block:: tcl

   parameter 1 element $eleTag stage
   updateParameter 1 1

or ``updateMaterialStage -material $eleTag -stage 1``, where the argument after ``-material`` is the **element tag**
(a material tag of the interior soil does not switch the layer). On the switch the element keeps the committed
static displacement and force, and absorbs only the dynamic part of the response from then on, so the static
equilibrium is kept with no jump.

Body forces given with ``-b`` act at every step. When an ``eleLoad -type -selfWeight`` or ``-BrickSelfWeight`` is
applied to the element, the body force is applied through that load pattern instead (scaled by its time series and,
for ``-selfWeight``, by its factors).

Coupled u-p mode (``-up``)
""""""""""""""""""""""""""

With ``-up`` the element is a C-PML for a saturated porous medium in the Biot u-p approximation: nodes carry
``ndm + 1`` degrees of freedom (displacements and pore pressure), and the Darcy flow, storage and coupling terms are
stretched too. The extra arguments are

``-up -Kf $Kf -poro $n -rhoF $rhoF (-perm $k1 <$k2 <$k3>> | -permH $kh1 <$kh2 <$kh3>> -gammaW $gw) <-alphaB $alphaB> <-Ks $Ks> <-stab off|auto <$a0>|manual $a> <-pOrder equal|linear> <-formulation std|bbar> <-fluidBody $gx $gy <$gz>>``

with :math:`K_f` the fluid bulk modulus, :math:`n` the porosity, :math:`\rho_f` the fluid density, the mobility
:math:`k` (permeability over fluid viscosity) or the hydraulic conductivity :math:`k_h` with the fluid unit weight
:math:`\gamma_w`, the Biot coefficient :math:`\alpha_B` (default 1) and the grain bulk modulus :math:`K_s` (default
incompressible grains). In this mode ``-rho`` is the mixture density and ``-b`` is the gravity acceleration. The
tangent is unsymmetric: use ``UmfPack``, ``SparseGEN`` or ``FullGeneral``. In the Ladruño fork this mode is verified
against its ``LadrunoUP`` element, which is not part of this build.

Integrators
"""""""""""

The element needs the trial velocity at the end of the step. It absorbs correctly with ``Newmark``, ``HHT``,
``GeneralizedAlpha``, ``TRBDF2``, ``ExplicitDifference``, ``ExplicitBathe`` and ``CentralDifferenceLadruno``
(checked with the strip example below).

.. warning::

   With ``integrator CentralDifference`` or ``CentralDifferenceAlternative`` the layer does **not** absorb: the
   pulse in the strip example comes back as from a fixed end, with no error or warning. Use one of the integrators
   above.

Element recorder responses and parameters
"""""""""""""""""""""""""""""""""""""""""

* ``force``, ``stiff``, ``stiffInitial``, ``damp``, ``mass``: element force vector and matrices.
* ``stage``: the current stage.
* ``energy`` (also ``power``): despite the name, the power :math:`\dot{\mathbf{u}}^T\mathbf{f}_{int}` that the
  nodes deliver to the element at the current step (a rate, not an accumulated energy).
* Parameters (``parameter ... element $eleTag``): ``stage``, ``E``, ``nu``, ``rho``, and with ``-up`` also ``Kf``,
  ``poro``, ``alphaB``, ``Ks``, ``xPerm``, ``yPerm``, ``zPerm``.

Examples
""""""""

**Reflection from the end of a strip.** A plane-strain strip one element high (vertical displacements fixed, so only
P waves travel, :math:`V_p` = 245 m/s) has a 10 m interior of 0.25 m :ref:`quad` elements and ends at a fixed end
or at a ``LadrunoCPML`` layer of thickness :math:`L`, with the default parameters. A half-sine force pulse 0.01 s long
(wavelength about 2.5 m, 10 elements) is applied at :math:`x = 0`. The reflected wave is the difference between the
velocity at :math:`x = 5` and that of a strip too long to reflect anything during the run:

.. csv-table::
   :header: "end of the strip", "reflected / incident peak velocity"
   :widths: 30, 20

   fixed, 0.967
   "LadrunoCPML, L = 0.5 (2 elements)", 0.157
   "LadrunoCPML, L = 1.0 (4 elements)", 0.020
   "LadrunoCPML, L = 2.0 (8 elements)", 0.0097
   "LadrunoCPML, L = 4.0 (16 elements)", 0.0104

Beyond 8 elements the reflection stays near 1% of the incident pulse: the error is then set by the mesh resolution
of the pulse, not by the layer. The script prints this table:
:download:`LadrunoCPML_strip.tcl <LadrunoCPML_strip.tcl>`

**A half-space with a free surface.** A plane-strain half-space, interior :math:`|x| \le 20` m and
:math:`-20 \le y \le 0` m, 0.5 m quads, is loaded by a vertical force pulse (half-sine, 0.04 s) at the surface. It is
closed either by fixed nodes on the sides and bottom or by a 4 m (8 element) ``LadrunoCPML`` layer around them,
corners included, with ``-box -20 20 -20 1e6`` so that the free surface is not stretched. Kinetic energy of the
interior, over its largest value before the first wave reaches the boundary (0.08 s):

.. csv-table::
   :header: "t (s)", "fixed boundary", "LadrunoCPML"
   :widths: 10, 15, 15

   0.1, 0.880, 0.931
   0.2, 1.041, 0.209
   0.4, 0.945, 0.0068
   0.6, 1.219, 0.0067
   0.8, 0.818, 0.0046

With fixed boundaries the energy stays in the model; with the layer the P, S and Rayleigh waves leave it, and less
than 1% of the energy remains after 0.4 s. The script (about a minute):
:download:`LadrunoCPML_halfspace.tcl <LadrunoCPML_halfspace.tcl>`

.. note::

   The layer is linear elastic. Give it the elastic properties of the material next to it; for a nonlinear soil,
   those of the soil near the boundary.

Code developed by: **N. Mora-Bowen** (Ladruño fork of OpenSees).

References
""""""""""

#. Matzen, R. (2011). An efficient finite element time-domain formulation for the elastic second-order wave
   equation: a non-split complex frequency shifted convolutional PML. *International Journal for Numerical Methods
   in Engineering*, 88(10), 951–973.
#. Xie, Z., Komatitsch, D., Martin, R., Matzen, R. (2014). Improved forward wave propagation and adjoint-based
   sensitivity kernel calculations using a numerically stable finite-element PML. *Geophysical Journal
   International*, 198(3), 1714–1747.
#. Kuzuoglu, M., Mittra, R. (1996). Frequency dependence of the constitutive parameters of causal perfectly matched
   anisotropic absorbers. *IEEE Microwave and Guided Wave Letters*, 6(12), 447–449.
#. Collino, F., Tsogka, C. (2001). Application of the perfectly matched absorbing layer model to the linear
   elastodynamic problem in anisotropic heterogeneous media. *Geophysics*, 66(1), 294–307.
#. Hinton, E., Rock, T., Zienkiewicz, O.C. (1976). A note on mass lumping and related processes in the finite
   element method. *Earthquake Engineering and Structural Dynamics*, 4(3), 245–249.
