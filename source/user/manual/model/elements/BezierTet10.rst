.. _BezierTet10:

BezierTet10 Element
^^^^^^^^^^^^^^^^^^^

This command is used to construct a ten-node quadratic tetrahedron whose shape functions are quadratic Bernstein
(Bézier) polynomials instead of the Lagrange polynomials of :ref:`TenNodeTetrahedron`. Bernstein functions are
non-negative, so the lumped mass is positive at every node, which makes the element usable in explicit dynamics,
where the quadratic Lagrange tetrahedron is not. A B-bar option removes volumetric locking for nearly incompressible
materials. The element is the formulation of Kadapa (2019). It has three translational degrees of freedom per node
and is meshed exactly like a ten-node tetrahedron.

.. tabs::

   .. tab:: Tcl

      .. function:: element BezierTet10 $eleTag $n1 ... $n10 $matTag <-bbar> <-cMass> <-rho $rho> <-bodyForce $bx $by $bz> <-basis $basis> <-lumped $lump> <-explicit>

   .. tab:: Python

      .. code-block:: python

         ops.element('BezierTet10', eleTag, *eleNodes, matTag, '-bbar', '-cMass', '-rho', rho, '-bodyForce', bx, by, bz, '-basis', basis, '-lumped', lump, '-explicit')

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $eleTag, |integer|, unique element tag.
   $n1 ... $n10, 10 |integer|, "the four vertices, then the six mid-edge nodes on edges 1-2, 2-3, 1-3, 1-4, 3-4, 2-4 (the order of :ref:`TenNodeTetrahedron`). Either orientation of the vertices is accepted."
   $matTag, |integer|, "tag of a 3D nDMaterial."
   -bbar, , "mean-dilatation B-bar: the volumetric strain is averaged over the element (nearly incompressible materials)."
   -cMass, , "consistent mass matrix. The default is the lumped mass :math:`\rho V_e/10` at every node, for explicit analysis."
   -rho $rho, |float|, "mass density (default: the material's density)."
   -bodyForce $bx $by $bz, 3 |float|, "body force per unit volume. Applied in full unless an element load of type ``-selfWeight`` is defined, which then scales it by its factors and the load factor (as in :ref:`TenNodeTetrahedron`)."
   -basis $basis, |string|, "``bernstein`` (default) or ``lagrange``. See :ref:`BezierTet10-lagrange` below."
   -explicit, , "explicit-only storage: the element keeps no mass cache and no cached initial stiffness (a 30×30 matrix each, about 14 KB per element together) and forms them when asked. Results are identical. Use it for explicit runs with many elements, where the integrator assembles the mass once."
   -lumped $lump, |string|, "lumping of the mass when ``-cMass`` is not given: ``rowsum`` (default for ``bernstein``, :math:`\rho V_e/10` per node) or ``HRZ`` (default for ``lagrange``)."

The command name ``bezierTet10`` is also accepted.

Formulation
"""""""""""

With barycentric coordinates :math:`L_1 \dots L_4`, the shape functions are :math:`L_i^2` at the vertices and
:math:`2L_iL_j` at the mid-edge nodes. They are integrated with a 4-point rule (stiffness, internal force, mass, the
B-bar average). The geometry is mapped from the node coordinates through the same Bernstein basis, after converting
the mid-edge nodes to control points (Kadapa 2019, eqs. 11–13), so any ten-node tetrahedral mesh can be used as is.

.. warning::

   **Mid-edge degrees of freedom are control values, not displacements.**
   At the vertices the Bernstein basis interpolates, and displacements, loads and boundary conditions mean what they
   mean for any other element. At the six mid-edge nodes they do not:

   * ``nodeDisp`` and node recorders at a mid-edge node give the Bernstein control value
     :math:`c = 2\,u(\text{midpoint}) - (u_a + u_b)/2`, not the displacement at that point. Post-process results
     from the vertices or from the Gauss points.
   * A non-zero imposed displacement at a mid-edge node imposes a control value. Zero values (``fix``) behave as
     usual.
   * Nodal forces at mid-edge nodes are conjugate to the Bernstein functions. For a uniform traction :math:`q` on a
     face of area :math:`A`, put :math:`qA/6` on **each** of the face's six nodes. The usual ten-node rule
     (nothing at the vertices, :math:`qA/3` at the mid-edges) has the same resultant but represents an
     oscillating traction, which can push surface Gauss points of an inelastic material into states the real load
     never reaches.

The current version is validated for straight-sided elements (mid-edge nodes at the edge midpoints); a warning is
printed for curved ones. Only small-displacement kinematics are available in this build.

.. _BezierTet10-lagrange:

Lagrange basis and HRZ lumped mass
""""""""""""""""""""""""""""""""""

``-basis lagrange`` turns the element into the standard isoparametric quadratic tetrahedron: the shape functions are
:math:`L_i(2L_i-1)` at the vertices and :math:`4L_iL_j` at the mid-edge nodes, every degree of freedom is the
displacement at its node (the warning above does not apply), and curved elements are allowed. The stiffness is the
same as that of :ref:`TenNodeTetrahedron` (same 4-point rule).

The row sum of the Lagrange mass is negative at the vertices (:math:`-\rho V_e/20`), so this basis is lumped with
the Hinton-Rock-Zienkiewicz (HRZ) rule: the diagonal of the consistent mass, scaled so that it adds up to the element
mass. For a straight-sided element this puts :math:`\rho V_e/36` at each vertex and :math:`4\rho V_e/27` at each
mid-edge node. ``-lumped rowsum`` is rejected with this basis; ``-cMass`` gives the consistent mass.
``-lumped HRZ`` can also be used with the Bernstein basis.

With the HRZ mass the body force is distributed with the same nodal weights (the self-weight is exactly
:math:`M g`, as for the default row-sum Bernstein element). With ``-cMass`` it is the consistent load.

Why: with lumped mass the Lagrange basis has much less dispersion. A fixed-free elastic shear column
(:math:`V_s = 200`, :math:`H = 100`, 10 m tetrahedra, gmsh mesh, ``CentralDifferenceLadruno`` with
``system Diagonal -lumped``, free vibration) gives these frequency errors against :math:`(2n-1)V_s/4H`:

.. csv-table::
   :header: "elements per wavelength", "Bernstein, row sum", "Lagrange, HRZ"
   :widths: 10, 10, 10

   13.3, -0.84 %, -0.24 %
   8.0, -2.25 %, -0.56 %
   5.7, -4.43 %, -1.11 %
   4.4, -7.24 %, -1.79 %
   3.6, -10.6 %, -2.52 %

The price is a smaller critical time step, about 0.64 times that of the Bernstein element on the same mesh
(6.8 against 10.5 ms on a structured version of the column, from ``CentralDifferenceLadruno -cfl``).

The two bases cannot share a mid-edge node: the node is a control point on one side and a physical node on the
other, so the displacement field is not continuous across the face. Use one basis per connected mesh.

The script below checks the nodal distribution of the self-weight of one element (:math:`V_e = 4`,
:math:`\rho g = 1`) for each option:

.. code-block:: none

   bernstein rowsum    vertices 0.400000  mid-edges 0.400000  sum 4.000000
   bernstein HRZ       vertices 0.500000  mid-edges 0.333333  sum 4.000000
   lagrange  HRZ       vertices 0.111111  mid-edges 0.592593  sum 4.000000
   lagrange  -cMass    vertices -0.200000  mid-edges 0.800000  sum 4.000000

:download:`BezierTet10_lumping.tcl <BezierTet10_lumping.tcl>`

Element recorder responses
""""""""""""""""""""""""""

* ``force``: 30 resisting force components.
* ``stiffness``: the 30×30 tangent.
* ``stress``, ``strain``: 6 components at each of the 4 Gauss points.
* ``gaussPoint``: the coordinates of the 4 Gauss points.
* ``material $i ...``: forwarded to the material at Gauss point $i.
* ``charLength``: the characteristic length passed to crack-band materials.

The element also forwards ``setParameter`` calls to its materials, so material parameters can be updated during the
analysis (for example the ``StagedStrain`` wrapper, or ``minStiffPress`` of ``PressureDependMultiYield02``).

Example
"""""""

A soil column 1 × 1 × 10 under its own weight (:math:`\gamma = 20`, :math:`E = 10^4`, :math:`\nu = 0.3`), base fixed,
sides on rollers, meshed with 30 tetrahedra. The exact settlement
:math:`w(z) = -(\gamma/M)(Hz - z^2/2)`, with :math:`M` the constrained modulus, is quadratic, so a quadratic element
reproduces it. The script compares BezierTet10 with TenNodeTetrahedron on the same mesh:

.. code-block:: none

   BezierTet10        top w = -0.074286 (exact -0.074286)  max error: vertices 1.7e-16, mid-edge vs w(z) 7.4e-04, mid-edge vs control value 1.4e-16
   TenNodeTetrahedron top w = -0.074286 (exact -0.074286)  max error: vertices 1.7e-16, mid-edge vs w(z) 1.4e-16, mid-edge vs control value 7.4e-04

Both are exact at the vertices. At the mid-edge nodes BezierTet10 holds the control values and TenNodeTetrahedron the
displacements, as described in the warning above.

:download:`BezierTet10_column.tcl <BezierTet10_column.tcl>`

Code developed by: **N. Mora-Bowen, P. Palacios** (Ladruño fork of OpenSees), with J.A. Abell.

References
""""""""""

#. Hinton, E., Rock, T. and Zienkiewicz, O.C. (1976). A note on mass lumping and related processes in the finite
   element method. *Earthquake Engineering and Structural Dynamics*, 4(3), 245–249. doi:10.1002/eqe.4290040305
#. Kadapa, C. (2019). Novel quadratic Bézier triangular and tetrahedral elements using existing mesh generators:
   Applications to linear nearly incompressible elastostatics and implicit and explicit elastodynamics.
   *International Journal for Numerical Methods in Engineering*, 117(5), 543–573. doi:10.1002/nme.5967
