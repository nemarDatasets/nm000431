# Original release files added to sourcedata/ (2026-10)

Added in the sourcedata completion pass of 2026-10: 2011 files, 0.80 GB.

- ActivityDependentDBS_DATA_CODE.zip of Zenodo record 19371521, unpacked (the layout of the first upload): 2011 members added; 8 members were already here from the first upload and were not duplicated.
- Left out: ExtDataFig8_aDBS/DATA_P4/ (5 files: Medtronic Percept timeline exports whose file names carry a patient surname and full session dates and whose content holds full timestamps), the bundled Python virtual environment FIG6_Therapy/GAIT/venv/ and the zipped conda environment 2_CODE/DECODER/conda_env/ (38692 files, third-party packages), and __MACOSX/ / .DS_Store archiver entries (44993).

Changes for privacy:

- 2 file names with dates cleaned (YYYYMMDD / YYYY-MM-DD in paths -> day 01).
- 846 files edited at fixed length: MAT/FIG header 'Created on' day -> 01, date strings inside MAT/FIG elements and in text/code and EPS headers -> day 01, PDF metadata and Office document-property dates -> day 01 (Office files repacked); Excel date cells (the recording-day column jour_enregistrement of the gait label sheets) -> day 01, times of day kept. Numeric content unchanged.

Before upload every added file passed the campaign privacy gate (file names, text, MAT headers and strings, zip member names and text members: no day-of-month other than 01, no names or identifiers). Third-party code keeps its authors' copyright/version dates and e-mail addresses (reviewed: not participant data).
