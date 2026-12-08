#!/usr/bin/env python3
"""Split a PDB entry into a receptor (protein only) and a ligand (one HETATM
residue), stripping everything the assessment asks you to remove.

Pure standard library -- no PyMOL, no BioPython needed, so this runs in any
Python 3.8+ shell.

Examples
--------
3PTB (default):  python prep/prepare.py prep/raw/3PTB.pdb
4EY7:            python prep/prepare.py prep/raw/4EY7.pdb --ligand E20 \
                     --chains A --drop HOH NAG EDO NO3
"""

import argparse
import os
import sys

# Defaults match the 3PTB column of the system-selection table.
DEFAULT_LIGAND = "BEN"
DEFAULT_CHAINS = "A"
DEFAULT_DROP = ["HOH", "CA"]


def parse_args():
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("pdb", help="input PDB file, e.g. prep/raw/3PTB.pdb")
    p.add_argument("--ligand", default=DEFAULT_LIGAND,
                   help=f"ligand residue name to extract (default: {DEFAULT_LIGAND})")
    p.add_argument("--chains", default=DEFAULT_CHAINS,
                   help=f"chains to keep, comma separated (default: {DEFAULT_CHAINS})")
    p.add_argument("--drop", nargs="*", default=DEFAULT_DROP,
                   help=f"residue names to discard besides water "
                        f"(default: {' '.join(DEFAULT_DROP)})")
    p.add_argument("--outdir", default="docking",
                   help="output directory (default: docking)")
    return p.parse_args()


def main():
    args = parse_args()
    keep_chains = {c.strip() for c in args.chains.split(",") if c.strip()}
    drop = {r.upper() for r in args.drop} | {"HOH", "WAT", "DOD"}

    receptor, ligand = [], []
    skipped_altloc = 0
    total_atoms = 0

    with open(args.pdb) as fh:
        for line in fh:
            rec = line[:6]
            if rec not in ("ATOM  ", "HETATM"):
                continue
            total_atoms += 1
            resname = line[17:20].strip().upper()
            chain = line[21]
            altloc = line[16]

            if chain not in keep_chains:
                continue
            # Keep only the first alternate conformation, otherwise you get
            # duplicate atoms at slightly different coordinates.
            if altloc not in (" ", "", "A"):
                skipped_altloc += 1
                continue

            if resname == args.ligand.upper():
                ligand.append(line)
            elif rec == "ATOM  " and resname not in drop:
                receptor.append(line)
            # every other HETATM (water, ions, additives) is dropped

    if not ligand:
        sys.exit(f"[error] no '{args.ligand}' residue found in {args.pdb}. "
                 f"Check the ligand code and the chain you kept.")
    if not receptor:
        sys.exit(f"[error] receptor is empty. Check --chains (kept: {args.chains}).")

    os.makedirs(args.outdir, exist_ok=True)
    rec_path = os.path.join(args.outdir, "receptor.pdb")
    lig_path = os.path.join(args.outdir, "ligand.pdb")

    with open(rec_path, "w") as fh:
        fh.writelines(receptor)
        fh.write("END\n")
    with open(lig_path, "w") as fh:
        fh.writelines(ligand)
        fh.write("END\n")

    # Report the residues lining the binding site -- handy sanity check and
    # the starting point for the Figure 3 residue labels.
    rec_res = {l[17:27] for l in receptor}
    print(f"input            : {args.pdb}  ({total_atoms} atoms)")
    print(f"chains kept      : {','.join(sorted(keep_chains))}")
    print(f"residues dropped : {' '.join(sorted(drop))}")
    if skipped_altloc:
        print(f"altloc skipped   : {skipped_altloc} atoms")
    print(f"receptor         : {len(receptor):5d} atoms, {len(rec_res)} residues -> {rec_path}")
    print(f"ligand           : {len(ligand):5d} atoms, resname {args.ligand} -> {lig_path}")
    print("next             : python prep/make_vina_config.py docking/ligand.pdb")


if __name__ == "__main__":
    main()
