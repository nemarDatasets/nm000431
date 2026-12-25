# Activity-dependent adaptive deep brain stimulation improves gait in Parkinson's disease

The original source files (sourcedata/) are not part of this NEMAR copy: they were removed on 2026-12-25. Statements below about sourcedata/ describe earlier versions.

Continuous subthalamic nucleus (STN) local field potentials from two people with Parkinson's disease implanted with a
sensing deep brain stimulation system, from the code-and-data release of "Activity-dependent adaptive deep brain stimulation
improves gait in Parkinson's disease" (Nature Medicine 2026). These are the example data shipped with the authors' decoder
(release 2_CODE/DECODER/README.md): P3 = example participant for L-DOPA (medication-state) classification; P4 = example
participant for locomotor-activity classification, MED-ON and MED-OFF recordings.


## Citation and contact

Stefano Scafa, Valeria de Seta, Ruijia Wang, Paula Sánchez López, Andrea Sánchez López, Camille Varescon, Icare Sakr, Nadia Bérard, Lea Bole-Feysot, Céline Deschenaux, Ian Enderli, Yohann Thenaisie, Morgane Burri, Frédéric Merlos, Vanessa Fleury, Ettore Accolla, Benoit Wicki, Andria Tziakouri, Cécile Hübsch, Mayte Castro Jiménez, Julien F. Bally, Alessandro Puiatti, Kyuhwa Lee, Henri Lorach, Antoine Collomb-Clerc, Jocelyne Bloch, Eduardo M. Moraud. "Subthalamic LFP from a sensing DBS device: decoder example recordings (Scafa, de Seta et al., 2026)". https://zenodo.org/records/19371521. This deposit is a signal-identical BIDS conversion of that release.

## Source
- Zenodo: Stefano Scafa, Valeria de Seta, Ruijia Wang, Paula Sánchez López et al. doi:10.5281/zenodo.19371521 (2026-04-01). License CC-BY-4.0.
- The single release zip (1.7 GB, md5 verified) is mostly analysis code, a packed conda environment and processed results
  (PSDs per state, decoder outputs, gait metrics). Only the continuous recordings (.fif) are converted here; the .fif files,
  the label legends (Triggerdef) and the decoder README are in `sourcedata/zenodo-19371521/` with their release paths.
  In addition to the continuous `.fif` recordings, `sourcedata/zenodo-19371521/` retains the full `1,964`-file upstream Zenodo 19371521 `ActivityDependentDBS_DATA_CODE/` tree (`1_DATA_and_SCRIPTS/`, `2_CODE/`, `README.rtf`, and `_repository_metadata/manifest.tsv`, excluding only the 60 IDE/bytecode debris files removed in v1.0.3). All upstream Zenodo files are released under `CC-BY-4.0` (bundled third-party libraries such as `gramm` and `jsonlab` retain their original open-source licenses/headers in `sourcedata/`); retained figures and documents contain only group/example decoder plots and documentation with no participant names, dates, or direct identifiers.
- Duplicates removed: 4 .fif files under 1_DATA_and_SCRIPTS/FIG5_Therapy_implementation are byte-identical to the decoder copies.

## Contents
- 7 recordings across 2 participants (`sub-P3`: 3 recordings with 2 channels each; `sub-P4`: 4 recordings with 3 channels each), 2.08 h total at 250 Hz (250.0 Hz). Channels LEFT / RIGHT = STN LFP per hemisphere (type DBS), TRIGGER = label
  channel (TRIG). Values unchanged from the .fif; the .fif marks them as volts but their magnitude (median |x| about 3-8)
  indicates another unit (likely µV), so `units` = n/a.
- `acq-medoff` / `acq-medon` (P3, P4) from the release file/folder names; `acq-testset` = P3 test recording for the pseudo-online decoding
  (no labels). P4 `run-N` = the release file number.
- `events.tsv`: constant segments of the TRIGGER channel with their value.

## Localisation
STN, left/right from the channel names. No coordinates or contact pairs are released.

## Privacy
The .fif files have no measurement date and no subject info (checked with MNE); participant codes P3/P4 only.

## Ethics

Human recordings (Parkinson's disease, STN DBS). Ethics approval (verbatim from Scafa, de Seta et al. Nature Medicine 2026 doi:10.1038/s41591-026-04432-4, Ethics section): "All experiments were approved by the Ethical Committee of the Canton de Vaud, Switzerland (ref PB_2017-00064). Informed consent was obtained before each recording."

## Reading channels with units n/a in MNE-Python (added 17 Oct 2026)

Channels whose unit is `n/a` (in channels.tsv and in the BrainVision headers) hold the source values unchanged; their physical unit is not stated by the source (see above). `mne_bids.read_raw_bids` / `mne.io.read_raw_brainvision` read them with scale 1, so MNE reports the stored numbers as volts (a value of 20 appears as 20 V, i.e. 2e7 µV). Treat these numbers as source units, not volts. Measured on 17 Oct 2026 (1 Hz high-pass): DBS robust SD 3.7-15.5 units (likely µV, not confirmed by the source).

## Units (updated 18 Oct 2026)

DBS channels of 7 recordings now say µV in channels.tsv and in the BrainVision headers. Before, the unit was `n/a`, which MNE reads as volts (values 10^6 too large). Evidence: the article (Nat Med 2026, PMC13472876) records with a Medtronic Percept neurostimulator in BrainSense Streaming mode (250 Hz), whose time-domain exports are in µV; the release's `mat_to_fif.py` writes the values unscaled; robust SD 3.7-15.5 µV. TRIGGER stays n/a. Confidence: medium. Sample values (.eeg) are unchanged.

## Identifier-screen notes (added 2026-11-26)

- Editor and interpreter debris of the code release (`__pycache__/` and `*.pyc` files, `.idea/` project folders; 60 files under `sourcedata/zenodo-19371521/`) was removed from this copy; it held no data and is not needed to run the code.
- NEMAR's identifier screen reports 2 `json-identifier-key` findings in third-party software bundled with the code release; neither concerns a participant: `.../src/gramm-master/paper/codemeta.json` `author[0].email` is the public contact of the author of the open-source gramm plotting toolbox, and `.../src/pycnbi/shimmer/resources/jsonlab/jsonlab/examples/example1.json` `address` is the fictitious "John Smith, 21 2nd Street, New York" sample record shipped with the jsonlab library. Both files are kept unchanged.

## Licence and ethics status (2026-12-02)

- Licence recorded for this deposit: CC-BY-4.0, matching Zenodo record 19371521 (https://doi.org/10.5281/zenodo.19371521, license `CC-BY-4.0`).
- Ethics approvals recorded in dataset_description.json: All experiments were approved by the Ethical Committee of the Canton de Vaud, Switzerland (ref PB_2017-00064). Informed consent was obtained before each recording..

## At a glance

- 2 participant(s); task(s): decoder (signal-identical BIDS-iEEG conversion; details in Source and Contents above).

## Directory layout

- Root files: `dataset_description.json`, `README.md`, `CHANGES`, `LICENSE`, `participants.tsv`, `participants.json`, `space-Other_electrodes.json`, `task-decoder_events.json`.
- `sub-P3/ieeg/` and `sub-P4/ieeg/`: 7 BrainVision iEEG recordings (`*_task-decoder_*_ieeg.eeg/.vhdr/.vmrk`, 2 channels per recording for `sub-P3`, 3 channels per recording for `sub-P4`, sampled at 250 Hz) with matching `*_ieeg.json`, `*_channels.tsv`, `*_events.tsv`, `*_space-Other_electrodes.tsv`, and `*_space-Other_coordsystem.json`.
- `sourcedata/zenodo-19371521/`: 1964 preserved upstream source files from Zenodo record 19371521 (`ActivityDependentDBS_DATA_CODE/` and `_repository_metadata/manifest.tsv`).
- `code/`: BIDS conversion scripts (`convert_adbs.py`, `adbs_common.py`, `bids_common.py`) and `conversion_report.json`.
- `derivatives/neuralreport/`: 4-file NeuralReport quality-control summary (`report.html`, `summary.json`, `dataset_description.json`, `README.md`).
