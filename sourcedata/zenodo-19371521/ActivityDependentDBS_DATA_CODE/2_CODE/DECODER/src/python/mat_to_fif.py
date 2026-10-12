from __future__ import print_function, division

"""
Add events for patient with PERCEPT.

Author: Kyuhwa Lee
"""

import mne
import numpy as np
import pycnbi.utils.q_common as qc
import mat73 as mat
import hdf5storage
#from scipy.io import loadmat

mne.set_log_level('ERROR')

if __name__ == '__main__':
    # setting
    mat_dir = "YOUR-DATA-FOLDER" # folder path with the .mat data, change according to your own path

    channel_names = ['LEFT', 'RIGHT']# name of the channels

    event_mapper = {}

    # start
    out_dir = r'%s/fif' % mat_dir
    event_file = mat_dir + '\StateVals.mat'# mat. file with the labels (stateVals)
    qc.make_dirs(out_dir)
    event_data = qc.loadmat(event_file)['stateVals']

    # run for each data file
    for trial in event_data:
        if trial == 'trials':
            continue
        mat_file = '%s/%s.mat' % (mat_dir, trial)
        data = qc.loadmat(mat_file)

        # get metadata
        sfreq = float(data['LFP']['Fs'])
        n_times = len(event_data[trial]['walk_stand'])# name of the sub-struct inside the stateVals struct file
        n_channels = data['LFP']['nChannels'] + 1
        fif_channels = ['TRIGGER'] + channel_names

        # write data channels (channels x times)
        signals = np.zeros([n_channels, n_times], dtype=np.float64)
        signals[0, :] = np.nan_to_num(event_data[trial]['walk_stand'], nan=0)#leg_extension,stance_swing
        signals[1:, :] = data['LFP']['data'].astype(np.float64).T#data

        # create RawArray
        ch_info = ['stim'] + ['eeg'] * (n_channels - 1)
        info = mne.create_info(fif_channels, sfreq, ch_info)
        raw = mne.io.RawArray(signals, info)

        # rewrite events to include consecutively changing events without first going to zero
        events = mne.find_events(raw, 'TRIGGER', consecutive=True)# event duration 1 sample
        for ev_from, ev_to in event_mapper.items():
            events[events[:, 2] == ev_from, 2] = ev_to
        raw._data[0] = 0
        raw.add_events(events, 'TRIGGER')

        # save fif
        fif_file = '%s/%s.fif' % (out_dir, trial)
        raw.save(fif_file, verbose=False, overwrite=True, fmt='double')
        print('fif data saved to', fif_file)
# mat to fif conversion