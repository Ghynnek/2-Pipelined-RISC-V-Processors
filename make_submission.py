"""Build the Project 2 Canvas submission (same layout as `3810_tf.sh submit sw|hw`).

    submissions/proj2/submit_proj2_sw.zip  <- proj_sw/{src,test,riscv}            + Proj2_report.pdf
    submissions/proj2/submit_proj2_hw.zip  <- cpre3810-toolflow/proj/{src,test,riscv} + Proj2_report.pdf
    submissions/proj2/Proj2_report.pdf     (also uploaded on its own)

Usage, from the repository root:   python make_submission.py
Before running: export Project2_Report/Proj2_report_FINAL.docx to PDF as
Project2_Report/Proj2_report.pdf. Optional waveform files: put *.wlf in
wlf/sw/ or wlf/hw/ and they are added to that zip's test/ folder.
Questa scratch files (work/, transcript, *.bak, *.wlf in src/test) are skipped.
"""
import os, glob, shutil, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "submissions", "proj2")
REPORT = os.path.join(HERE, "Project2_Report", "Proj2_report.pdf")
SKIP_DIRS = {"work"}
SKIP_FILES = {"transcript", "dump.txt", "modelsim.ini"}
SKIP_EXT = {".bak", ".wlf"}


def add_tree(z, src_root, arc_root):
    n = 0
    for r, dirs, files in os.walk(src_root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        for f in sorted(files):
            if f in SKIP_FILES or os.path.splitext(f)[1].lower() in SKIP_EXT:
                continue
            p = os.path.join(r, f)
            z.write(p, arc_root + "/" + os.path.relpath(p, src_root).replace(os.sep, "/"))
            n += 1
    return n


def build(kind, proj_dir):
    os.makedirs(OUT, exist_ok=True)
    zpath = os.path.join(OUT, f"submit_proj2_{kind}.zip")
    with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
        counts = {d: add_tree(z, os.path.join(proj_dir, d), d) for d in ("src", "test", "riscv")}
        wlfs = sorted(glob.glob(os.path.join(HERE, "wlf", kind, "*.wlf")))
        for w in wlfs:
            z.write(w, "test/" + os.path.basename(w))
        if os.path.isfile(REPORT):
            z.write(REPORT, "Proj2_report.pdf")
    print(f"{os.path.relpath(zpath, HERE)}: src {counts['src']}, test {counts['test']}, riscv {counts['riscv']} files, {len(wlfs)} wlf")
    if not os.path.isfile(REPORT):
        print("   WARNING: Project2_Report/Proj2_report.pdf not found -> zip has NO report yet")


build("sw", os.path.join(HERE, "proj_sw"))
build("hw", os.path.join(HERE, "cpre3810-toolflow", "proj"))
if os.path.isfile(REPORT):
    shutil.copy(REPORT, os.path.join(OUT, "Proj2_report.pdf"))
print("Upload to Canvas in ONE submission: submit_proj2_sw.zip, submit_proj2_hw.zip, Proj2_report.pdf")
