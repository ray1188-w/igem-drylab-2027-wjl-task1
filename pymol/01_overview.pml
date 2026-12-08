# =====================================================================
# Figure 1 -- overview: where does the ligand sit on the protein?
#   pymol -cq pymol/01_overview.pml        (run from the repository root)
# =====================================================================
@pymol/00_style.pml

load docking/receptor.pdb, receptor
load docking/ligand.pdb, crystal
hide everything

# --- protein body ----------------------------------------------------
show cartoon, receptor
color prot_gray, receptor
# Two-tone cartoon: helices one step darker than sheets, so the fold reads
# as a solid object instead of a flat grey silhouette.
color prot_dark, receptor and (ss H+L)

# A full-body translucent surface buries the ligand: at 9 heavy atoms it
# simply disappears behind the shell. Instead, surface ONLY the residues
# lining the pocket, which reads as "the ligand sits in this cavity".
select pocketzone, byres (receptor within 5.0 of crystal)
create surf, pocketzone
hide everything, surf
show surface, surf
color pocket_blue, surf
set transparency, 0.55, surf

# --- ligand ----------------------------------------------------------
show sticks, crystal
show spheres, crystal
set stick_transparency, 0.0, crystal
color ligand_warm, crystal
set sphere_scale, 0.26, crystal
set stick_radius, 0.26, crystal

# --- camera ----------------------------------------------------------
# Fixed light direction so consecutive renders are comparable.
set light, [-0.35, -0.45, -0.82]
orient receptor
zoom receptor, 0.95
turn y, 8

# TIP: for a pocket-centred variant (ligand larger on screen) swap the two
# lines above for:
#     orient crystal
#     zoom crystal, 12

# --- render ----------------------------------------------------------
viewport 2000, 1500
ray 2000, 1500
png figures/figure1_overview.png
print "wrote figures/figure1_overview.png"
