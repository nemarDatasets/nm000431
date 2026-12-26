# Activity-dependent adaptive deep brain stimulation improves gait in Parkinson's disease

This BIDS iEEG dataset contains 7 continuous subthalamic local field potential recordings from 2 participants with Parkinson’s disease. It covers the decoder examples from the study, a subset of the study cohort. The signals were acquired and deposited at 250 Hz. The seven recordings total 7,504.716 seconds (2.0846 hours).

## Source

Scafa, de Seta and colleagues released the code and data on 1 April 2026 under CC BY 4.0 (CC-BY-4.0). The exact release is [Zenodo record 19371521](https://zenodo.org/records/19371521), DOI [10.5281/zenodo.19371521](https://doi.org/10.5281/zenodo.19371521). Please cite the dataset and the [Nature Medicine article](https://doi.org/10.1038/s41591-026-04432-4).

The conversion used the seven distinct FIF recordings in the decoder data directory of ActivityDependentDBS_DATA_CODE.zip. Four additional FIF files in the Figure 5 analysis were byte duplicates and were counted once. This release excludes the source archive, native FIF copies, upstream analysis and decoder software, third-party libraries, figures, spreadsheets, documents and derived analyses. These materials remain available through Zenodo. There is no sourcedata directory in the current tree.

## Recordings and labels

The task label `decoder` follows the upstream decoder documentation. Each BrainVision recording has a binary signal file, header and marker file, with recording metadata, a channel table and an event table. Each participant has a scan table and electrode and coordinate metadata. Contact coordinates are unavailable.

- `sub-P3` has three medication-state recordings, each with 2 channels, a right STN channel and TRIGGER. The training recordings use `acq-medoff` and `acq-medon` for medication off and on. The unlabeled pseudo-online test recording uses `acq-testset` and has a header-only event table.
- `sub-P4` has four locomotor-activity recordings, each with 3 channels, left and right STN channels and TRIGGER. The same medication labels distinguish the two conditions. Run numbers follow the source file numbers, 2 and 3 on medication and 7 and 8 off medication.

Event rows mark changes in TRIGGER. The value column preserves the numeric level, including returns to zero. In the medication training examples, nonzero markers are 1 in the off file and 2 in the on file. The locomotor files contain nonzero codes 1, 3 and 7. The release supplies multiple trigger definitions, so the numeric markers are retained without assigning a unique behavioral interpretation. Durations measure time at a marker level.

## Acquisition and units

The article describes Medtronic Percept BrainSense Streaming with one bipolar contact pair per recorded hemisphere. The conversion stores samples as 32-bit floating point values. The BrainVision headers and channel tables use µV for DBS channels and n/a for TRIGGER. The FIF metadata labeled the signals in volts. The µV interpretation was inferred from the device and signal magnitudes, without rescaling the stored numbers. Absolute amplitudes should be interpreted cautiously.

## Conversion and quality control

`code/` contains three conversion scripts and the original conversion report. The report describes the initial conversion, including its original unit designation, before the header and sidecar updates recorded in CHANGES. The scripts document the conversion process and require the upstream files. The quality summary in `derivatives/neuralreport/` covers all seven recordings.

## Ethics

Scafa and colleagues, [Methods, Ethics](https://pmc.ncbi.nlm.nih.gov/articles/PMC13472876/), state:

> All experiments were approved by the Ethical Committee of the Canton de Vaud, Switzerland (ref PB_2017-00064). Informed consent was obtained before each recording.
