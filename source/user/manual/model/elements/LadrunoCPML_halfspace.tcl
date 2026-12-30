# LadrunoCPML: a 2D elastic half-space truncated with -box layers on three sides.
#
# Plane strain, interior |x| <= 20 m, -20 m <= y <= 0 (free surface at y = 0),
# 0.5 m quads. A vertical force pulse (half-sine, 0.04 s) acts at the surface at
# x = 0 and sends P, S and Rayleigh waves outwards. The mesh is closed either by
# fixed nodes on the sides and bottom, or by a LadrunoCPML layer of thickness
# Lpml around them, corners included. The ymax bound of -box lies above the
# mesh, so the free surface is not stretched. The script prints the kinetic
# energy of the interior at a few times, over its largest value before 0.08 s,
# when the first (P) wave reaches the edge of the interior.
#
# Run: OpenSees LadrunoCPML_halfspace.tcl
set E 1.0e8; set nu 0.25; set rho 2000.0   ;# Vp = 245, Vs = 141, VR = 130 m/s
set h 0.5; set W 20.0; set D 20.0; set Lpml 4.0
set dt 1.0e-3; set nSteps 800

proc run {mode} {
  global E nu rho h W D Lpml dt nSteps
  wipe
  model basic -ndm 2 -ndf 2
  nDMaterial ElasticIsotropic 1 $E $nu $rho
  set Lb [expr {$mode eq "cpml" ? $Lpml : 0.0}]
  set x0 [expr {-$W - $Lb}]; set y0 [expr {-$D - $Lb}]
  set nx [expr {int((2*$W + 2*$Lb)/$h + 0.5)}]
  set ny [expr {int(($D + $Lb)/$h + 0.5)}]
  set interior {}
  for {set j 0} {$j <= $ny} {incr j} {
    for {set i 0} {$i <= $nx} {incr i} {
      set x [expr {$x0 + $i*$h}]; set y [expr {$y0 + $j*$h}]
      set n [expr {$j*($nx+1) + $i + 1}]
      node $n $x $y
      if {abs($x) <= $W + 1e-9 && $y >= -$D - 1e-9} { lappend interior $n }
      if {$i == 0 || $i == $nx || $j == 0} { fix $n 1 1 }
    }
  }
  set e 0
  for {set j 0} {$j < $ny} {incr j} {
    for {set i 0} {$i < $nx} {incr i} {
      set n1 [expr {$j*($nx+1) + $i + 1}]
      set nds [list $n1 [expr {$n1+1}] [expr {$n1+$nx+2}] [expr {$n1+$nx+1}]]
      set xc [expr {$x0 + ($i+0.5)*$h}]; set yc [expr {$y0 + ($j+0.5)*$h}]
      if {abs($xc) < $W && $yc > -$D} {
        element quad [incr e] {*}$nds 1.0 PlaneStrain 1
      } else {
        element LadrunoCPML [incr e] {*}$nds -mat 1 \
            -box [expr {-$W}] $W [expr {-$D}] 1.0e6 -L $Lpml
      }
    }
  }
  set src [expr {$ny*($nx+1) + $nx/2 + 1}]
  set vals {}
  for {set k 0} {$k <= 40} {incr k} { lappend vals [expr {sin(acos(-1.0)*$k/40.0)}] }
  timeSeries Path 1 -dt 1.0e-3 -values $vals
  pattern Plain 1 1 { load $src 0.0 -1.0e5 }
  constraints Plain; numberer RCM; system UmfPack
  test NormDispIncr 1e-10 10; algorithm Linear
  integrator Newmark 0.5 0.25; analysis Transient
  set m [expr {$rho*$h*$h}]   ;# nodal mass, for the energy estimate only
  set ke {}
  for {set k 1} {$k <= $nSteps} {incr k} {
    if {[analyze 1 $dt] != 0} { error "analysis failed" }
    set t [expr {$k*$dt}]
    if {$t <= 0.08 || $k % 100 == 0} {
      set s 0.0
      foreach n $interior {
        set s [expr {$s + [nodeVel $n 1]**2 + [nodeVel $n 2]**2}]
      }
      dict set ke $k [expr {0.5*$m*$s}]
    }
  }
  return $ke
}

set res(fixed) [run fixed]
set res(cpml)  [run cpml]
foreach mode {fixed cpml} {
  set ref($mode) 0.0
  dict for {k v} $res($mode) { if {$k*$dt <= 0.08} { set ref($mode) [expr {max($ref($mode), $v)}] } }
}
puts [format "%-8s %12s %14s" "t (s)" "fixed" "LadrunoCPML"]
foreach k {100 200 400 600 800} {
  puts [format "%-8.1f %12.3f %14.5f" [expr {$k*$dt}] \
      [expr {[dict get $res(fixed) $k]/$ref(fixed)}] [expr {[dict get $res(cpml) $k]/$ref(cpml)}]]
}
