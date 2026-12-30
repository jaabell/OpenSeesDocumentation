# LadrunoCPML: reflection of a P pulse from the end of a plane-strain strip.
#
# A strip one element high (vertical displacements fixed, so only P waves travel)
# has a 10 m interior of quad elements, ended by a fixed end or by a LadrunoCPML
# layer of thickness L. A half-sine force pulse is applied at x = 0 and the
# horizontal velocity is recorded at x = 5. A 60 m strip, whose end is too far to
# send anything back within the run, gives the reflection-free reference; the
# reflected wave is the difference from it. The script prints the peak of the
# reflected wave over the peak of the incident one.
#
# Run: OpenSees LadrunoCPML_strip.tcl
set E 1.0e8; set nu 0.25; set rho 2000.0     ;# Vp = 245 m/s
set h 0.25;  set Lint 10.0
set dt 2.0e-4; set nSteps 600

proc run {end Lstrip Lpml} {
  global E nu rho h dt nSteps
  wipe
  model basic -ndm 2 -ndf 2
  set nint [expr {int($Lstrip/$h + 0.5)}]
  set nx [expr {$end eq "cpml" ? $nint + int($Lpml/$h + 0.5) : $nint}]
  for {set i 0} {$i <= $nx} {incr i} {
    node [expr {2*$i+1}] [expr {$i*$h}] 0.0
    node [expr {2*$i+2}] [expr {$i*$h}] $h
    fix [expr {2*$i+1}] 0 1
    fix [expr {2*$i+2}] 0 1
  }
  nDMaterial ElasticIsotropic 1 $E $nu $rho
  for {set i 0} {$i < $nx} {incr i} {
    set nds [list [expr {2*$i+1}] [expr {2*$i+3}] [expr {2*$i+4}] [expr {2*$i+2}]]
    if {$i < $nint} {
      element quad [expr {$i+1}] {*}$nds 1.0 PlaneStrain 1
    } else {
      # interior domain x <= Lstrip; the y bounds lie far outside the mesh, so
      # nothing is stretched in y
      element LadrunoCPML [expr {$i+1}] {*}$nds -mat 1 \
          -box -1.0e6 $Lstrip -1.0e6 1.0e6 -L $Lpml
    }
  }
  if {$end eq "fixed"} { fix [expr {2*$nx+1}] 1 0; fix [expr {2*$nx+2}] 1 0 }
  # half-sine force pulse 0.01 s long (wavelength about 2.5 m, 10 elements)
  set vals {}
  for {set k 0} {$k <= 50} {incr k} { lappend vals [expr {sin(acos(-1.0)*$k/50.0)}] }
  timeSeries Path 1 -dt 2.0e-4 -values $vals
  pattern Plain 1 1 { load 1 1000.0 0.0; load 2 1000.0 0.0 }
  set rec [expr {2*int(5.0/$h + 0.5) + 1}]
  constraints Plain; numberer RCM; system BandGeneral
  test NormDispIncr 1e-10 10; algorithm Linear
  integrator Newmark 0.5 0.25; analysis Transient
  set v {}
  for {set k 1} {$k <= $nSteps} {incr k} {
    if {[analyze 1 $dt] != 0} { error "analysis failed" }
    lappend v [nodeVel $rec 1]
  }
  return $v
}

# reference: incident peak (before 0.045 s) and the reflection-free signal
set vref [run fixed 60.0 0]
set inc 0.0
for {set k 0} {$k < $nSteps} {incr k} {
  if {($k+1)*$dt < 0.045} { set inc [expr {max($inc, abs([lindex $vref $k]))}] }
}
proc reflected {v} {
  global vref inc nSteps
  set r 0.0
  for {set k 0} {$k < $nSteps} {incr k} {
    set r [expr {max($r, abs([lindex $v $k] - [lindex $vref $k]))}]
  }
  return [expr {$r/$inc}]
}

puts [format "%-26s %s" "end of the strip" "reflected / incident"]
puts [format "%-26s %.3f" "fixed" [reflected [run fixed $Lint 0]]]
foreach L {0.5 1.0 2.0 4.0} {
  set ne [expr {int($L/$h + 0.5)}]
  puts [format "%-26s %.4f" "LadrunoCPML, L = $L ($ne el.)" [reflected [run cpml $Lint $L]]]
}
