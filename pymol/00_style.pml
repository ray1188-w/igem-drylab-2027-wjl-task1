# =====================================================================
# 00_style.pml -- shared styling for every figure
# Included by the other scripts with:  @pymol/00_style.pml
# Run PyMOL from the repository root so the relative paths resolve.
#
# NOTE: PyMOL does NOT accept inline "#" comments after a value --
# the comment text is parsed as part of the argument and the command
# fails with e.g. "unknown boolean". Keep every comment on its own line.
# =====================================================================

# ---- canvas ---------------------------------------------------------
bg_color white
set ray_opaque_background, 1
set hash_max, 300
set antialias, 2

# ---- lighting: soft, low-contrast, journal-like ---------------------
set ambient, 0.42
set direct, 0.45
set reflect, 0.35
set specular, 0.12
set shininess, 28
set ray_shadows, 0
set depth_cue, 0
set two_sided_lighting, 1

# ---- cartoon --------------------------------------------------------
set cartoon_fancy_helices, 1
set cartoon_side_chain_helper, 1
set cartoon_oval_length, 1.1
set cartoon_oval_width, 0.22
set cartoon_rect_length, 1.5
set cartoon_rect_width, 0.35
set cartoon_loop_radius, 0.15

# ---- sticks / spheres ----------------------------------------------
set stick_radius, 0.16
set stick_ball, 0
set sphere_scale, 0.22
set valence, 0
set line_width, 1.8

# ---- labels: black text, readable on a white background -------------
set label_color, black
set label_outline_color, white
set label_size, 26
set label_font_id, 7
set label_position, (0.6, 0.6, 1.6)

# ---- hydrogen bonds -------------------------------------------------
set dash_color, gray30
set dash_width, 2.6
set dash_gap, 0.22
set dash_length, 0.30

# ---- palette: deliberately NOT the PyMOL defaults -------------------
set_color prot_gray,    [0.647, 0.690, 0.741]
set_color prot_dark,    [0.435, 0.494, 0.557]
set_color pocket_blue,  [0.243, 0.396, 0.612]
set_color ligand_warm,  [0.878, 0.400, 0.212]
set_color crystal_teal, [0.106, 0.478, 0.580]
set_color label_gray,   [0.310, 0.330, 0.360]

# ---- output ---------------------------------------------------------
# 2000 px on the long edge, as required. The size itself is set per figure
# with "viewport W,H" + "ray W,H" -- there is no png_width setting in
# PyMOL 3.1 and "set png_width" aborts with "unknown Setting".
set ray_trace_mode, 0
