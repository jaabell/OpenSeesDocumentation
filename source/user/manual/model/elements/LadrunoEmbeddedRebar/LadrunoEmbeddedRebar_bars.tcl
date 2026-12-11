# LadrunoEmbeddedRebar example: a 200 x 200 x 400 mm concrete column of two
# LadrunoBrick elements, every host node prescribed, with one vertical 10 mm bar
# of eight 50 mm segments tied at each node (perfect bond).
#   case truss: Truss bar (ndf 3), column stretched by eps = 1e-3
#               -> bar force E_s A eps (the host field is linear, so exact),
#               and no force in the ties.
#   case beam : dispBeamColumn bar (ndf 6), same stretch, then a slip band:
#               the upper brick shears by 0.2 mm -> the bar bends (dowel).
# Run: OpenSees LadrunoEmbeddedRebar_bars.tcl

set Es 200000.0
set db 10.0
set pi [expr {acos(-1.0)}]
set A  [expr {$pi*$db*$db/4.0}]
set I  [expr {$pi*pow($db,4)/64.0}]
set H 200.0
set nseg 8
set xb 50.0; set yb 80.0

proc build {bar} {
    global Es A I H nseg xb yb
    wipe
    model BasicBuilder -ndm 3 -ndf 3
    nDMaterial ElasticIsotropic 1 30000.0 0.2
    set tag 0
    for {set k 0} {$k < 3} {incr k} {
        foreach {x y} {0 0 200 0 200 200 0 200} {
            incr tag
            node $tag $x $y [expr {$k*$H}]
            fix $tag 1 1 1
        }
    }
    element LadrunoBrick 101 1 2 3 4 5 6 7 8 1
    element LadrunoBrick 102 5 6 7 8 9 10 11 12 1

    if {$bar eq "beam"} {
        model BasicBuilder -ndm 3 -ndf 6
    }
    for {set i 0} {$i <= $nseg} {incr i} {
        node [expr {1000+$i}] $xb $yb [expr {$i*50.0}]
    }
    if {$bar eq "beam"} {
        section Elastic 1 $Es $A $I $I [expr {$Es/2.6}] [expr {2*$I}]
        beamIntegration Lobatto 1 1 3
        geomTransf Linear 1 1.0 0.0 0.0
        for {set i 0} {$i < $nseg} {incr i} {
            element dispBeamColumn [expr {2000+$i}] [expr {1000+$i}] [expr {1001+$i}] 1 1
        }
        # a straight bar tied on its axis cannot resist a spin about that axis
        fix 1000 0 0 0 0 0 1
    } else {
        uniaxialMaterial Elastic 1 $Es
        for {set i 0} {$i < $nseg} {incr i} {
            element Truss [expr {2000+$i}] [expr {1000+$i}] [expr {1001+$i}] $A 1
        }
    }
    # the ties: host by element tag, position by natural coordinates
    for {set i 0} {$i <= $nseg} {incr i} {
        set z [expr {$i*50.0}]
        set k [expr {$z < $H ? 0 : 1}]
        if {$i == $nseg} { set k 1 }
        set zeta [expr {2.0*($z - $k*$H)/$H - 1.0}]
        element LadrunoEmbeddedRebar [expr {3000+$i}] [expr {1000+$i}] -host [expr {101+$k}] \
            -xi [expr {2*$xb/200-1}] [expr {2*$yb/200-1}] $zeta \
            -dir 0 0 1 -perfect 1.0e10 -kt 1.0e10
    }
}

proc run {ux uz} {
    # ux, uz: lists of the prescribed host displacement per node layer (z = 0, 200, 400)
    timeSeries Linear 1
    pattern Plain 1 1 {
        for {set k 0} {$k < 3} {incr k} {
            for {set j 1} {$j <= 4} {incr j} {
                set n [expr {4*$k + $j}]
                sp $n 1 [lindex $ux $k]
                sp $n 3 [lindex $uz $k]
            }
        }
    }
    constraints Transformation
    numberer RCM
    system UmfPack
    test NormDispIncr 1.0e-12 10
    algorithm Newton
    integrator LoadControl 1.0
    analysis Static
    if {[analyze 1] != 0} { error "analysis failed" }
}

set eps 1.0e-3
set expected [expr {$Es*$A*$eps}]
foreach bar {truss beam} {
    build $bar
    run {0 0 0} [list 0 [expr {$eps*$H}] [expr {2*$eps*$H}]]
    # bar axial force (the ties carry none: the bar follows the host exactly)
    if {$bar eq "truss"} {
        set N [eleResponse 2004 axialForce]
    } else {
        set N [lindex [eleResponse 2004 basicForce] 0]
    }
    puts [format "%-5s bar, stretch: bar axial force %.3f N, E_s A eps %.3f N, rel. error %.1e" \
              $bar $N $expected [expr {abs(abs($N)-$expected)/$expected}]]
}

# slip band: the upper brick shears by 0.2 mm, the lower one not
build beam
run {0 0 0.2} {0 0 0}
set out ""
for {set i 0} {$i <= $nseg} {incr i} {
    append out [format " %.2f" [lindex [eleResponse [expr {3000+$i}] force] 0]]
}
puts "beam  bar, slip band: transverse tie force on the bar nodes (N):$out"
puts [format "beam  bar, slip band: bar rotation at z = 400: %.3e (band shear %.1e)" [nodeDisp 1008 5] [expr {0.2/$H}]]
