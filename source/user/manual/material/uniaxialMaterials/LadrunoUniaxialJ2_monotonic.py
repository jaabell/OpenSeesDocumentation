# LadrunoUniaxialJ2: monotonic tension against the closed form (MPa).
# With p = eps - sigma/E the plastic strain, monotonic loading gives
#   sigma = s0 + Qinf (1 - exp(-b p)) + Hiso p + sum_k C_k/g_k (1 - exp(-g_k p))
import math
import openseespy.opensees as ops

E = 200000.0
s0, Qinf, b, Hiso = 250.0, 100.0, 20.0, 500.0
kin = [(20000.0, 200.0), (2000.0, 10.0)]          # (C_k, gamma_k)

def run(nsteps):
    ops.wipe()
    ops.model('basic', '-ndm', 1, '-ndf', 1)
    ops.uniaxialMaterial('LadrunoUniaxialJ2', 1, E, '-iso', 'voce', s0, Qinf, b, Hiso,
                         '-kin', len(kin), *[v for ck in kin for v in ck])
    ops.testUniaxialMaterial(1)
    err = 0.0
    for i in range(1, nsteps + 1):
        eps = i * 0.05 / nsteps
        ops.setStrain(eps)
        sig = ops.getStress()
        p = eps - sig / E
        if p > 1.0e-9:          # plastic points only (round-off makes p slightly positive when elastic)
            ref = s0 + Qinf * (1 - math.exp(-b * p)) + Hiso * p + sum(C / g * (1 - math.exp(-g * p)) for C, g in kin)
            err = max(err, abs(sig - ref) / ref)
    return sig, err

# backward Euler: the error is first order in the strain step
for n in (500, 5000, 50000):
    sig, err = run(n)
    print(f"{n:6d} steps to strain 0.05: stress {sig:.3f} MPa, max relative error against the closed form {err:.1e}")
