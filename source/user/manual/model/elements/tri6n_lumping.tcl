# tri6n lumped masses: one straight-sided element, area 0.5, rho 2 (mass 1.0).
# Masses are measured as 1/acceleration under a unit nodal load (central
# difference reports the true acceleration from the second step on). A zero
# mass gives an unbounded acceleration, printed as 0.
foreach opt {"-lumped rowsum" "-lumped HRZ"} {
  wipe
  model basic -ndm 2 -ndf 2
  node 1 1.0 0.0; node 2 0.0 1.0; node 3 0.0 0.0
  node 4 0.5 0.5; node 5 0.0 0.5; node 6 0.5 0.0
  nDMaterial ElasticIsotropic 1 1.0e-12 0.25 2.0   ;# no stiffness: only the mass acts
  eval element tri6n 1 1 2 3 4 5 6 1.0 PlaneStrain 1 $opt
  timeSeries Constant 1
  pattern Plain 1 1 { for {set n 1} {$n <= 6} {incr n} { load $n 1.0 1.0 } }
  constraints Plain; numberer Plain; system Diagonal -lumped
  integrator CentralDifference; algorithm Linear; analysis Transient
  analyze 2 1.0e-6
  set m {}
  for {set n 1} {$n <= 6} {incr n} {
    set a [nodeAccel $n 2]
    if {abs($a) > 1.0e6} { lappend m 0 } else { lappend m [format %.4f [expr {1.0/$a}]] }
  }
  puts "$opt: corners [lrange $m 0 2]  mid-sides [lrange $m 3 5]"
}
