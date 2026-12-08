# =====================================================================
# Figure 3 -- close-up: pocket residues, labels, hydrogen bonds
#   pymol -cq pymol/03_pocket.pml           (run from the repository root)
# =====================================================================
@pymol/00_style.pml

load docking/receptor.pdb, receptor
load docking/ligand.pdb, crystal
hide everything

# Faint backbone for depth; delete or comment out for a cleaner sticks-only look.
show cartoon, receptor
color prot_dark, receptor
set cartoon_transparency, 0.78, receptor

# --- pocket residues --------------------------------------------------
# Two tiers, so the figure stays readable: everything within 4.0 A is drawn as
# sticks, but only the direct-contact shell (3.7 A) gets a text label.
# For 3PTB the 3.7 A shell is Asp189, Ser190, Gln192, Ser195, Gly216, Gly219,
# Gly226 -- computed from the crystal coordinates, not guessed.
select pocket, byres (receptor within 4.0 of crystal)
show sticks, pocket
color pocket_blue, pocket
set stick_radius, 0.15, pocket
# sticks only for the labelled shell, no patchy backbone
hide cartoon, pocket

select nearres, byres (receptor within 3.7 of crystal)

# --- ligand -----------------------------------------------------------
show sticks, crystal
color ligand_warm, crystal
set stick_radius, 0.21, crystal

# --- hydrogen bonds as dashed lines -----------------------------------
# N/O ... N/O within 3.5 A is a reasonable proxy for a polar contact.
# Prune the list by hand in the GUI if a dash is really a close contact.
distance hbonds, (crystal and elem N+O), (pocket and elem N+O), 3.5, mode=2
set dash_color, gray20, hbonds
set dash_width, 2.8, hbonds
hide everything, hbonds
show dashes, hbonds

# --- residue labels (residue name + number) ---------------------------
label nearres and name CA, "%s%s" % (resn, resi)
set label_size, 26, nearres
# lift the text slightly toward the viewer so it clears the side chains
set label_position, (0.9, 0.9, 2.2), nearres
set label_color, black, nearres

# --- camera -----------------------------------------------------------
orient crystal
turn y, 10
zoom crystal, 9

# --- render -----------------------------------------------------------
viewport 2000, 1500
ray 2000, 1500
png figures/figure3_pocket.png
print "wrote figures/figure3_pocket.png"
