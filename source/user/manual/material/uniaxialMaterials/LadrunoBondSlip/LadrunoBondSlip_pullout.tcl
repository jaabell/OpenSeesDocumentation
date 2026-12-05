# LadrunoBondSlip example: a bar anchored in a concrete block by two
# LadrunoEmbeddedRebar ties, pulled and pushed cyclically at its free end.
# Units N, mm, MPa. Writes pullout.out: time, end slip, bar force, then the
# slip, bond stress and damage of the inner tie.
wipe
model basic -ndm 3 -ndf 3
set i 11
foreach c {{0 0 0} {100 0 0} {100 100 0} {0 100 0} {0 0 100} {100 0 100} {100 100 100} {0 100 100}} {
    node $i {*}$c; incr i
}
foreach n {11 14 15 18} { fix $n 1 1 1 }
nDMaterial ElasticIsotropic 1 30000.0 0.2
element LadrunoBrick 100 11 12 13 14 15 16 17 18 1

# bar (d = 16 mm) along x, free end outside the block
node 21 25.0 50.0 50.0
node 22 75.0 50.0 50.0
node 23 150.0 50.0 50.0
fix 23 0 1 1
uniaxialMaterial Elastic 3 200000.0
element Truss 41 21 22 201.0 3
element Truss 42 22 23 201.0 3

# MC2010 confined, good bond: tau_max s1 s2 s3 tau_f alpha
uniaxialMaterial LadrunoBondSlip 2 15.0 1.0 2.0 6.0 6.0 0.4 -cyclic -implex
set bondScale [expr {acos(-1) * 16.0 * 50.0}]   ;# perimeter x tributary length
element LadrunoEmbeddedRebar 31 21 -host 100 -xi -0.5 0.0 0.0 -dir 1 0 0 -bond 2 -bondScale $bondScale -kt 1.0e6
element LadrunoEmbeddedRebar 32 22 -host 100 -xi  0.5 0.0 0.0 -dir 1 0 0 -bond 2 -bondScale $bondScale -kt 1.0e6

set path {0.0}
set cur 0.0
foreach p {0.3 -0.3 0.8 -0.8 1.5 -1.5 2.2 -2.2} {
    for {set k 1} {$k <= 15} {incr k} { lappend path [expr {$cur + ($p - $cur) * $k / 15.0}] }
    set cur $p
}
timeSeries Path 1 -dt 1.0 -values $path
pattern Plain 1 1 { sp 23 1 1.0 }

recorder Node -file pullout_u.out -time -node 23 -dof 1 disp
recorder Element -file pullout_f.out -ele 42 axialForce
recorder Element -file pullout_tie.out -ele 32 slip
recorder Element -file pullout_tau.out -ele 32 bondStress
recorder Element -file pullout_dmg.out -ele 32 damage

constraints Transformation
numberer RCM
system UmfPack
test NormDispIncr 1.0e-9 100 0
algorithm Newton
integrator LoadControl 1.0
analysis Static
set ok [analyze 119]
puts "analyze: $ok  damage of tie 32: [eleResponse 32 damage]  peak slips: [eleResponse 32 peakSlip]"
