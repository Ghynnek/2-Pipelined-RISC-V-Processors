"""Build the Project 2 Canvas submission, same layout as `3810_tf.sh submit sw|hw`.

    submissions/proj2/submit_proj2_sw.zip   -> src/ test/ riscv/ Proj2_report.pdf
    submissions/proj2/submit_proj2_hw.zip   -> src/ test/ riscv/ Proj2_report.pdf
    submissions/proj2/Proj2_report.pdf      (also uploaded on its own to Canvas)

Usage (Windows or Linux), from this folder:
    python make_submission.py

Put these in place first, then re-run:
  * report/Proj2_report.pdf           your finished report exported to PDF
  * any *.wlf waveform files you want to include: drop them in
      wlf/sw/   (1.c.i and 1.c.ii: base, cf, mergesort[, extrasort])
      wlf/hw/   (optional, 2.e)
    They are copied into each zip's test/ folder.
Scratch files are skipped: Questa work/ libraries, transcript, *.bak, dump.txt.
"""
import os, sys, zipfile, glob, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "submissions", "proj2")
REPORT = os.path.join(HERE, "report", "Proj2_report.pdf")
SKIP_DIRS = {"work"}
SKIP_FILES = {"transcript", "dump.txt", "dump", "modelsim.ini"}
SKIP_EXT = {".bak", ".wlf"}  # wlf files only come from the wlf/ folders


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


def build(kind, proj_dir, extra_wlf_dirs):
    os.makedirs(OUT, exist_ok=True)
    zpath = os.path.join(OUT, f"submit_proj2_{kind}.zip")
    warn = []
    with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
        counts = {d: add_tree(z, os.path.join(proj_dir, d), d) for d in ("src", "test", "riscv")}
        wlfs = []
        for d in extra_wlf_dirs:
            for w in sorted(glob.glob(os.path.join(d, "*.wlf"))):
                z.write(w, "test/" + os.path.basename(w)); wlfs.append(os.path.basename(w))
        if os.path.isfile(REPORT):
            z.write(REPORT, "Proj2_report.pdf")
        else:
            warn.append("report/Proj2_report.pdf not found -> zip has NO report yet")
        if not wlfs:
            warn.append(f"no .wlf files in {', '.join(os.path.relpath(d, HERE) for d in extra_wlf_dirs)}")
    print(f"{os.path.relpath(zpath, HERE)}: src {counts['src']}, test {counts['test']}, riscv {counts['riscv']} files, wlf {wlfs}")
    for w in warn:
        print("   WARNING:", w)


build("sw", os.path.join(HERE, "proj_sw"), [os.path.join(HERE, "wlf", "sw")])
build("hw", os.path.join(HERE, "proj_hw"), [os.path.join(HERE, "wlf", "hw")])
if os.path.isfile(REPORT):
    shutil.copy(REPORT, os.path.join(OUT, "Proj2_report.pdf"))
    print("submissions/proj2/Proj2_report.pdf copied (upload it separately too)")
print("Upload to Canvas in ONE submission: submit_proj2_sw.zip, submit_proj2_hw.zip, Proj2_report.pdf")
