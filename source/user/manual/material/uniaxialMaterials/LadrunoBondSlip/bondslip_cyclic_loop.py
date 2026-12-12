"""Generates figures/LadrunoBondSlip/bondslip_cyclic_loop.png (ladruño OpenSeesPy, imported as `opensees`)."""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import opensees as ops

BASE = [15.0, 1.0, 2.0, 6.0, 6.0, 0.4]   # MC2010 confined, good bond (N, mm)
CYCLES = [0.3, -0.3, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, 2.0, -2.0]


def ramp(targets, ds):
    path, cur = [], 0.0
    for t in targets:
        n = max(1, int(round(abs(t - cur) / ds)))
        path += [cur + (t - cur) * i / n for i in range(1, n + 1)]
        cur = t
    return path


def drive(flags, path):
    ops.wipe()
    ops.uniaxialMaterial("LadrunoBondSlip", 1, *BASE, *flags)
    ops.testUniaxialMaterial(1)
    tau = []
    for s in path:
        ops.setStrain(s)
        tau.append(ops.getStress())
    return tau


path = [0.0] + ramp(CYCLES, 0.01)
sp = [0.01 * i for i in range(1, 251)]
tp = drive([], sp)
sb = [-s for s in reversed(sp)] + [0.0] + sp
bb = [-t for t in reversed(tp)] + [0.0] + tp
fig, axs = plt.subplots(1, 2, figsize=(14.4, 5.4), sharey=True)
for ax, flags, title in ((axs[0], [], "LadrunoBondSlip default (friction slider)"),
                         (axs[1], ["-cyclic"], "LadrunoBondSlip -cyclic (EPB-style)")):
    ax.plot(sb, bb, color="0.75", lw=1.2, label="monotonic backbone")
    ax.plot(path, drive(flags, path), lw=1.6, label="cyclic, ±0.3/0.6/1.2/2.0/2.0 mm")
    ax.plot(path, drive(flags + ["-implex"], path), "--", lw=1.0, label="same with -implex")
    ax.set_title(title, fontsize=13); ax.set_xlabel("slip s [mm]"); ax.grid(alpha=0.3); ax.set_xlim(-2.5, 2.5)
axs[0].set_ylabel("bond stress τ [MPa]")
axs[1].legend(loc="lower right")
fig.suptitle("MC2010 confined good bond: τmax 15, s1 1, s2 2, s3 6 mm, τf 6, α 0.4", fontsize=10)
fig.tight_layout()
fig.savefig(sys.argv[1] if len(sys.argv) > 1 else "bondslip_cyclic_loop.png", dpi=100)
