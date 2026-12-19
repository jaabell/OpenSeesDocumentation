.. _PressureDependentMultiYield02:

Pressure Dependent Multi Yield 02
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

**PressureDependMultiYield02** material is modified from ``PressureDependMultiYield`` material, with: 

1. Additional parameters ($contrac3 and $dilat3) to account for Kσ effect,
2. a parameter to account for the influence of previous dilation history on subsequent contraction phase ($contrac2), and
3. modified logic related to permanent shear strain accumulation ($liquefac1 and $liquefac2).

The command to generate such a material

.. tabs::

   .. tab:: Tcl

      .. function:: nDMaterial PressureDependMultiYield02 $tag $nd $rho $refShearModul $refBulkModul $frictionAng $peakShearStra $refPress $pressDependCoe $PTAng $contrac1 $contrac3 $dilat1 $dilat3 <$noYieldSurf <$r1 $Gs1 ...> $contrac2 $dilat2 $liquefac1 $liquefac2 $e $cs1 $cs2 $cs3 $pa <$c>> <-closeGap> <-minStiffPress $pMin>

   .. tab:: Python

      .. code-block:: python

         ops.nDMaterial('PressureDependMultiYield02', tag, nd, rho, refShearModul, refBulkModul, frictionAng, peakShearStra, refPress, pressDependCoe, PTAng, contrac1, contrac3, dilat1, dilat3, <noYieldSurf, <r1, Gs1, ...>, contrac2, dilat2, liquefac1, liquefac2, e, cs1, cs2, cs3, pa, <c>>, <'-closeGap'>, <'-minStiffPress', pMin>)


.. csv-table:: 
   :header: "Argument", "Type", "Description"
   :widths: 1, 1, 98

   tag, |integer|, "A positive integer uniquely identifying the material among all nDMaterials."
   nd, |integer|, "Number of dimensions, 2 for plane-strain, and 3 for 3D analysis."
   rho, |float|, "Saturated soil mass density."
   refShearModul (Gr), |float|, "Reference low-strain shear modulus, specified at a reference mean effective confining pressure refPress of p’r."
   refBulkModul (Br), |float|, "Reference bulk modulus, specified at a reference mean effective confining pressure refPress of p’r."
   frictionAng (Φ), |float|, "Friction angle at peak shear strength, in degrees."
   peakShearStra (γmax), |float|, "An octahedral shear strain at which the maximum shear strength is reached, specified at a reference mean effective confining pressure refPress of p’r."
   refPress (p’r), |float|, "Reference mean effective confining pressure at which Gr, Br, and γmax are defined."
   pressDependCoe (d), |float|, "A positive constant defining variations of G and B as a function of instantaneous effective confinement p’"
   PTAng (ΦPT), |float|, "Phase transformation angle, in degrees."
   contrac1 $contrac2, |float|, "A non-negative constant defining the rate of shear-induced volume decrease (contraction) or pore pressure buildup. A larger value corresponds to faster contraction rate."
   contrac3, |float|, "A non-negative constant reflecting Kσ effect."
   dilat1 $dilat2, |float|, "Non-negative constants defining the rate of shear-induced volume increase (dilation). Larger values correspond to stronger dilation rate."
   dilat3, |float|, "A non-negative constant reflecting Kσ effect."
   noYieldSurf, |float|, "Number of yield surfaces, optional (must be less than 40, default is 20). The surfaces are generated based on the hyperbolic relation."
   r Gs, |float|, "Instead of automatic surfaces generation (Note 2), you can define yield surfaces directly based on desired shear modulus reduction curve. To do so, add a minus sign in front of noYieldSurf, then provide noYieldSurf pairs of shear strain (γ) and modulus ratio (Gs) values. For example, to define 10 surfaces: … -10γ1Gs1 … γ10Gs10 …"
   liquefac1, |float|, "Damage parameter to define accumulated permanent shear strain as a function of dilation history. (Redefined and different from PressureDependMultiYield material)."
   liquefac2, |float|, "Damage parameter to define biased accumulation of permanent shear strain as a function of load reversal history. (Redefined and different from PressureDependMultiYield material)."
   e, |float|, "Initial void ratio, optional (default is 0.6)."
   cs1 cs2 cs3 $pa, |float|, "Parameters defining a straight critical-state line ec in e-p’ space. (default values: cs1=0.9, cs2=0.02, cs3=0.7, pa =101 kPa)."
   c, |float|, "Numerical constant (default value = 0.3 kPa)"
   -closeGap, |string|, "Optional, last argument: the volume that opens at zero pressure must close before pressure returns. Off by default. See the section on opening and closing below."
   -minStiffPress $pMin, |float|, "Optional, after the numbers: the elastic and plastic moduli are computed at a mean effective pressure of at least pMin (stress units). The strength is not changed. Off by default. See the section on low pressure below."

.. admonition:: Recorder queries and Outputs
   The following information may be extracted for this material at a given integration point, using the OpenSees Element Recorder facility ``stress``, ``strain``, ``backbone``, or ``tangent``.

   * For 2D problems, the stress output follows this order: :math:`\sigma_{xx}`, :math:`\sigma_{yy}`, :math:`\sigma_{zz}`, :math:`\sigma_{xy}`, :math:`\eta_r`, where :math:`\eta_r` is the ratio between the shear (deviatoric) stress and peak shear strength at the current confinement :math:`(0<=\eta_r<=1.0)`. The strain output follows this order: :math:`\epsilon_{xx}`, :math:`\epsilon_{yy}`, :math:`\epsilon_{xy}`
   
   * For 3D problems, the stress output follows this order: :math:`\sigma_{xx}`, :math:`\sigma_{yy}`, :math:`\sigma_{zz}`, :math:`\sigma_{xy}`,:math:`\sigma_{yz}`, :math:`\sigma_{zx}`, :math:`\eta_r` and the strain output follows this order: :math:`\epsilon_{xx}`, :math:`\epsilon_{yy}`, :math:`\epsilon_{zz}`, :math:`\gamma_{xy}`, :math:`\gamma_{yz}`, :math:`\gamma_{zx}`

   *  The ``backbone"`` option records (secant) shear modulus reduction curves at one or more given confinements. The specific recorder command is as follows:

   .. code-block:: none

      recorder Element –ele $eleNum -file $fName -dT $deltaT material $GaussNum backbone $p1 <$p2 …>

   where p1, p2, … are the confinements at which modulus reduction curves are recorded. In the output file, corresponding to each given confinement there are two columns: shear strain γ and secant modulus Gs. The number of rows equals the number of yield surfaces.
   
   * Elastic or Elastoplastic response could be enforced by:

   .. code-block:: none
   
      Elastic:   updateMaterialStage -material $tag -stage 0
      Elastoplastic:	updateMaterialStage -material $tag -stage 1


.. rubric:: Opening and closing at zero pressure (``-closeGap``)

The effective pressure cannot go below zero. By default, the volumetric strain past that point is not remembered, and
pressure returns as soon as the soil starts to compress again. For example, a 3D element that starts at 20 kPa, opens by a
volumetric strain of 0.002 and goes back to the initial strain ends at 144 kPa, not 20 kPa.

With ``-closeGap`` the material keeps that strain as a gap, so that the volumetric strain is the sum of the elastic strain,
the plastic strain and the gap:

* expansion at zero pressure opens the gap;
* compression and shear-induced dilation close it, and pressure stays at zero until it is closed;
* shear-induced contraction at zero pressure does not open it, so the response at constant volume is the same with and
  without the option.

The same element then returns at 19.7 kPa with 1000 steps per leg, and the difference from 20 kPa goes down with the step
size. The element response ``material $GaussNum gapStrain`` gives the gap.

.. note::

   When a gap closes, the soil lands on what is below it, and the material itself dissipates almost none of that impact. In
   dynamic analyses without damping this can give larger acceleration peaks than the default. See the next section.

.. rubric:: Stiffness near zero pressure (``-minStiffPress``)

The moduli scale as :math:`\left(\frac{p' + p_r}{p'_r + p_r}\right)^{d}`, with :math:`d` = ``pressDependCoe`` and
:math:`p_r` a small residual pressure from the cohesion. With :math:`d > 0` they almost vanish near zero pressure. A compression
wave that runs into soil at low pressure, for example when an upper layer is thrown up by vertical shaking and lands again,
steepens into a front narrower than one element. The computed accelerations near that front then grow as the mesh is refined,
while the low-frequency response does not change. In a 10 m column shaken vertically at 1 g (explicit, no damping), the largest
vertical crest acceleration was 129, 208, 371 and 687 m/s\ :sup:`2` with 10, 20, 40 and 80 elements, and the same history
low-passed at 25 Hz was 36, 33, 30 and 29 m/s\ :sup:`2`. These peaks do not make the analysis unstable, but they are not a
property of the soil. Filter accelerations before reporting them, or use ``-minStiffPress``.

With ``-minStiffPress $pMin`` the moduli are computed at :math:`\max(p', p_{min})`. Elastic and plastic moduli are both
affected; the yield surfaces (strength) are not. In the same column:

.. csv-table::
   :header: "pMin (kPa)", "10 elements", "40 elements", "80 elements", "settlement, 40 elements (m)"
   :widths: 10, 10, 10, 10, 15

   "0 (default)", "129", "371", "687", "0.083"
   "10", "69", "136", "248", "0.087"
   "20", "52", "56", "64", "0.086"
   "40", "32", "35", "42", "0.082"

Peaks are in m/s\ :sup:`2`. The low-passed peaks stayed between 28 and 36 m/s\ :sup:`2` and the settlement within 0.08-0.09 m
in all cases. Stiffness-proportional Rayleigh damping on the initial stiffness did not stop the growth up to
:math:`\beta_K` = 0.001; 0.003 did, but reduced the settlement to a quarter. ``-minStiffPress`` changes the model at low pressure,
so check its effect on the results you report. The value is saved for restarts.

The value can also be changed during the analysis, for example to leave the construction stages unchanged and use the floor
only in the seismic stage:

.. code-block:: tcl

   setParameter -val 20.0 -eleRange 1 1000000 minStiffPress $matTag

It reaches the material through elements and wrappers that forward parameters (``stdBrick``, ``BezierTet10``,
``StagedStrain``). In OpenSeesPy pass the material tag as a string: ``ops.setParameter('-val', 20.0, '-eleRange', 1, 1000000,
'minStiffPress', str(matTag))``. A value of 0 switches the floor off.

.. rubric:: Memory and per-material surfaces

The sizes and plastic moduli of the yield surfaces depend only on the material parameters, so all elements using one
``nDMaterial`` share one table of them. Each Gauss point stores only the surface centres, about 1.9 kB with 20 surfaces
instead of 2.7 kB. Results are unchanged.

.. note::

   ``setParameter ... frictionAngle`` and ``... cohesion`` were always per material (the value is shared by every element
   using the tag), but the surfaces used to be rebuilt only in the elements the parameter reached. Now the rebuilt sizes
   and moduli apply to every element of that material, also those outside ``-ele``/``-eleRange``. To give different
   strengths to different zones, define one ``nDMaterial`` per zone. ``minStiffPress`` and ``updateMaterialStage`` are
   not affected.

**SUGGESTED PARAMETER VALUES**

.. csv-table:: 
   :header: "Parameters","Dr=30%", "Dr=40%", "Dr=50%", "Dr=60%", "Dr=75%"
   :widths: 1, 1, 1, 1, 1, 1
   
   rho, "1.7 ton/m3", "1.8 ton/m3", "1.9 ton/m3", "2.0 ton/m3", "2.1 ton/m3"
   "refShearModul (at p’r=80 kPa)", "6.0x104 kPa", "9.0x104 kPa", "10.0x104 kPa", "11.0x104 kPa", "13.0x104 kPa"
   "refBulkModu (at p’r=80 kPa)", "16.0x104 kPa (Ko=0.5)", "22.0x104 kPa (Ko=0.47)", "23.3x104 kPa (Ko=0.45)", "24.0x104 kPa (Ko=0.43)", "26.0x104 kPa (Ko=0.4)"
   frictionAng,  31, 32, 33.5, 35, 36.5
   PTAng,  31, 26, 25.5, 26, 26
   "peakShearStra (at p’r=101 kPa or 14.65 psi)", "0.1", "0.1", "0.1", "0.1", "0.1"
   "refPress (p’r)", "101 kPa", "101 kPa", "101 kPa", "101 kPa", "101 kPa"
   pressDependCoe, 0.5, 0.5, 0.5, 0.5, 0.5
   contrac1, 0.087, 0.067, 0.045, 0.028, 0.013
   contrac3, 0.18, 0.23, 0.15, 0.05, 0.0
   dilat1, 0.0, 0.06, 0.06, 0.1, 0.3
   dilat3, 0.0, 0.27, 0.15, 0.05, 0.0
   e, 0.85, 0.77, 0.7, 0.65, 0.55

.. rubric:: Examples

.. toctree::
   :maxdepth: 1

   PressureDependentMultiYield02Example1
   PressureDependentMultiYield02Example2
   PressureDependentMultiYield02Example3

.. csv-table::
   :header: "Example", "Description"
   :widths: 15, 60

   :ref:`Example 1 <PressureDependentMultiYield02Example1>`, "single 2D 9-4 noded u-p element, subjected to sinusoidal base shaking"
   :ref:`Example 2 <PressureDependentMultiYield02Example2>`, "single 3D 8-node brick u-p element, subjected to sinusoidal base shaking"
   :ref:`Example 3 <PressureDependentMultiYield02Example3>`, "single 3D 20-8 noded brick u-p element, subjected to sinusoidal base shaking"

Code Developed by: UC San Diego (**Dr. Zhaohui Yang**), Github Documentation collected by: `A. Najafi <https://najafice.github.io>`__
