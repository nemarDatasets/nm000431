"""Decoder examples (Zenodo 10.5281/zenodo.19371521; Scafa, de Seta et al., Nat Med 2026) -> BIDS-iEEG (continuous STN LFP subset).
The release is a code+data zip; nearly all data are processed (PSDs, decoder outputs). The continuous signals are the MNE .fif
files in the decoder data directory. The Figure 5 directory contains duplicates.
Channels include STN LFP and TRIGGER at 250 Hz. Duplicates are removed by SHA-256. Signals are written as float32 without rescaling. Physical calibration is undocumented. The TRIGGER channel becomes a TRIG channel and an events.tsv of label changes.
Usage: python convert_adbs.py <extracted archive root> <new output directory>"""
import json, os, re, shutil, sys
from pathlib import Path
import numpy as np, mne
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from adbs_common import write_run, wtsv, sha256_file

mne.set_log_level("ERROR")
SRC, OUT = sys.argv[1], sys.argv[2]
X_ = os.path.abspath(SRC)

roots = [p / "2_CODE/DECODER/Data" for p in (Path(X_), Path(X_) / "ActivityDependentDBS_DATA_CODE")
         if (p / "2_CODE/DECODER/Data").is_dir()]
if len(roots) != 1:
    raise SystemExit("Expected one decoder data directory in the extracted release")
decoder = roots[0]
figure = decoder.parents[2] / "1_DATA_and_SCRIPTS/FIG5_Therapy_implementation/DATA"
fifs = sorted(decoder.rglob("*.fif"))
copies = sorted(figure.rglob("*.fif"))
if len(fifs) != 7 or len(copies) != 4:
    raise SystemExit("Expected seven decoder inputs and four Figure 5 copies")
hashes = {sha256_file(p) for p in fifs}
if len(hashes) != 7 or any(sha256_file(p) not in hashes for p in copies):
    raise SystemExit("Unexpected duplicate or unmatched FIF recording")
report = {"runs": [], "duplicate_count": len(copies)}
scans = {}
stems = set()
for p in fifs:
    rel = p.relative_to(decoder)
    part = rel.parts[0]
    if not re.fullmatch(r"P[0-9]+", part):
        raise SystemExit("Unexpected decoder directory")
    sub = f"sub-{part}"
    conditions = {"dataFile_ON": "medon", "dataFile_OFF": "medoff", "TestSet": "testset"}
    if p.stem in conditions:
        acq = conditions[p.stem]
        task = "L-DOPA medication state"
        run = ""
    elif re.fullmatch(r"dataFile_[0-9]+", p.stem) and rel.parts[1] in ("ON", "OFF"):
        acq = "med" + rel.parts[1].lower()
        task = "locomotor activity"
        run = "_run-" + str(int(p.stem.split("_")[-1]))
    else:
        raise SystemExit("Unexpected decoder condition")
    stem = f"{sub}_task-decoder_acq-{acq}{run}"
    if stem in stems:
        raise SystemExit("Duplicate recording name")
    stems.add(stem)
    raw = mne.io.read_raw_fif(p, preload=True)
    names = raw.ch_names; types = raw.get_channel_types()
    data = raw.get_data()  # SI units per channel type
    if names.count("TRIGGER") != 1 or types.count("stim") != 1 or types[names.index("TRIGGER")] != "stim" or raw.info["sfreq"] != 250:
        raise SystemExit("Unexpected stimulus channel or sampling rate")
    sig = [i for i, t in enumerate(types) if t != "stim"]
    trg = [i for i, t in enumerate(types) if t == "stim"]
    if sorted(names[i] for i in sig) != (["RIGHT"] if task.startswith("L-DOPA") else ["LEFT", "RIGHT"]):
        raise SystemExit("Unexpected decoder channel layout")
    amp = float(np.median(np.abs(data[sig]))) if sig else 0.0
    Xs = data[sig]
    unit = "n/a"
    cols = [Xs[k] for k in range(len(sig))] + [data[i] for i in trg]
    X = np.stack(cols, axis=1)
    chn = [names[i] for i in sig] + [names[i] for i in trg]
    cht = ["DBS"] * len(sig) + ["TRIG"] * len(trg)
    chu = [unit] * len(sig) + ["n/a"] * len(trg)
    fs = float(raw.info["sfreq"])
    D = os.path.join(OUT, sub, "ieeg")
    r = write_run(D, stem, X, fs, chn, chu, cht, {
        "Description": "Continuous decoder input with bipolar subthalamic LFP and a numeric trigger channel. LFP samples retain the source scale without an established physical unit.",
        "TaskName": "decoder",
        "TaskDescription": f"Decoder example for {task}. TRIGGER contains numeric markers. See README.md for conditions and the unlabeled test set.",
        "PowerLineFrequency": 50, "SoftwareFilters": "n/a", "HardwareFilters": "n/a",
        "iEEGReference": "Bipolar sensing with one contact pair per recorded hemisphere. Contact numbers are unspecified for these examples.",
        "iEEGPlacementScheme": "Deep brain stimulation leads in the subthalamic nucleus. Channel names indicate the recorded hemisphere.",
        "Manufacturer": "Medtronic", "ManufacturersModelName": "Percept",
    }, ch_extra=[{"description": f"Subthalamic local field potential, {n.lower()} hemisphere. See README.md for amplitude scaling.", "group": n, "reference": "bipolar"} for n in [names[i] for i in sig]] +
                [{"description": "Numeric decoder markers from the FIF stimulus channel.", "group": "n/a"} for _ in trg],
        comment="Converted from the decoder examples in Zenodo record 19371521.")
    ev = []
    if trg:
        t = data[trg[0]]
        ch = np.flatnonzero(np.diff(np.r_[0, t]) != 0)
        for k, i0 in enumerate(ch):
            i1 = ch[k + 1] if k + 1 < len(ch) else len(t)
            ev.append([round(i0 / fs, 6), round((i1 - i0) / fs, 6), "label", float(t[i0]), int(i0)])
    wtsv(os.path.join(D, stem + "_events.tsv"), ["onset", "duration", "trial_type", "value", "sample"], ev)
    r.update(amp=amp, unit=unit, n_events=len(ev), labels=sorted({e[3] for e in ev}))
    report["runs"].append(r); scans.setdefault(sub, []).append([f"ieeg/{stem}_ieeg.vhdr", "n/a"])
    print(stem, json.dumps({k: r[k] for k in ("n_samples", "duration_s", "roundtrip_ok", "amp", "unit", "n_events", "labels")}), flush=True)
for sub, rows in scans.items():
    wtsv(os.path.join(OUT, sub, f"{sub}_scans.tsv"), ["filename", "acq_time"], sorted(rows))
os.makedirs(os.path.join(OUT, "code"), exist_ok=True)
for fn in (__file__, "adbs_common.py", "bids_common.py"):
    shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.path.basename(fn)), os.path.join(OUT, "code", os.path.basename(fn)))
json.dump(report, open(os.path.join(OUT, "code", "conversion_report.json"), "w"), indent=1, default=str)
print(json.dumps({"runs": len(report["runs"]), "dups": report["duplicate_count"], "hours": sum(r["duration_s"] for r in report["runs"]) / 3600}, indent=1))
print("CONVERT_DONE")
