.. _LadrunoBrick:

LadrunoBrick Element
^^^^^^^^^^^^^^^^^^^^

This command is used to construct an eight-node hexahedral solid element with a choice of formulation:
standard full integration, mean-dilatation B-bar, single-point reduced integration with hourglass control,
stabilized single-point integration, or enhanced assumed strain. It can also run with corotational,
finite-strain or hypoelastic large-deformation kinematics. The element has three translational degrees of
freedom per node.

The ``std``, ``bbar`` and ``ssp`` formulations reproduce the :ref:`stdBrick`, :ref:`bbarBrick` and
:ref:`SSPbrick` elements, so one command covers all of them.

.. tabs::

   .. tab:: Tcl

      .. function:: element LadrunoBrick $eleTag $n1 $n2 $n3 $n4 $n5 $n6 $n7 $n8 $matTag <-formulation $form> <-geom $geom> <-corotTangent $ct> <-hourglass $hgType <$hgCoeff>> <-hourglassFloor $s> <-hgDamage $mode> <-hgLegacy> <-bulkViscosity $b1 $b2> <-lumped> <-b $bx $by $bz> <-damp $dampTag>

   .. tab:: Python

      .. code-block:: python

         ops.element('LadrunoBrick', eleTag, *eleNodes, matTag, '-formulation', form, ...)

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $eleTag, |integer|, unique element tag.
   $n1 ... $n8, 8 |integer|, "the eight nodes: $n1-$n4 counter-clockwise on one face, $n5-$n8 on the opposite face, $n5 opposite $n1 (the same ordering as :ref:`stdBrick`)."
   $matTag, |integer|, "tag of a 3D nDMaterial."
   -formulation $form, |string|, "``std`` (default), ``bbar``, ``uri``, ``ssp`` or ``eas``; see below. ``-form`` is an alias."
   -geom $geom, |string|, "kinematics: ``linear`` (default), ``corot``, ``finite`` or ``hypo``; see below."
   -corotTangent $ct, |string|, "with ``-geom corot`` only: ``v2`` (default), ``lever`` or ``consistent``."
   -hourglass $hgType <$hgCoeff>, "|string| |float|", "``uri`` only: ``stiffness`` (default), ``physical`` or ``viscous``, with an optional coefficient (default 0.05 for ``stiffness``, 0.1 for ``viscous``)."
   -hourglassFloor $s, |float|, "lower bound, in [0, 1], on the factor that scales the ``ssp`` and ``uri stiffness`` stabilization down as the material damages (default 1e-4). 1 keeps it elastic."
   -hgDamage $mode, |string|, "where that damage is read: ``gauss`` (default) or ``centroid``."
   -hgLegacy, , "stabilization as in earlier versions (floor 0.01, damage at the centroid)."
   -bulkViscosity $b1 $b2, 2 |float|, "linear and quadratic bulk-viscosity coefficients for explicit analysis (default 0, off); ``std``/``bbar`` with ``-geom linear`` only. ``-bv`` is an alias."
   -lumped, , "lumped mass matrix (default consistent)."
   -b $bx $by $bz, 3 |float|, "body force per unit volume (optional, default 0)."
   -damp $dampTag, |integer|, "tag of a damping object (``std``/``bbar`` with ``-geom linear`` or ``corot``)."

Formulations
""""""""""""

``std``
   Full 2×2×2 Gauss integration of the displacement element. Locks in bending (shear locking) on coarse meshes and
   in nearly incompressible materials (volumetric locking).

``bbar``
   Mean-dilatation B-bar: the volumetric strain is taken constant over the element, which removes volumetric
   locking. It does not remove shear locking.

``uri``
   One-point (centroid) integration with Flanagan–Belytschko hourglass control. ``stiffness`` adds an hourglass
   stiffness proportional to the shear modulus; ``physical`` uses the assumed-strain hourglass resistance of
   Belytschko and Bindeman; ``viscous`` adds a damping force resisting the hourglass velocity and no stiffness, so
   it is for explicit analysis only (the tangent is singular otherwise). The cheapest option for explicit analysis.

``ssp``
   Stabilized single-point integration (the formulation of :ref:`SSPbrick`): B-bar at the centroid with a
   statically condensed stabilization. Free of both locking types in the test below.

``eas``
   Simo–Rifai enhanced assumed strain, 9 internal parameters condensed at element level, full 2×2×2 integration.

For a softening material (one that reports a ``damage`` response, such as ``ASDConcrete3D``), the stabilization of
``ssp`` and ``uri stiffness`` is based on the elastic shear modulus scaled by :math:`\max(s, 1-\omega)`, with
:math:`\omega` the material damage and :math:`s` the ``-hourglassFloor``.

Kinematics
""""""""""

``linear``
   Small displacements and strains.

``corot``
   Small strains with large rotations (element-independent corotational formulation). ``std`` and ``bbar`` only.
   ``-corotTangent consistent`` uses the full derivative of the internal force; ``lever`` adds the rotational
   lever term to the default ``v2`` tangent (this changes stiffness-proportional Rayleigh damping, which is built
   from the tangent).

``finite``
   Large strains, updated Lagrangian, driven by the deformation gradient. Needs a finite-strain material such as
   ``nDMaterial LogStrain``. ``bbar`` gives the F-bar element, whose tangent is unsymmetric: use an unsymmetric
   solver (``UmfPack``, ``FullGeneral``, ``SparseGEN``). A finite-strain material is refused with any other
   ``-geom``.

``hypo``
   Large deformations with an unchanged small-strain material, through an objective rate form (Hughes–Winget
   increment). Meant for rate-form soil models such as ``PressureDependMultiYield02`` that cannot be wrapped in
   ``LogStrain``. ``std`` only, no ``-damp``.

Element recorder responses
""""""""""""""""""""""""""

* ``force``, ``stiff``, ``stiffInitial``.
* ``stress`` and ``strain``: 6 components at each Gauss point. ``stress3D6`` and ``strain3D6``: 6 components.
* ``material $i ...``: forwarded to the material at Gauss point $i.
* ``hourglassEnergy``: the stored stabilization energy (``ssp``, ``uri stiffness``) or the energy dissipated so far
  (``uri viscous``).
* ``hourglass`` (``ssp`` and ``uri stiffness``): the scale :math:`s`, the damage :math:`\omega`, and the work of the
  stabilization and of the material forces at the trial state; their sums over the mesh give the share of the load
  carried by the stabilization.
* ``charLength``: the element size passed to crack-band materials, :math:`V^{1/3}`.
* ``globalForce``, ``dampingForce``, ``dynamicForce``, ``inertialForce``.

Example
"""""""

A cantilever 10 long, 1 deep and 1 wide, ``E = 1000``, with a tip load of 1, is meshed with 10 elements along its
length and one through the depth, the coarse mesh that shows locking. Tip deflection divided by the Timoshenko beam
value :math:`PL^3/3EI + PL/\kappa GA`:

.. csv-table::
   :header: "formulation", ":math:`\nu = 0.25`", ":math:`\nu = 0.499`"
   :widths: 20, 20, 20

   ``std``, 0.662, 0.235
   ``bbar``, 1.151, 1.379
   ``eas``, 0.989, 0.836
   ``ssp``, 0.992, 0.979
   ``uri`` (``-hourglass stiffness``), 0.694, 0.831

``std``, ``bbar`` and ``ssp`` give the same deflections as ``stdBrick``, ``bbarBrick`` and ``SSPbrick`` to the
printed digits. ``std`` locks in shear, and more so when nearly incompressible. ``bbar`` removes the volumetric
locking but is too flexible on this mesh. ``ssp`` is within 3% in both cases.

The script prints this table: :download:`LadrunoBrick_cantilever.tcl <LadrunoBrick_cantilever.tcl>`

.. note::

   ``-damp`` and ``-bulkViscosity`` are dropped with a warning for formulations that do not support them.
   ``uri``, ``ssp`` and ``eas`` cannot be combined with ``-geom corot`` or ``-geom finite``.

Code developed by: **N. Mora-Bowen** (Ladruño fork of OpenSees). The ``std`` and ``bbar`` kernels are adapted from
Ed Love's ``Brick`` and ``BbarBrick``.

References
""""""""""

#. Flanagan, D.P., Belytschko, T. (1981). A uniform strain hexahedron and quadrilateral with orthogonal hourglass
   control. *International Journal for Numerical Methods in Engineering*, 17(5), 679–706.
#. Belytschko, T., Bindeman, L.P. (1993). Assumed strain stabilization of the eight node hexahedral element.
   *Computer Methods in Applied Mechanics and Engineering*, 105(2), 225–260.
#. Simo, J.C., Rifai, M.S. (1990). A class of mixed assumed strain methods and the method of incompatible modes.
   *International Journal for Numerical Methods in Engineering*, 29(8), 1595–1638.
#. Hughes, T.J.R., Winget, J. (1980). Finite rotation effects in numerical integration of rate constitutive
   equations arising in large-deformation analysis. *International Journal for Numerical Methods in Engineering*,
   15(12), 1862–1867.
