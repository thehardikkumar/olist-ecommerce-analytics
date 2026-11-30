"""
Profiles all CSV files in a folder: row counts, columns, data types, null counts, and one sample row.
Usage (Anaconda Prompt):
    python 00_profile_olist.py "C:\\Users\\Nice\\Downloads\\olist"
Writes olist_profile.txt in the current folder.
"""
import sys, os, glob
import pandas as pd

if len(sys.argv) < 2:
    sys.exit('Give the folder with the CSV files, e.g. python 00_profile_olist.py "C:\\Users\\Nice\\Downloads\\olist"')

folder = sys.argv[1]
files = sorted(glob.glob(os.path.join(folder, "**", "*.csv"), recursive=True))
if not files:
    sys.exit("No CSV files found in " + folder)

lines = []
for f in files:
    df = pd.read_csv(f, low_memory=False)
    lines.append("=" * 70)
    lines.append(f"{os.path.basename(f)}   rows={len(df)}   cols={df.shape[1]}")
    lines.append("-" * 70)
    for c in df.columns:
        lines.append(f"  {c:<40} {str(df[c].dtype):<10} nulls={int(df[c].isna().sum()):<7} e.g. {str(df[c].dropna().iloc[0])[:40] if df[c].notna().any() else ''}")
    lines.append("")

text = "\n".join(lines)
open("olist_profile.txt", "w", encoding="utf-8").write(text)
print(text)
print("\nSaved: olist_profile.txt")
