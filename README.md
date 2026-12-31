[![DOI](https://img.shields.io/badge/DOI-10.82901%2Fnemar.nm000431-blue)](https://doi.org/10.82901/nemar.nm000431)

# Activity-dependent adaptive deep brain stimulation improves gait in Parkinson's disease

This BIDS iEEG derivative contains 7 continuous subthalamic local field potential recordings from 2 participants with Parkinson’s disease. The decoder examples cover 2 of the 4 participants enrolled in the feasibility trial (part 2). The upstream decoder README describes the input as processed data with aligned labels. The larger characterization cohort in part 1 is outside this subset. The signals were acquired and deposited at 250 Hz. The seven recordings total 7,504.716 seconds (2.0846 hours).

## Source

Scafa, de Seta and colleagues released the code and data on 1 April 2026 under CC BY 4.0 (CC-BY-4.0). The exact release is [Zenodo record 19371521](https://zenodo.org/records/19371521), DOI [10.5281/zenodo.19371521](https://doi.org/10.5281/zenodo.19371521). Please cite the dataset and the [Nature Medicine article](https://doi.org/10.1038/s41591-026-04432-4).

The conversion used the seven distinct FIF recordings in the decoder data directory of ActivityDependentDBS_DATA_CODE.zip. The Figure 5 analysis directory repeats four of those recordings. Each appears once here. This release excludes the source archive, native FIF copies, upstream analysis and decoder software, third-party libraries, figures, spreadsheets, documents and upstream derived analyses. These materials remain available through Zenodo. The current tree contains no sourcedata directory. Earlier commits retain additional source materials and an earlier participant table. The current participant table contains only a BIDS label and diagnosis. Age and sex were unavailable in the conversion.

## Recordings and labels

The task label `decoder` follows the upstream decoder documentation. Each BrainVision recording has a binary signal file, header and marker file, with recording metadata, a channel table and an event table. Each participant has a scan table and electrode and coordinate metadata. Contact coordinates are unavailable.

- The medication decoder has three medication-state recordings, each with 2 channels, a right STN channel and TRIGGER. The training recordings use `acq-medoff` and `acq-medon` for medication off and on. The unlabeled pseudo-online test recording uses `acq-testset` and has a header-only event table.
- The locomotor decoder has four locomotor-activity recordings, each with 3 channels, left and right STN channels and TRIGGER. The same medication labels distinguish the two conditions. Run numbers follow the source file numbers, 2 and 3 on medication and 7 and 8 off medication.

The BrainVision marker files contain only the start of each recording. The events.tsv tables contain 472 changes in TRIGGER across the seven recordings. The value column preserves the numeric level, including returns to zero. In the medication training examples, nonzero markers are 1 in the off file and 2 in the on file. The locomotor files contain nonzero codes 1, 3 and 7. The release supplies multiple trigger definitions, so the numeric markers are retained without assigning a unique behavioral interpretation. Durations measure time at a marker level.

## Acquisition and units

The article describes Medtronic Percept BrainSense Streaming with one bipolar contact pair per recorded hemisphere. The conversion stores samples as 32-bit floating point values. The source script mat_to_fif.py copies LFP numbers into MNE EEG channels, which carry a default volt label. The script gives no physical calibration for those numbers. The BrainVision headers and channel tables therefore use n/a for the unknown LFP unit and the unitless TRIGGER codes. No amplitude scaling was applied. Use the stored values for relative comparisons and avoid interpreting them as absolute voltages.

## Conversion and quality control

The four files in `code/` are the BIDS converter `convert_adbs.py`, its helpers `adbs_common.py` and `bids_common.py`, and `conversion_report.json`. The report lists sample counts, numerical conversion checks and the count of duplicate recordings. The converter reads the extracted Zenodo release. It checks the decoder inputs and counts duplicate copies in the Figure 5 analysis directory. It writes recording files, sidecars, event and scan tables, and a conversion report. Dataset and participant metadata and electrode tables are curated separately. The four files in `derivatives/neuralreport/` provide the HTML quality report, its JSON summary, dataset description and README for all seven recordings.

## Ethics

The decoder README identifies these examples as feasibility study data. Scafa and colleagues report the following in [Methods, Regulatory approval, part 2](https://pmc.ncbi.nlm.nih.gov/articles/PMC13472876/).

> The study was approved by the Swiss Ethics Committee (BASEC 2024-D0066, protocol number 10001378, approved on 21 November 2024) and the Swiss regulatory agency (SNCTP 000006185, protocol number 102731544, approved on 23 December 2024) and conducted in accordance with the Declaration of Helsinki.
