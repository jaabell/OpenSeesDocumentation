.. _LadrunoConcrete3D:

LadrunoConcrete3D Material
^^^^^^^^^^^^^^^^^^^^^^^^^^

This command is used to construct a damage-plasticity model for concrete following CDPM2 (Grassl et al. 2013):
plasticity in the effective stress with a three-invariant Menétrey–Willam yield surface, confinement-dependent
hardening and ductility, non-associated flow, and two scalar damage variables, one for tension and one for
compression. Softening is regularized with the crack band method, so the energy dissipated per unit crack area is
the fracture energy :math:`G_f` in tension and :math:`G_c` in compression whatever the element size.

The same material works in 3D solids and, through the usual reduced views, in plane strain, axisymmetric, plane stress
and plate-fiber sections (shells), and in beam fibers (``NDFiberSection3d``), where it can include a passive
confinement by hoops. It supports ``ladrunoSnapshot``.

.. tabs::

   .. tab:: Tcl

      .. function:: nDMaterial LadrunoConcrete3D $matTag $E $nu $fc $ft $Gf $Gc <options>

   .. tab:: Python

      .. code-block:: python

         ops.nDMaterial('LadrunoConcrete3D', matTag, E, nu, fc, ft, Gf, Gc, *options)

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   $matTag, |integer|, unique material tag.
   $E $nu, 2 |float|, "Young's modulus and Poisson's ratio (:math:`0 \le \nu < 0.5`)."
   $fc $ft, 2 |float|, "uniaxial compressive and tensile strengths, **both positive** (:math:`f_t < f_c`). Compression is negative in the model."
   $Gf, |float|, "tensile fracture energy per unit crack area. The CDPM2 bilinear softening law is used, with crack opening :math:`w_f = 4.444\,G_f/f_t` at zero stress."
   $Gc, |float|, "compressive fracture energy per unit area: the energy dissipated after the compressive peak, over the crack band."

Options (all optional):

.. csv-table::
   :header: "Option", "Type", "Description"
   :widths: 14, 8, 40

   -lch $lch, |float|, "crack band width (default **1.0**, in model length units). Set it to the element size, or use ``-autoRegularization``."
   -autoRegularization, , "take the crack band width from each element's characteristic length (mesh-objective). Overrides ``-lch`` for elements that report a length."
   -kupfer $ratio, |float|, "biaxial to uniaxial compressive strength ratio :math:`f_{bc}/f_c` (default 1.16), from which the eccentricity is computed."
   -e $e, |float|, "eccentricity of the deviatoric section, in (0.5, 1], instead of ``-kupfer``."
   -Df $Df, |float|, "dilation parameter of the plastic potential (default 0.85; must be > 0.5)."
   -As $As, |float|, "ductility parameter for the softening in compression (default 2.0, ≥ 1)."
   -hardening $qh0 $Hp, 2 |float|, "initial yield as a fraction of the strength, and the hardening modulus (defaults 0.3 and 0.01)."
   -ductility $Ah $Bh $Ch $Dh, 4 |float|, "parameters of the hardening ductility measure (defaults 0.08, 0.003, 2.0, 1e-6, those of CDPM2)."
   -rho $rho, |float|, "mass density (default 0)."
   -implex, , "IMPL-EX integration: damage extrapolated from the last two committed steps, so the tangent is the degraded elastic one and every step converges in few iterations. Accuracy depends on the step size."
   -eta $eta, |float|, "Duvaut–Lions viscosity, in time units (default 0, inviscid). Needs a positive time increment. Not applied with ``-implex``."
   -subIncr $mode, |string|, "``deterministic`` (default), ``adaptive`` or ``refuse``: what the return map does when a direct return fails."
   -deadThreshold $w, |float|, "damage, in [0.99, 1), above which a point is treated as a fully open crack or crushed (default 0.998). ``-noDead`` turns this off."
   -hoop $K, |float|, "beam-fiber view only: stiffness of the passive transverse confinement (hoops). ``-hoopFy $fy`` caps the confining stress."
   -epsFc $eps, |float|, "the CDPM2 compressive softening strain given directly; ``$Gc`` is then ignored."
   -tensionLaw $law, |string|, "``bilinear`` (default) or ``exp`` (earlier exponential law, dissipates more than :math:`G_f`)."
   -ctTemper $mode, |string|, "how compression damages a later tension: ``none`` (default, as in CDPM2), ``alphat`` or ``proj`` (both keep tension from being fully pre-damaged by compression)."
   -tcTemper $mode, |string|, "how tensile cracking damages a later compression: ``proj`` (default) or ``none`` (literal CDPM2: a cracked strut softens early)."
   "-flowPotential $m, -compressionDrive $m", |string|, "``cdpm2`` (default) or ``legacy``: earlier versions of the flow rule and of the compressive damage drive, kept for comparison."
   -gcLegacy, , "earlier meaning of ``$Gc`` (a strain scale, not an energy)."
   -verbose, , "print diagnostics from the return map."

.. warning::

   The consistent tangent is **not symmetric** (non-associated flow). Use an unsymmetric solver such as
   ``system UmfPack`` or ``system FullGeneral``; a symmetric one converges poorly or not at all. The material prints a
   reminder when it is created.

.. note::

   The default ``-lch 1.0`` is only right if the elements are about one length unit in size. With a mesh in
   millimetres and 100 mm elements, give ``-lch 100`` or use ``-autoRegularization``; otherwise the softening
   branch, and the dissipated energy, are wrong by the ratio of the sizes.

Material recorder responses
"""""""""""""""""""""""""""

* ``stress``, ``strain``, ``tangent``.
* ``effectiveStress``: the stress before damage.
* ``damage``: :math:`\omega_t` and :math:`\omega_c`.
* ``kappaP``: the hardening variable.
* ``plasticStrain``.
* ``substeps``, ``returnFailures``: cumulative counts of returns rescued by sub-incrementation and of returns that
  failed (the elastic trial was kept).

Example
"""""""

A 100 mm cube (N, mm, MPa; :math:`E = 30\,000`, :math:`\nu = 0.2`, :math:`f_c = 30`, :math:`f_t = 3`,
:math:`G_f = 0.1`, :math:`G_c = 15`, ``-lch 100``) is pulled and then crushed in displacement control, one
``stdBrick`` element with free lateral faces:

.. code-block:: none

   tension:     peak 2.999 MPa (ft = 3.0), dissipated 0.1016 N/mm (Gf = 0.10), final stress 0.0000 MPa
   compression: peak -29.99 MPa (fc = 30.0), dissipated after the peak 14.67 N/mm (Gc = 15.0), final stress -0.00 MPa

The peaks are the strengths. The energy dissipated per unit area is :math:`G_f` in tension (the extra 1.6% is the
small plastic dissipation before the peak) and within 2% of :math:`G_c` after the compressive peak.

:download:`LadrunoConcrete3D_cube.tcl <LadrunoConcrete3D_cube.tcl>`

Code developed by: **N. Mora-Bowen** (Ladruño fork of OpenSees).

References
""""""""""

#. Grassl, P., Xenos, D., Nyström, U., Rempling, R., Gylltoft, K. (2013). CDPM2: A damage-plasticity approach to
   modelling the failure of concrete. *International Journal of Solids and Structures*, 50(24), 3805–3816.
#. Grassl, P., Jirásek, M. (2006). Damage-plastic model for concrete failure. *International Journal of Solids and
   Structures*, 43(22–23), 7166–7196.
#. Menétrey, P., Willam, K.J. (1995). Triaxial failure criterion for concrete and its generalization. *ACI
   Structural Journal*, 92(3), 311–318.
#. Oliver, J., Huespe, A.E., Cante, J.C. (2008). An implicit/explicit integration scheme to increase computability
   of non-linear material and contact/impact problems. *Computer Methods in Applied Mechanics and Engineering*,
   197(21–24), 1865–1889.
