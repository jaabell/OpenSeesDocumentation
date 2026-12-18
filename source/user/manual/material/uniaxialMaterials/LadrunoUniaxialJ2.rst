.. _LadrunoUniaxialJ2:

LadrunoUniaxialJ2 Material
^^^^^^^^^^^^^^^^^^^^^^^^^^

This command is used to construct a uniaxial elastoplastic material with combined hardening: Voce plus linear
isotropic hardening, up to eight Armstrong–Frederick (Chaboche) backstresses, and optional Lemaitre ductile damage.
It is the uniaxial counterpart of a 3D von Mises model with the same hardening laws, and is meant for calibrating
those laws against uniaxial tests and as a fiber material with multi-backstress ratcheting. It is not a replacement
for ``Steel02`` or ``Steel4``.

.. tabs::

   .. tab:: Tcl

      .. function:: uniaxialMaterial LadrunoUniaxialJ2 $matTag $E -iso voce $s0 $Qinf $b $Hiso <-kin $N $C1 $g1 ... $CN $gN> <-damage lemaitre $r $s $pD $Dc> <-implex> <-lchRef $lchRef>

   .. tab:: Python

      .. code-block:: python

         ops.uniaxialMaterial('LadrunoUniaxialJ2', matTag, E, '-iso', 'voce', s0, Qinf, b, Hiso, '-kin', N, C1, g1, ...)

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $matTag, |integer|, unique material tag.
   $E, |float|, Young's modulus.
   -iso voce $s0 $Qinf $b $Hiso, 4 |float|, "isotropic hardening :math:`\sigma_y(\bar p) = s_0 + Q_\infty(1-e^{-b\bar p}) + H_{iso}\,\bar p`, with :math:`\bar p` the accumulated plastic strain. :math:`s_0` is the initial yield stress. **Give it**: without ``-iso`` all four are zero and the material yields at zero stress."
   -kin $N $C1 $g1 ..., "|integer| 2N |float|", "number of backstresses :math:`N` (up to 8), then :math:`C_k` and :math:`\gamma_k` for each. :math:`\gamma_k = 0` gives a linear (Prager) term; otherwise :math:`X_k` saturates at :math:`C_k/\gamma_k`."
   -damage lemaitre $r $s $pD $Dc, 4 |float|, "Lemaitre damage: :math:`\dot D = (Y/r)^s\,\dot{\bar p}` once :math:`\bar p > p_D`, with :math:`Y = \tilde\sigma^2/2E`; the material fails when :math:`D` reaches :math:`D_c` (:math:`0 < D_c \le 1`)."
   -implex, , "IMPL-EX integration of the damage (constant tangent within a step)."
   -lchRef $lchRef, |float|, "regularize the damage rate with the element length: the rate is scaled by :math:`l_{ch}/l_{ch,ref}`. 0 (default) turns this off."

The stress is :math:`\sigma = (1-D)\,E(\varepsilon - \varepsilon^p)`, the yield condition is
:math:`|\tilde\sigma - X| - \sigma_y(\bar p) \le 0` with :math:`X = \sum_k X_k`, and each backstress follows
:math:`\dot X_k = C_k\,\dot\varepsilon^p - \gamma_k X_k\,\dot{\bar p}`. The return map is backward Euler with the
consistent tangent.

Material recorder responses
"""""""""""""""""""""""""""

``stress``, ``strain``, ``tangent``, plus ``plasticStrain``, ``equivalentPlasticStrain``, ``backStress``,
``plasticWork``, ``damage``, ``energyReleaseRate`` and ``failed`` (1 once :math:`D \ge D_c`).

Example
"""""""

Under monotonic tension the response has the closed form
:math:`\sigma = s_0 + Q_\infty(1-e^{-bp}) + H_{iso}\,p + \sum_k (C_k/\gamma_k)(1-e^{-\gamma_k p})`, with
:math:`p = \varepsilon - \sigma/E`. The script drives the material to a strain of 0.05 with two backstresses and
compares:

.. code-block:: none

      500 steps to strain 0.05: stress 510.529 MPa, max relative error against the closed form 1.0e-03
     5000 steps to strain 0.05: stress 510.555 MPa, max relative error against the closed form 1.0e-04
    50000 steps to strain 0.05: stress 510.558 MPa, max relative error against the closed form 1.0e-05

The error falls in proportion to the strain step, as expected for backward Euler (the fast backstress,
:math:`\gamma_1 = 200`, dominates it).

:download:`LadrunoUniaxialJ2_monotonic.py <LadrunoUniaxialJ2_monotonic.py>`

Code developed by: **N. Mora-Bowen** (Ladruño fork of OpenSees).

References
""""""""""

#. Chaboche, J.L. (1989). Constitutive equations for cyclic plasticity and cyclic viscoplasticity. *International
   Journal of Plasticity*, 5(3), 247–302.
#. Armstrong, P.J., Frederick, C.O. (1966). *A mathematical representation of the multiaxial Bauschinger effect*.
   CEGB Report RD/B/N731, Berkeley Nuclear Laboratories.
#. Lemaitre, J. (1985). A continuous damage mechanics model for ductile fracture. *Journal of Engineering Materials
   and Technology*, 107(1), 83–89.
