# =====================================================================
# Figure 2 -- superposition: predicted pose vs crystal pose + RMSD
#   pymol -cq pymol/02_superposition.pml    (run from the repository root)
# =====================================================================
@pymol/00_style.pml

load docking/receptor.pdb, receptor
load docking/ligand.pdb, crystal
load docking/poses/out.pdbqt, vina_raw

# Vina writes every pose as a separate MODEL. create(name, sel, source_state,
# target_state) keeps ONLY state 1. The obvious-looking spelling
#   create predicted, vina_raw and state 1
# does NOT work: "state" is not an atom selection, so all 9 models are copied
# as 9 states of the new object and every later rms_cur call averages over
# them, silently inflating the reported RMSD.
create predicted, vina_raw, 1, 1
delete vina_raw
hide everything

# --- context: the pocket, as thin neutral lines -----------------------
select pocket, byres (receptor within 4.0 of crystal)
show sticks, pocket
color label_gray, pocket
set stick_radius, 0.10, pocket
hide cartoon, pocket

# --- the two poses ----------------------------------------------------
show sticks, crystal
color crystal_teal, crystal
set stick_radius, 0.28, crystal

show sticks, predicted
color ligand_warm, predicted
set stick_radius, 0.28, predicted

# --- RMSD -------------------------------------------------------------
# rms_cur compares the two objects in place, WITHOUT superimposing them.
# That is the point: the receptor was never moved, so both ligands already
# share the crystal coordinate frame. Using "align" here would translate and
# rotate one pose onto the other and report a misleadingly small number.
# Hydrogens are excluded so the atom lists pair up one-to-one by name.
python
from pymol import cmd
import math

a, b = "crystal and not elem H", "predicted and not elem H"
na, nb = cmd.count_atoms(a), cmd.count_atoms(b)
nstate = cmd.count_states("predicted")
if nstate != 1: print("!! predicted has %d states -- RMSD would be averaged over all of them" % nstate)

names = []
cmd.iterate(a, "names.append(name)", space={"names": names})

ca = cmd.get_coords(a)
cb = cmd.get_coords(b)


def rmsd(pair):
    """pair maps crystal atom index -> predicted atom index."""
    s = sum(math.dist(tuple(ca[i]), tuple(cb[pair[i]])) ** 2 for i in pair)
    return math.sqrt(s / len(pair))


# 1) strict, name-by-name pairing (what a naive RMSD reports)
direct = {i: i for i in range(len(names))}
r_direct = rmsd(direct)

# 2) symmetry-corrected: the two amidinium nitrogens are chemically
#    equivalent, so swapping them is not a different pose. Take the best.
swap = dict(direct)
if "N1" in names and "N2" in names:
    i1, i2 = names.index("N1"), names.index("N2")
    swap[i1], swap[i2] = i2, i1
r_swap = rmsd(swap)

verdict = "SUCCESS" if r_direct < 2.0 else "FAILED"

print("### heavy atoms     : crystal=%d  predicted=%d" % (na, nb))
print("### RMSD strict     : %.2f A" % r_direct)
print("### RMSD N1/N2 swap : %.2f A" % r_swap)
print("### verdict (2 A)   : %s" % verdict)

with open("figures/rmsd.txt", "w") as fh:
    fh.write("RMSD (heavy atoms, no superposition, name-paired) = %.2f A\n" % r_direct)
    fh.write("RMSD after swapping the two equivalent amidinium N = %.2f A\n" % r_swap)
    fh.write("heavy atoms: crystal=%d, predicted=%d\n" % (na, nb))
    fh.write("verdict against the 2 A convention: %s\n" % verdict)

# put the number on the figure, offset above the ligand centroid so it
# cannot collide with the sticks
cent = [sum(p[i] for p in ca) / len(ca) for i in range(3)]
cent[1] += 4.0
cnt = cmd.pseudoatom("rmsd_text", pos=cent)
cmd.set("label_size", 30, "rmsd_text")
cmd.set("label_color", "black", "rmsd_text")
cmd.set("label_outline_color", "white", "rmsd_text")
# The label argument is evaluated as a PYTHON EXPRESSION once per atom, so a
# bare "RMSD = 1.13 A" fails with "Label-Error: failed to compile
# expression". repr() wraps the text in quotes, making it a valid one.
cmd.label("rmsd_text", repr("RMSD = %.2f A" % r_direct))
python end

hide everything, rmsd_text
show labels, rmsd_text

# --- camera -----------------------------------------------------------
# "orient" on a planar ligand looks down its normal, which is the clearest
# angle for judging an in-plane offset. Add a small tilt for readability:
orient crystal
turn y, 12
zoom crystal, 6.5

# --- render -----------------------------------------------------------
viewport 2000, 1500
ray 2000, 1500
png figures/figure2_superposition.png
print "wrote figures/figure2_superposition.png -- RMSD is in figures/rmsd.txt"
