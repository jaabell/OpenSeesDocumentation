# BezierTet10: nodal distribution of the self-weight for each basis / mass option.
# One straight-sided tetrahedron with legs 2, 3, 4 (V = 4), body force -1 in z,
# all nodes fixed: the z reactions are the nodal loads.
proc run {label opts} {
  wipe
  model BasicBuilder -ndm 3 -ndf 3
  set X {{0 0 0} {2 0 0} {0 3 0} {0 0 4}}
  for {set i 0} {$i < 4} {incr i} { node [expr {$i+1}] {*}[lindex $X $i] }
  set n 5
  foreach e {{1 2} {2 3} {1 3} {1 4} {3 4} {2 4}} {
    lassign $e a b
    node $n {*}[lmap p [lindex $X [expr {$a-1}]] q [lindex $X [expr {$b-1}]] {expr {($p+$q)/2.0}}]
    incr n
  }
  nDMaterial ElasticIsotropic 1 1000.0 0.25 1.0
  element BezierTet10 1 1 2 3 4 5 6 7 8 9 10 1 {*}$opts -bodyForce 0 0 -1.0
  for {set i 1} {$i <= 10} {incr i} { fix $i 1 1 1 }
  system FullGeneral; numberer Plain; constraints Plain
  integrator LoadControl 1.0; algorithm Linear; analysis Static
  analyze 1
  reactions
  set sum 0.0
  for {set i 1} {$i <= 10} {incr i} { set sum [expr {$sum + [nodeReaction $i 3]}] }
  puts [format "%-19s vertices %.6f  mid-edges %.6f  sum %.6f" $label \
        [nodeReaction 1 3] [nodeReaction 5 3] $sum]
}
run "bernstein rowsum" {}
run "bernstein HRZ"    {-lumped HRZ}
run "lagrange  HRZ"    {-basis lagrange}
run "lagrange  -cMass" {-basis lagrange -cMass}
