.. _LadrunoEmbeddedRebar:

LadrunoEmbeddedRebar Element
^^^^^^^^^^^^^^^^^^^^^^^^^^^^

This command is used to construct a LadrunoEmbeddedRebar element, which ties one node of a
reinforcing bar to a point inside a host solid element, so the bar mesh need not conform to
the solid mesh. Along the bar axis the tie is either rigid (perfect bond, a penalty spring) or
follows a bond-slip law; across the axis it is held by a penalty spring.

The element is a coupling element: it has no mass or damping of its own (except the optional
mass penalty ``-bipenalty`` for explicit analysis). One tie is placed at every bar node; the
bar itself is modelled with ordinary truss or beam elements between those nodes.

.. tabs::

   .. tab:: Tcl

      .. function:: element LadrunoEmbeddedRebar $eleTag $rebarNode {$nHost $h1 ... $hN | -host $hostTag} {-shape $N1 ... $NN | -xi $xi1 ... $xindm} -dir $dx $dy <$dz> {-perfect $kAxial | -bond $matTag <-bondScale $bs>} <-kt {$kt | auto}> <-ktAlpha $a> <-corot {-xiB $b1 ... $bndm | -shapeB $N1 ... $NN}> <-enforce {penalty | al}> <-bipenalty {-dtcr $dt | -wcap $beta}> <-yieldPen $epsY $epsSu -barNodes $n1 <$n2>>

   .. tab:: Python

      .. code-block:: python

         ops.element('LadrunoEmbeddedRebar', eleTag, rebarNode, '-host', hostTag, '-xi', *xi, '-dir', *d, '-perfect', kAxial, ...)

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $eleTag, |integer|, unique element tag.
   $rebarNode, |integer|, "the bar node that is tied. It may have ndm DOFs (truss bars) or more (beam bars, 6 DOFs in 3D): only the first ndm DOFs, the translations, are tied."
   $nHost $h1 ... $hN, |integer|, "explicit form: the number of host nodes and their tags."
   -host $hostTag, |integer|, "host form: the tag of an existing host element; its nodes are the host nodes. Needed for ``-xi``, ``-xiB``, ``-kt auto`` and ``-wcap``."
   -shape $N1 ... $NN, |float|, "the host shape-function values at the tie point, one per host node (any host)."
   -xi $xi1 ... $xindm, |float|, "the natural coordinates of the tie point in the host element, which evaluates its own shape functions (LadrunoBrick: :math:`\xi,\eta,\zeta \in [-1,1]`; BezierTet10: :math:`L_1,L_2,L_3`)."
   -dir $dx $dy <$dz>, |float|, "the bar axis direction (normalized internally). Required."
   -perfect $kAxial, |float|, "perfect bond: axial penalty stiffness (force per unit slip, for the whole tie)."
   -bond $matTag, |integer|, "bond-slip: a uniaxialMaterial giving bond stress against slip (e.g. the LadrunoBondSlip uniaxial material)."
   -bondScale $bs, |float|, "converts bond stress to tie force: perimeter times the bar length the tie stands for (default 1)."
   -kt $kt, |float| or auto, "transverse penalty stiffness (default 1e12). ``auto`` sets it to ``ktAlpha`` times the largest diagonal entry of the host's initial stiffness."
   -ktAlpha $a, |float|, "multiplier for ``-kt auto`` (default 1e3)."
   -corot, |string|, "co-rotate the bar axis with the host (secant from the tie point to a second point B on the bar, given by ``-xiB`` or ``-shapeB``), so the axial/transverse split stays objective under large rotation. Off by default."
   -enforce, |string|, "``penalty`` (default) or ``al``: augmented Lagrangian, a multiplier updated at each commit drives the perfect-bond gap to zero at moderate penalties."
   -bipenalty, |string|, "explicit analysis only: lump a mass penalty on the bar node so the critical time step stays bounded; budget by target step ``-dtcr $dt`` or by frequency ratio ``-wcap $beta`` (needs ``-host``)."
   -yieldPen $epsY $epsSu, |float|, "yield penetration (needs ``-bond``): the bond stress is scaled by :math:`\Omega_y` of fib Model Code 2010, eq. 6.1-6, from the largest tensile strain reached by the bar segments to ``-barNodes``. See the LadrunoBondSlip material page."
   -barNodes $n1 <$n2>, |integer|, "the neighbouring bar node(s) used by ``-yieldPen``."

Formulation
"""""""""""

With :math:`N_i` the host shape functions at the tie point and :math:`\mathbf{d}` the bar axis,
the gap between the bar node and the host point and its axial and transverse parts are

.. math::

   \mathbf{g} = \mathbf{u}_r - \sum_i N_i\,\mathbf{u}_i, \qquad
   s = \mathbf{g}\cdot\mathbf{d}, \qquad
   \mathbf{g}_t = \mathbf{g} - s\,\mathbf{d}

and the tie traction is :math:`\mathbf{t} = F(s)\,\mathbf{d} + k_t\,\mathbf{g}_t`, with
:math:`F = k_{axial}\,s` for perfect bond or :math:`F = b_s\,\tau(s)\,\Omega_y` with a bond law.
The traction acts on the bar node and, weighted by :math:`-N_i`, on the host nodes.

Bar nodes with rotations (beam bars)
""""""""""""""""""""""""""""""""""""

A bar node may have more DOFs than ndm, so a bar can be a chain of beam elements (for example
``dispBeamColumn`` with a fiber section) that resists sliding across a crack by bending (dowel
action). The tie holds the translations only; the rotations are left to the beam. Two things
are needed:

* The twist about the bar axis must be fixed at one node of each straight bar (``fix $n 0 0 0 0 0 1``
  for a vertical bar): ties on the axis cannot hold a spin about it, and the system is singular
  otherwise. Bent bars are held by their geometry.
* Create the bar nodes after ``model BasicBuilder -ndm 3 -ndf 6``; 3-DOF host and 6-DOF bar
  nodes can share the domain.

.. note::

   The dowel shear that this gives is set by the bar's bending between ties, not by the
   local concrete crushing that governs real dowels. Once the bar yields it is about
   :math:`2M_p/\ell` (:math:`M_p = f_y d_b^3/6`, :math:`\ell` the segment length), which for
   50 mm segments is several times below the physical dowel capacity
   :math:`\approx 1.3\,d_b^2\sqrt{f_c f_y}`, and it depends on the segment and host element
   sizes. Treat it as a lower bound.

Responses
"""""""""

``slip`` (axial slip :math:`s`), ``bondStress``, ``axialForce`` (:math:`F`), ``force`` (traction
:math:`\mathbf{t}` in global components), ``gap`` (:math:`\mathbf{g}`), ``constraintViolation``
(:math:`|\mathbf{g}_t|`), ``penalty`` (the resolved :math:`k_t`), ``penaltyEnergy`` (energy stored in
the penalty springs, artificial), ``bondEnergy``, ``barAxis``, ``lambda``, ``massPenalty``,
``dtCritical``, ``yieldPenetration`` (bar strain, largest committed bar strain, :math:`\Omega_y`),
and with a bond law the material's ``damage``, ``bondDissipation`` and ``peakSlip``.

Example
"""""""

A 200 x 200 x 400 mm column of two LadrunoBrick elements with every host node prescribed and a
vertical 10 mm bar of eight 50 mm segments, tied at each node with perfect bond.
Under a uniform stretch :math:`\varepsilon = 10^{-3}` both a Truss bar and a 6-DOF
``dispBeamColumn`` bar carry :math:`E_s A \varepsilon` exactly. When only the upper brick
shears (a slip band), the beam bar bends and the ties carry its dowel forces.
:download:`LadrunoEmbeddedRebar_bars.tcl <LadrunoEmbeddedRebar/LadrunoEmbeddedRebar_bars.tcl>`

.. code-block:: tcl

   # one tie per bar node: host by element tag, position by natural coordinates
   element LadrunoEmbeddedRebar 3004 1004 -host 102 -xi -0.5 -0.2 -1.0 -dir 0 0 1 -perfect 1.0e10 -kt 1.0e10

Output::

   truss bar, stretch: bar axial force 15707.963 N, E_s A eps 15707.963 N, rel. error 1.2e-16
   beam  bar, stretch: bar axial force 15707.963 N, E_s A eps 15707.963 N, rel. error 1.6e-15
   beam  bar, slip band: transverse tie force on the bar nodes (N): 1.21 -7.29 29.15 -109.31 172.46 -109.31 29.15 -7.29 1.21
   beam  bar, slip band: bar rotation at z = 400: 9.948e-04 (band shear 1.0e-03)

The slip-band forces equal the nodal shears of the same beam with these node translations
prescribed and free rotations.

Code developed by: N. Mora-Bowen (Ladruno); bond-slip yield penetration and beam bar nodes by J.A. Abell.
