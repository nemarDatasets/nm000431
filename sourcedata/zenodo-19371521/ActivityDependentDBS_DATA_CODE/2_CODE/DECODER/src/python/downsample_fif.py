from __future__ import print_function, division

"""
Apply notch filter, resample, rename channels
​
Kyuhwa Lee
Swiss Federal Institute of Technology (EPFL)
​
"""

FIF_DIR = 'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'
#SFREQ_TARGET = None # None to skip resampling
SFREQ_TARGET = 2048 # None to skip resampling
NOTCH_BANDS = [50, 100] # None to skip notching
#NOTCH_BANDS = [50, 100] # None to skip notching
#CHANNEL_RENAME = {'LA':'L1', 'LB':'L2', 'LC':'L3', 'RA':'R1', 'RB':'R2', 'RC':'R3'}
CHANNEL_RENAME = None

import pycnbi.utils.pycnbi_utils as pu
import pycnbi.utils.q_common as qc
import matplotlib.pyplot as plt

if __name__ == '__main__':
    out_dir = FIF_DIR + '/2kHz'
    qc.make_dirs(out_dir)
    notch_range = [min(NOTCH_BANDS), max(NOTCH_BANDS)]
    for fif_file in qc.get_file_list(FIF_DIR):
        pp = qc.parse_path(fif_file)
        if pp.ext != 'fif':
            continue
        print('Processing %s' % fif_file)
        raw, events = pu.load_raw(fif_file)
        if NOTCH_BANDS:
            pu.preprocess(raw, notch=NOTCH_BANDS)
        if SFREQ_TARGET:
            raw.resample(SFREQ_TARGET)
        if CHANNEL_RENAME is not None and list(CHANNEL_RENAME.keys())[0] in raw.ch_names:
            raw.rename_channels(CHANNEL_RENAME)
        raw.save(out_dir + '/%s.fif' % (pp.name))#, notch_range[0], notch_range[1]