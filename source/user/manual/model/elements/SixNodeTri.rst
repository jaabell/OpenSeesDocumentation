.. _SixNodeTri:

tri6n (SixNodeTri) Element
^^^^^^^^^^^^^^^^^^^^^^^^^^

This command constructs a 6-node, quadratic, plane-stress/plane-strain triangular
element with 3-point Gauss integration. The command name in OpenSees is ``tri6n``
(the underlying C++ class is named ``SixNodeTri``, but there is no ``SixNodeTri``
command -- only ``tri6n`` is registered in either interpreter). Use with
``-ndm 2 -ndf 2``.

.. function:: element tri6n $eleTag $iNode $jNode $kNode $lNode $nNode $mNode $thick $type $matTag <$pressure $rho $b1 $b2> <-doInitDisp $flag> <-lumped HRZ|rowsum>

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $eleTag, |integer|, unique element tag
   $iNode $jNode $kNode, |integer|, "the three corner nodes, in counter-clockwise order"
   $lNode $nNode $mNode, |integer|, "the three mid-edge nodes: $lNode on edge i-j, $nNode on edge j-k, $mNode on edge k-i"
   $thick, |float|, element thickness
   $type, |string|, material formulation: ``PlaneStrain`` or ``PlaneStress``
   $matTag, |integer|, tag of an nD material
   $pressure, |float|, surface pressure (optional; default 0.0)
   $rho, |float|, element mass density per unit volume (optional; default 0.0)
   $b1 $b2, |float|, constant body forces in the domain (optional; default 0.0)
   -doInitDisp $flag, |integer|, "optional: if $flag is non-zero, strains are measured relative to each node's displacement at the moment the element is added to the domain (default off, $flag = 0)"
   -lumped HRZ|rowsum, |string|, "optional: lumped mass, ``rowsum`` (default) or ``HRZ`` for explicit dynamics (see below)"

.. note::

   1. In Tcl the optional ``$pressure $rho $b1 $b2`` are read only when all four are given; leftover arguments are
      reported and ignored. In Python any leading subset may be given.

   2. ``-doInitDisp $flag`` may follow ``$matTag`` directly, or follow a fully-specified ``$pressure $rho $b1 $b2`` block; both parsers (Tcl and the Python/generic interpreter) accept either position. For example, both of the following are valid:

      .. code-block:: tcl

         element tri6n 1 1 2 3 4 5 6 1.0 PlaneStrain 1 -doInitDisp 1
         element tri6n 1 1 2 3 4 5 6 1.0 PlaneStrain 1 0.0 0.0 0.0 0.0 -doInitDisp 1

   3. **Node ordering.** The element uses standard quadratic (T6) area-coordinate
      shape functions. Corners $iNode, $jNode, $kNode must be given
      counter-clockwise; the mid-edge nodes are $lNode between $iNode and
      $jNode, $nNode between $jNode and $kNode, and $mNode between $kNode and
      $iNode (confirmed from ``SixNodeTri::shapeFunction``, where the
      area-coordinate products :math:`4L_1L_2`, :math:`4L_2L_3`,
      :math:`4L_1L_3` associate with $lNode, $nNode, $mNode respectively).

   4. **Integration.** Strains and stresses are evaluated at 3 interior Gauss
      points (the standard degree-2 triangular quadrature rule, weights
      1/6 each), one ``nDMaterial`` copy per integration point -- unlike
      :ref:`Tri31`, which uses a single centroidal point.

   5. Valid :ref:`elementRecorder` queries include ``forces``, ``stresses``,
      ``stressesAtNodes`` (stresses extrapolated from the 3 Gauss points to
      the 6 nodes), ``strains``, and ``material $matNum ...`` /
      ``integrPoint $matNum ...`` (response of the material at integration
      point $matNum, 1 to 3).

   6. The MPCO recorder (``SRC/recorder/MPCORecorder.cpp``) recognizes
      ``SixNodeTri`` and records it as geometry type ``Triangle_6N`` with the
      3-point Gauss-Legendre integration rule.

   7. **Staged construction.** With the default ``-doInitDisp 0``, strain is
      computed from the raw trial displacement of the element's nodes. When
      ``-doInitDisp 1`` is given, ``SixNodeTri::setDomain()`` captures the
      committed displacement of each of the 6 nodes at the moment the element
      is added to the domain, and strain is thereafter computed from the
      displacement *increment* relative to that captured value -- the same
      mechanism as :ref:`Tri31`'s ``-doInitDisp`` (see that page for the
      worked example; the same ``example_staged_tri.tcl`` logic applies
      equally to ``tri6n``, only the shape functions and integration differ).

.. admonition:: Example

   1. **Tcl Code**

   .. code-block:: tcl

      element tri6n 1 1 2 3 4 5 6 1.0 PlaneStress 1

   2. **Python Code**

   .. code-block:: python

      element('tri6n', 1, 1, 2, 3, 4, 5, 6, 1.0, 'PlaneStress', 1)

   3. **Staged construction with** ``-doInitDisp``

   .. code-block:: tcl

      element tri6n 1 1 2 3 4 5 6 1.0 PlaneStrain 1 -doInitDisp 1

   See :download:`example_staged_tri.tcl` (on the :ref:`Tri31` page) for a
   numerically-checked staged-construction example; it uses ``Tri31`` for
   brevity, but the same ``-doInitDisp`` mechanism, verified against the
   same hand calculation, applies to ``tri6n``.

.. rubric:: Lumped mass for explicit dynamics (``-lumped HRZ``)

The default mass is lumped by row sums of the consistent mass at the integration points. For the quadratic triangle
this gives **zero mass at the corners** (and negative masses on curved elements), so explicit integrators
(``CentralDifference``, ``CentralDifferenceLadruno``, ``ExplicitDifference``) with ``system Diagonal -lumped`` cannot
use it.

``-lumped HRZ`` uses the Hinton-Rock-Zienkiewicz lumping (Hinton, Rock and Zienkiewicz, 1976): the diagonal of the
consistent mass matrix, scaled so that each direction carries the element mass. For a straight-sided element the
consistent diagonal is :math:`6/180` (corners) and :math:`32/180` (mid-sides) of :math:`m = \rho\,t\,A`, so the
lumped masses are

.. math::

   m_{corner} = \tfrac{3}{57}\,m, \qquad m_{mid\text{-}side} = \tfrac{16}{57}\,m .

The fractions are computed for each element (exactly, also for curved sides), and all masses are positive. Body forces
(``$b1 $b2`` or a self-weight load) are distributed with the same fractions, so a uniform body force gives the same
acceleration at every node. The total mass is the same as with the row sum. The option is kept in database checkpoints
and parallel runs.

**Time step.** With ``-lumped HRZ`` the critical step of a regular mesh of right triangles (each square of side
:math:`2h` split in two, so the node spacing is :math:`h`) is about :math:`0.59\,h/c_p`, where :math:`c_p` is the
P-wave speed. A mesh of 4-node quads with the same node spacing has :math:`1.0\,h/c_p` (Poisson ratio 0.25) or
:math:`0.94\,h/c_p` (0.45), and 9-node quads 0.75 and 0.68. For the same number of nodes, the HRZ triangle thus needs
about 0.6 times the step of the 4-node quad (0.63 at Poisson ratio 0.45). These numbers are the largest eigenvalues
of 8 by 8 and 16 by 16 node-spacing meshes fixed at the base.

.. admonition:: Example: lumped masses

   One straight-sided element of area 0.5 and density 2 (mass 1.0). The masses are measured as 1/acceleration under unit
   nodal loads: :download:`tri6n_lumping.tcl <tri6n_lumping.tcl>`. Output:

   .. code-block:: none

      -lumped rowsum: corners 0 0 0  mid-sides 0.3333 0.3333 0.3333
      -lumped HRZ: corners 0.0526 0.0526 0.0526  mid-sides 0.2807 0.2807 0.2807

.. rubric:: References

Hinton, E., Rock, T., and Zienkiewicz, O. C. (1976). A note on mass lumping and related processes in the finite element
method. *Earthquake Engineering & Structural Dynamics*, 4(3), 245-249.

Code developed by: Seweryn Kokot, Opole University of Technology, Poland. ``-lumped HRZ``: José A. Abell (ladruño).
