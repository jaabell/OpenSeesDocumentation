.. _LadrunoBondSlip:

LadrunoBondSlip Material
************************

.. tabs::

   .. tab:: Tcl

      .. function:: uniaxialMaterial LadrunoBondSlip $matTag $tauMax $s1 $s2 $s3 $tauF $alpha <-Gf $Gf> <-s0 $s0> <-cyclic> <-cycFric $r> <-cycE0 $E0> <-implex> <-capTangent $r>

   .. tab:: Python

      .. code-block:: python

         ops.uniaxialMaterial('LadrunoBondSlip', matTag, tauMax, s1, s2, s3, tauF, alpha,
                              '-Gf', Gf, '-s0', s0, '-cyclic', '-cycFric', r, '-cycE0', E0,
                              '-implex', '-capTangent', r)

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $matTag, |integer|, unique uniaxial material tag
   $tauMax, |float|, maximum bond stress
   $s1 $s2 $s3, |float|, "slips at the start of the plateau, the start of the softening branch and the start of the residual (frictional) branch"
   $tauF, |float|, residual (frictional) bond stress
   $alpha, |float|, exponent of the ascending branch (0.4 in Model Code 2010)
   $Gf, |float|, "optional bond fracture energy per unit interface area; if > 0 it sets s3 = s2 + 2 Gf / (tauMax - tauF), so the softening branch dissipates Gf (default 0: use s3 as given)"
   $s0, |float|, "optional end of the initial linear segment (default 0.1 s1); its slope k0 is the initial and unloading stiffness"
   -cyclic, |string|, "optional: Eligehausen-Popov-Bertero style cyclic rule (see below); without it, reversals follow a friction slider at the peak stress"
   $r (-cycFric), |float|, "optional factor on the frictional stress under -cyclic (default 1)"
   $E0 (-cycE0), |float|, "optional reference energy of the damage law under -cyclic (default: the area under the backbone up to s3)"
   -implex, |string|, "optional: IMPL-EX integration of the softening branch (see below)"
   $r (-capTangent), |float|, "optional: with -cyclic or -implex, the tangent reported on a flat cap (friction, plateau, IMPL-EX cap) is r k0 (default 1)"

.. rubric:: Discussion

``LadrunoBondSlip`` relates the bond stress :math:`\tau` between a reinforcing bar and the
surrounding concrete to the slip :math:`s` of the bar relative to the concrete. It is the axial
law of the ``LadrunoEmbeddedRebar`` coupling element (``-bond $matTag -bondScale $scale``),
where :math:`\tau` is turned into a nodal force with ``$scale`` = bar perimeter
:math:`\times` tributary bar length. Units: stress and slip, so the material works per unit
interface area.

The monotonic backbone is the one of fib Model Code 2010 [1]_ (and CEB-FIP Model Code 1990),
sign-symmetric, with a linear initial segment that removes the infinite initial slope of the
power law:

.. math::

   \tau(s) =
   \begin{cases}
   k_0\, s, & 0 \le s < s_0\\
   \tau_{max} (s/s_1)^{\alpha}, & s_0 \le s < s_1\\
   \tau_{max}, & s_1 \le s < s_2\\
   \tau_{max} - (\tau_{max} - \tau_f)\,(s - s_2)/(s_3 - s_2), & s_2 \le s < s_3\\
   \tau_f, & s \ge s_3
   \end{cases}

with :math:`k_0 = \tau_{max} (s_0/s_1)^{\alpha} / s_0`. Model Code 2010 gives the parameters
for confined and unconfined concrete and good or poor bond conditions; for instance, confined
concrete with good bond: :math:`\tau_{max} = 2.5\sqrt{f_c}`, :math:`s_1 = 1` mm,
:math:`s_2 = 2` mm, :math:`s_3` = clear rib spacing, :math:`\tau_f = 0.4\,\tau_{max}`,
:math:`\alpha = 0.4`.

**Default reversals.** Below the largest slip reached, the bond unloads and reloads with
stiffness :math:`k_0` from the last committed point, and the bond stress is capped at the
backbone stress of that largest slip in both directions (a friction slider). The loops are
full rectangles: there is no pinching and no cyclic degradation.

**-cyclic.** A rule in the spirit of Eligehausen, Popov and Bertero [2]_:

* each slip direction keeps its own peak slip;
* below a direction's peak, the bond stress is capped at
  :math:`\max(\tau_{fr},\ (1-d)\,\tau(s_{peak}) + k_0 (s - s_{peak}))`: a frictional plateau, then
  a stiff reload into the previous peak. Between the two caps the bond moves elastically at
  :math:`k_0`. The loops are pinched through zero slip;
* beyond the peak, the bond follows the damaged backbone :math:`(1-d)\,\tau(s)`;
* the frictional stress is
  :math:`\tau_{fr} = (1-d)\ r\ \tau_f\ \min(1,\ \tau(\min(s_{peak}, s_1))/\tau_{max})`, so it builds
  up with the largest slip reached, up to :math:`r\,\tau_f`;
* the damage grows with the bond energy :math:`E` dissipated off the virgin backbone (work minus
  the recoverable :math:`\tau^2/2k_0`, on the frictional plateau and the reloads),
  :math:`d = 1 - \exp(-1.2\,(E/E_0)^{1.1})` [2]_. A monotonic pull therefore follows the
  undamaged backbone. The damage is solved together with the trial stress and enters the tangent,
  so a converged step is in equilibrium with the damage it commits and the response does not
  depend on the step size. With ``-implex`` the damage of the last committed step is used.
  ``bondDissipation`` reports the total dissipated energy, including that on the backbone.

**-implex.** On the softening branch the tangent is negative, which can hurt Newton when many
bond points soften at once. With ``-implex``, once a peak slip is past :math:`s_2` the step uses
the peak extrapolated from the last two committed steps
(:math:`s_{n+1} = s_n + (\Delta t_{n+1}/\Delta t_n)(s_n - s_{n-1})`), and the cap is held at the
backbone stress of that peak over the step, so the reported tangent is never negative. At commit
the peak follows the converged slip (Oliver et al. [3]_). Up to :math:`s_2` the response is the
implicit one. The error is of the order of the step size; it is small at the steps used for the
figure below.

.. figure:: figures/LadrunoBondSlip/bondslip_cyclic_loop.png
   :align: center
   :width: 100%

   Bond stress vs slip under cycles of ±0.3, ±0.6, ±1.2, ±2 and ±2 mm: default (left) and
   ``-cyclic`` (right), each also with ``-implex`` (dashed)

**Yield penetration (LadrunoEmbeddedRebar -yieldPen).** Once a bar yields, its bond
deteriorates, so the yielded length slips (strain penetration into a footing or a joint).
Model Code 2010 [1]_ (6.1.1.3) reduces the bond stress of a yielded bar by

.. math::

   \tau_{b,y} = \Omega_y\,\tau_b, \qquad
   \Omega_y = 1 - 0.85\left(1 - e^{-5 a^{0.8}}\right), \qquad
   a = \frac{\varepsilon_s - \varepsilon_y}{\varepsilon_{su} - \varepsilon_y}

with :math:`\Omega_y = 1` up to yield. The reduction is an option of the tie, because it
needs the bar strain:

.. code-block:: tcl

   element LadrunoEmbeddedRebar $tag $rebarNode ... -bond $matTag -bondScale $scale -yieldPen $epsY $epsSu -barNodes $n1 <$n2>

``$n1`` and ``$n2`` are the bar nodes next to ``$rebarNode`` along the bar: the far ends of the
one or two bar segments that meet at the tie. :math:`\varepsilon_s` is the largest axial strain
of those segments, and the largest tensile value ever reached is kept, so the reduction is
irreversible. :math:`\Omega_y` is evaluated at the trial state, from the larger of the committed
maximum and the current strain, so a converged step is in equilibrium with the :math:`\Omega_y` it
commits and the result does not depend on the step size. While the bar strain grows past its
maximum, the tangent includes :math:`\tau\,\partial\Omega_y/\partial\varepsilon_s`, which couples the
tie to the bar nodes (an unsymmetric term). The bar nodes become extra nodes of the tie, so the
tie and the bar stay on the same process in parallel runs. The option
requires ``-bond``. The tie response ``yieldPenetration`` returns the current bar strain, the
largest bar strain and :math:`\Omega_y`. ``bondStress`` and ``axialForce`` include the
reduction. ``damage``, ``bondDissipation`` and ``bondEnergy`` are those of the unreduced bond law.

.. rubric:: Responses

The material reports ``stress`` (or ``bondStress``), ``strain`` (or ``slip``), ``tangent``,
``energy`` (the cumulative bond work :math:`\int \tau\, ds`), ``damage`` (``-cyclic``),
``bondDissipation`` and ``peakSlip`` (the peak slips in the positive and the negative
direction). ``LadrunoEmbeddedRebar`` passes ``damage``, ``bondDissipation`` and ``peakSlip`` on to
its bond law, so they can be recorded with ``recorder Element ... -ele $tag damage``. The element
itself reports ``slip``, ``bondStress`` and ``axialForce``.

The material state can be saved and restored by ``ladrunoSnapshot`` (through the
``LadrunoEmbeddedRebar`` element), and it is sent with the element in parallel runs and by
``database ... save/restore``.

.. note::

   The DDM sensitivities (``parameter`` / ``computeGradients``) follow the default model; they
   are not those of ``-cyclic`` or ``-implex``.

.. rubric:: Example

A 16 mm bar anchored in a concrete block by two ``LadrunoEmbeddedRebar`` ties, pulled and pushed
cyclically at its free end up to ±2.2 mm: :download:`LadrunoBondSlip_pullout.tcl <LadrunoBondSlip/LadrunoBondSlip_pullout.tcl>`.

.. code-block:: tcl

   uniaxialMaterial LadrunoBondSlip 2 15.0 1.0 2.0 6.0 6.0 0.4 -cyclic -implex
   set bondScale [expr {acos(-1) * 16.0 * 50.0}]   ;# perimeter x tributary length
   element LadrunoEmbeddedRebar 32 22 -host 100 -xi 0.5 0.0 0.0 -dir 1 0 0 -bond 2 -bondScale $bondScale -kt 1.0e6
   recorder Element -file pullout_dmg.out -ele 32 damage

.. rubric:: References

.. [1] fib (2013). fib Model Code for Concrete Structures 2010, Section 6.1. Ernst & Sohn.
.. [2] Eligehausen, R., Popov, E.P. and Bertero, V.V. (1983). Local bond stress-slip relationships
   of deformed bars under generalized excitations. Report UCB/EERC-83/23, University of
   California, Berkeley.
.. [3] Oliver, J., Huespe, A.E. and Cante, J.C. (2008). An implicit/explicit integration scheme to
   increase computability of non-linear material and contact/friction problems. Computer
   Methods in Applied Mechanics and Engineering, 197(21-24), 1865-1889.

Code developed by: N. Mora-Bowen (backbone, slider, DDM); J.A. Abell (``-cyclic``, ``-implex``,
snapshot) — Ladruño.
