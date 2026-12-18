# LadrunoBrick: cantilever, one element through the depth, all formulations.
# Beam L x h x b = 10 x 1 x 1, E = 1000, tip load P = 1 (shared by the 4 tip nodes).
# Reference: Timoshenko beam, delta = P L^3/(3 E I) + P L/(k G A).
set L 10.0; set h 1.0; set b 1.0; set E 1000.0; set P 1.0; set nx 10

proc cantilever {form nu opts} {
  global L h b E P nx
  wipe
  model BasicBuilder -ndm 3 -ndf 3
  set dx [expr {$L/$nx}]
  for {set i 0} {$i <= $nx} {incr i} {
    set x [expr {$i*$dx}]
    # 4 nodes per section: (y,z) = (0,0) (b,0) (b,h) (0,h)
    node [expr {4*$i+1}] $x 0.0 0.0
    node [expr {4*$i+2}] $x $b  0.0
    node [expr {4*$i+3}] $x $b  $h
    node [expr {4*$i+4}] $x 0.0 $h
  }
  for {set n 1} {$n <= 4} {incr n} {fix $n 1 1 1}
  nDMaterial ElasticIsotropic 1 $E $nu
  for {set i 0} {$i < $nx} {incr i} {
    set a [expr {4*$i}]; set c [expr {4*($i+1)}]
    # n1-n4 on the bottom face z = 0, n5-n8 on the top face z = h
    eval element LadrunoBrick [expr {$i+1}] [expr {$a+1}] [expr {$c+1}] [expr {$c+2}] [expr {$a+2}] \
                                    [expr {$a+4}] [expr {$c+4}] [expr {$c+3}] [expr {$a+3}] 1 -formulation $form $opts
  }
  timeSeries Linear 1
  pattern Plain 1 1 {
    for {set n 1} {$n <= 4} {incr n} {load [expr {4*$nx+$n}] 0.0 0.0 [expr {-$P/4.0}]}
  }
  system UmfPack; numberer RCM; constraints Plain
  test NormDispIncr 1e-10 10; algorithm Newton
  integrator LoadControl 1.0; analysis Static
  analyze 1
  set d 0.0
  for {set n 1} {$n <= 4} {incr n} {set d [expr {$d - [nodeDisp [expr {4*$nx+$n}] 3]/4.0}]}
  return $d
}

foreach nu {0.25 0.499} {
  set G [expr {$E/(2.0*(1.0+$nu))}]
  set I [expr {$b*$h*$h*$h/12.0}]
  set ref [expr {$P*$L*$L*$L/(3.0*$E*$I) + $P*$L/(5.0/6.0*$G*$b*$h)}]
  puts [format "nu = %.3f   beam theory: %.4f" $nu $ref]
  foreach {form opts} {std {} bbar {} eas {} ssp {} uri {-hourglass stiffness}} {
    set d [cantilever $form $nu $opts]
    puts [format "  %-5s tip deflection %.4f  (%.3f of beam theory)" $form $d [expr {$d/$ref}]]
  }
}
