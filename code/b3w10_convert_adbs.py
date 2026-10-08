"""d3-zen-adbs-gait (Zenodo 10.5281/zenodo.19371521; Scafa, de Seta et al., Nat Med 2026) -> BIDS-iEEG (continuous STN LFP subset).
The release is a code+data zip; nearly all data are processed (PSDs, decoder outputs). The continuous signals are the MNE .fif
files of the two example participants of the decoder (2_CODE/DECODER/Data/P3, P4; P4's are duplicated under
1_DATA_and_SCRIPTS/FIG5_Therapy_implementation/DATA/P4/fif): channels LEFT/RIGHT (STN LFP from the sensing DBS device) and
TRIGGER (state labels) at 250 Hz. Duplicates are removed by SHA-256. Signals are written unchanged in value; units decided from
the magnitude (see report). The TRIGGER channel becomes a TRIG channel and an events.tsv of label changes.
Usage: python b3w10_convert_adbs.py <zenodo dir> <bids root>"""
import glob, hashlib, json, os, re, shutil, sys
import numpy as np, mne
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b3w10_common import write_run, wtsv, wjson, sha256_file

mne.set_log_level("ERROR")
SRC, OUT = sys.argv[1], sys.argv[2]
X_ = os.path.join(os.path.dirname(os.path.dirname(SRC.rstrip("/"))), "extract")
fifs = sorted((p for p in glob.glob(os.path.join(X_, "**", "*.fif"), recursive=True) if "venv" not in p and "site-packages" not in p and "__MACOSX" not in p), key=lambda p: ("2_CODE/DECODER" not in p, p))
seen = {}
report = {"runs": [], "duplicates": [], "files": []}
SD = os.path.join(OUT, "sourcedata", "zenodo-19371521"); os.makedirs(SD, exist_ok=True)
scans = {}
for p in fifs:
    h = sha256_file(p)
    rel = os.path.relpath(p, X_)
    if h in seen:
        report["duplicates"].append({"file": rel, "same_as": seen[h]}); continue
    seen[h] = rel
    m = re.search(r"/(P\d+)/", "/" + rel)
    part = m.group(1)
    sub = f"sub-{part}"
    base = os.path.basename(p)[:-4]
    cond = "ON" if "/ON/" in rel or base.endswith("_ON") else "OFF" if "/OFF/" in rel or base.endswith("_OFF") else None
    acq = {"dataFile_ON": "medon", "dataFile_OFF": "medoff", "TestSet": "testset"}.get(base) or (cond and f"med{cond.lower()}") or "n/a"
    runm = re.search(r"dataFile_(\d+)", base)
    stem = f"{sub}_task-decoder" + (f"_acq-{acq}" if acq != "n/a" else "") + (f"_run-{int(runm.group(1))}" if runm else "")
    raw = mne.io.read_raw_fif(p, preload=True)
    names = raw.ch_names; types = raw.get_channel_types()
    data = raw.get_data()  # SI units per channel type
    sig = [i for i, t in enumerate(types) if t != "stim"]
    trg = [i for i, t in enumerate(types) if t == "stim"]
    amp = float(np.median(np.abs(data[sig]))) if sig else 0.0
    if amp < 1e-2:
        Xs = data[sig] * 1e6; unit = "µV"; unote = "fif values in V x 1e6"
    else:
        Xs = data[sig]; unit = "n/a"; unote = "fif values as stored (labelled V in the fif, magnitude median |x| = %.3g suggests another unit)" % amp
    cols = [Xs[k] for k in range(len(sig))] + [data[i] for i in trg]
    X = np.stack(cols, axis=1)
    chn = [names[i] for i in sig] + [names[i] for i in trg]
    cht = ["DBS"] * len(sig) + ["TRIG"] * len(trg)
    chu = [unit] * len(sig) + ["n/a"] * len(trg)
    fs = float(raw.info["sfreq"])
    D = os.path.join(OUT, sub, "ieeg")
    r = write_run(D, stem, X, fs, chn, chu, cht, {
        "TaskName": "decoder",
        "TaskDescription": "Example recordings shipped with the authors' decoder (release 2_CODE/DECODER/README.md): P3 = example participant for L-DOPA (medication state) classification, P4 = example participant for locomotor-activity classification (MED-ON and MED-OFF files). The TRIGGER channel holds the class labels (label legends in the Triggerdef files, sourcedata).",
        "PowerLineFrequency": 50, "SoftwareFilters": "n/a", "HardwareFilters": "n/a",
        "iEEGReference": "n/a (sensing DBS device; bipolar sensing configuration not stated in the release files)",
        "iEEGPlacementScheme": "Subthalamic nucleus DBS leads, LEFT / RIGHT hemisphere (channel names); Parkinson's disease",
        "Manufacturer": "n/a",
    }, ch_extra=[{"description": f"STN LFP {n.lower()} hemisphere (fif channel {n}; {unote})", "group": n} for n in [names[i] for i in sig]] +
                [{"description": "activity label channel (fif stim channel TRIGGER), values unchanged", "group": "n/a"} for _ in trg],
        comment=f"b3w10_convert_adbs.py: Zenodo 19371521 {rel}")
    ev = []
    if trg:
        t = data[trg[0]]
        ch = np.flatnonzero(np.diff(np.r_[0, t]) != 0)
        for k, i0 in enumerate(ch):
            i1 = ch[k + 1] if k + 1 < len(ch) else len(t)
            ev.append([round(i0 / fs, 6), round((i1 - i0) / fs, 6), "label", float(t[i0]), int(i0)])
    wtsv(os.path.join(D, stem + "_events.tsv"), ["onset", "duration", "trial_type", "value", "sample"], ev)
    r.update(stem=stem, file=rel, amp=amp, unit=unit, n_events=len(ev), labels=sorted({e[3] for e in ev}))
    report["runs"].append(r); scans.setdefault(sub, []).append([f"ieeg/{stem}_ieeg.vhdr", "n/a"])
    dst = os.path.join(SD, rel); os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copy(p, dst)
    print(stem, json.dumps({k: r[k] for k in ("n_samples", "duration_s", "roundtrip_ok", "amp", "unit", "n_events", "labels")}), flush=True)
# label legends and the decoder README next to the data (targeted paths; a full walk of the 89k-file extract is too slow on Ceph)
DEC = os.path.join(X_, "ActivityDependentDBS_DATA_CODE", "2_CODE", "DECODER")
for p in sorted(glob.glob(os.path.join(DEC, "src", "**", "Triggerdef", "*.txt"), recursive=True) + glob.glob(os.path.join(DEC, "src", "Triggerdef", "*.txt")) + [os.path.join(DEC, "README.md")]):
    if os.path.isfile(p):
        rel = os.path.relpath(p, X_); dst = os.path.join(SD, rel); os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copy(p, dst)
        if rel not in report["files"]: report["files"].append(rel)
for sub, rows in scans.items():
    wtsv(os.path.join(OUT, sub, f"{sub}_scans.tsv"), ["filename", "acq_time"], sorted(rows))
shutil.copytree(os.path.join(SRC, "_repository_metadata"), os.path.join(SD, "_repository_metadata"), dirs_exist_ok=True)
os.makedirs(os.path.join(OUT, "code"), exist_ok=True)
for fn in (__file__, "b3w10_common.py", "b3w3_common.py"):
    shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.path.basename(fn)), os.path.join(OUT, "code", os.path.basename(fn)))
json.dump(report, open(os.path.join(OUT, "code", "conversion_report.json"), "w"), indent=1, default=str)
print(json.dumps({"runs": len(report["runs"]), "dups": len(report["duplicates"]), "hours": sum(r["duration_s"] for r in report["runs"]) / 3600, "files": report["files"][:40]}, indent=1))
print("CONVERT_DONE")
