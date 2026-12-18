# LadrunoConcrete3D: 100 mm concrete cube in uniaxial tension and compression (N, mm, MPa).
# Checks: tensile peak = ft, energy dissipated per unit crack area = Gf (crack band lch = 100 mm),
# compressive peak = fc, energy dissipated after the compressive peak = Gc (over the same lch).
set E 30000.0; set nu 0.2; set fc 30.0; set ft 3.0; set Gf 0.1; set Gc 15.0; set h 100.0

proc cube {target nsteps} {
  global E nu fc ft Gf Gc h
  wipe
  model BasicBuilder -ndm 3 -ndf 3
  node 1 0 0 0;  node 2 $h 0 0;  node 3 $h $h 0;  node 4 0 $h 0
  node 5 0 0 $h; node 6 $h 0 $h; node 7 $h $h $h; node 8 0 $h $h
  # base on rollers, pinned at one corner; free lateral expansion
  fix 1 1 1 1; fix 2 0 1 1; fix 3 0 0 1; fix 4 1 0 1
  nDMaterial LadrunoConcrete3D 1 $E $nu $fc $ft $Gf $Gc -lch $h
  element stdBrick 1 1 2 3 4 5 6 7 8 1
  # the top face moves together in z: node 5 is driven, 6-8 follow
  foreach n {6 7 8} {equalDOF 5 $n 3}
  timeSeries Linear 1
  pattern Plain 1 1 {load 5 0 0 1.0}
  system UmfPack; numberer RCM; constraints Transformation
  test NormDispIncr 1e-9 50; algorithm Newton
  integrator DisplacementControl 5 3 [expr {$target/$nsteps}]
  analysis Static
  set peak 0.0; set W 0.0; set Wpost 0.0; set uOld 0.0; set sOld 0.0; set pastPeak 0
  for {set i 0} {$i < $nsteps} {incr i} {
    if {[analyze 1] < 0} {puts "  step $i did not converge"; break}
    reactions
    set s [expr {-([nodeReaction 1 3]+[nodeReaction 2 3]+[nodeReaction 3 3]+[nodeReaction 4 3])/($h*$h)}]
    set u [nodeDisp 5 3]
    set dW [expr {0.5*($s+$sOld)*($u-$uOld)}]
    set W [expr {$W + $dW}]
    if {abs($s) > abs($peak)} {set peak $s} elseif {abs($s) < 0.98*abs($peak)} {set pastPeak 1}
    if {$pastPeak} {set Wpost [expr {$Wpost + $dW}]}
    set uOld $u; set sOld $s
  }
  return [list $peak $W $sOld $Wpost]
}

foreach {peak W sEnd Wpost} [cube 0.15 300] {}
puts [format "tension:     peak %.3f MPa (ft = %.1f), dissipated %.4f N/mm (Gf = %.2f), final stress %.4f MPa" \
      $peak $ft $W $Gf $sEnd]
foreach {peak W sEnd Wpost} [cube -6.0 1200] {}
# energy dissipated after the peak = work done after the peak + elastic energy stored at the peak - at the end
set Dpost [expr {$Wpost + ($peak*$peak - $sEnd*$sEnd)/(2.0*$E)*$h}]
puts [format "compression: peak %.2f MPa (fc = %.1f), dissipated after the peak %.2f N/mm (Gc = %.1f), final stress %.2f MPa" \
      $peak $fc $Dpost $Gc $sEnd]
