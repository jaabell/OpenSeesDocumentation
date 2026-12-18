# BezierTet10: laterally confined soil column under its own weight.
# Column 1 x 1 x H, base fixed, sides on rollers, unit weight gamma downwards.
# Exact settlement (quadratic in z):  w(z) = -(gamma/M) (H z - z^2/2),  M = E(1-nu)/((1+nu)(1-2nu)).
# A quadratic element reproduces it exactly. At the vertices BezierTet10 and TenNodeTetrahedron
# both give the exact value; at mid-edge nodes BezierTet10 holds Bernstein control values,
# c = 2 w(mid) - (w_a + w_b)/2, not the displacement at that point.
set H 10.0; set nz 5; set E 1.0e4; set nu 0.3; set gamma 20.0
set M [expr {$E*(1.0-$nu)/((1.0+$nu)*(1.0-2.0*$nu))}]
proc wex {z} {global gamma M H; return [expr {-($gamma/$M)*($H*$z - $z*$z/2.0)}]}

# one node per edge, shared by the tets around it
proc mid {a b} {
  global midOf next
  set key [lsort -integer [list $a $b]]
  if {![info exists midOf($key)]} {
    set ca [nodeCoord $a]; set cb [nodeCoord $b]
    incr next
    node $next [expr {([lindex $ca 0]+[lindex $cb 0])/2.0}] [expr {([lindex $ca 1]+[lindex $cb 1])/2.0}] [expr {([lindex $ca 2]+[lindex $cb 2])/2.0}]
    set midOf($key) $next
  }
  return $midOf($key)
}

proc column {eleType} {
  global H nz E nu gamma midOf next
  wipe; array unset midOf
  model BasicBuilder -ndm 3 -ndf 3
  set dz [expr {$H/$nz}]
  # corner nodes: tag = 4*k + c + 1, c = 0..3 around the square, k = level
  for {set k 0} {$k <= $nz} {incr k} {
    set z [expr {$k*$dz}]
    foreach c {0 1 2 3} x {0 1 1 0} y {0 0 1 1} {node [expr {4*$k+$c+1}] $x $y $z}
  }
  set next 1000
  nDMaterial ElasticIsotropic 1 $E $nu
  set e 0
  for {set k 0} {$k < $nz} {incr k} {
    # hex corners: bottom 0..3, top 4..7
    set h {}
    foreach c {0 1 2 3} {lappend h [expr {4*$k+$c+1}]}
    foreach c {0 1 2 3} {lappend h [expr {4*($k+1)+$c+1}]}
    # six tets around the 0-6 diagonal
    foreach t {{0 1 2 6} {0 2 3 6} {0 3 7 6} {0 7 4 6} {0 4 5 6} {0 5 1 6}} {
      set v {}; foreach i $t {lappend v [lindex $h $i]}
      # orient so that node 4 is on the positive side of face 1-2-3
      set p {}; foreach n $v {lappend p [nodeCoord $n]}
      set vol 0.0
      foreach {ax ay az} [lindex $p 0] {}; foreach {bx by bz} [lindex $p 1] {}
      foreach {cx cy cz} [lindex $p 2] {}; foreach {dx dy dz2} [lindex $p 3] {}
      set u1 [expr {$bx-$ax}]; set u2 [expr {$by-$ay}]; set u3 [expr {$bz-$az}]
      set v1 [expr {$cx-$ax}]; set v2 [expr {$cy-$ay}]; set v3 [expr {$cz-$az}]
      set w1 [expr {$dx-$ax}]; set w2 [expr {$dy-$ay}]; set w3 [expr {$dz2-$az}]
      set vol [expr {$u1*($v2*$w3-$v3*$w2) - $u2*($v1*$w3-$v3*$w1) + $u3*($v1*$w2-$v2*$w1)}]
      if {$vol < 0} {set v [list [lindex $v 1] [lindex $v 0] [lindex $v 2] [lindex $v 3]]}
      foreach {n1 n2 n3 n4} $v {}
      # mid-edge order: 1-2, 2-3, 1-3, 1-4, 3-4, 2-4
      set m [list [mid $n1 $n2] [mid $n2 $n3] [mid $n1 $n3] [mid $n1 $n4] [mid $n3 $n4] [mid $n2 $n4]]
      incr e
      if {$eleType eq "BezierTet10"} {
        eval element BezierTet10 $e $v $m 1 -bodyForce 0.0 0.0 [expr {-$gamma}]
      } else {
        eval element TenNodeTetrahedron $e $v $m 1 0.0 0.0 [expr {-$gamma}]
      }
    }
  }
  foreach n [getNodeTags] {
    if {abs([lindex [nodeCoord $n] 2]) < 1e-12} {fix $n 1 1 1} else {fix $n 1 1 0}
  }
  system UmfPack; numberer RCM; constraints Plain
  test NormDispIncr 1e-12 5; algorithm Linear
  integrator LoadControl 1.0; analysis Static
  analyze 1
}

foreach eleType {BezierTet10 TenNodeTetrahedron} {
  column $eleType
  # a vertical edge of the column: vertices at the levels, mid-edge nodes between them
  set errV 0.0; set errM 0.0; set errC 0.0
  for {set k 0} {$k <= $nz} {incr k} {
    set a [expr {4*$k+1}]
    set za [lindex [nodeCoord $a] 2]
    set errV [expr {max($errV, abs([nodeDisp $a 3] - [wex $za]))}]
    if {$k < $nz} {
      set b [expr {4*($k+1)+1}]; set zb [lindex [nodeCoord $b] 2]
      set m $midOf([lsort -integer [list $a $b]])
      set zm [expr {($za+$zb)/2.0}]
      set c [expr {2.0*[wex $zm] - ([wex $za]+[wex $zb])/2.0}]
      set errM [expr {max($errM, abs([nodeDisp $m 3] - [wex $zm]))}]
      set errC [expr {max($errC, abs([nodeDisp $m 3] - $c))}]
    }
  }
  puts [format "%-18s top w = %.6f (exact %.6f)  max error: vertices %.1e, mid-edge vs w(z) %.1e, mid-edge vs control value %.1e" \
        $eleType [nodeDisp [expr {4*$nz+1}] 3] [wex $H] $errV $errM $errC]
}
