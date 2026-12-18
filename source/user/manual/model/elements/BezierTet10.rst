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

      .. function:: element BezierTet10 $eleTag $n1 ... $n10 $matTag <-bbar> <-cMass> <-rho $rho> <-bodyForce $bx $by $bz>

   .. tab:: Python

      .. code-block:: python

         ops.element('BezierTet10', eleTag, *eleNodes, matTag, '-bbar', '-cMass', '-rho', rho, '-bodyForce', bx, by, bz)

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

#. Kadapa, C. (2019). Novel quadratic Bézier triangular and tetrahedral elements using existing mesh generators:
   Applications to linear nearly incompressible elastostatics and implicit and explicit elastodynamics.
   *International Journal for Numerical Methods in Engineering*, 117(5), 543–573. doi:10.1002/nme.5967
