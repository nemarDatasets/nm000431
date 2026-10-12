from __future__ import print_function, division

"""
Add events for patient with PERCEPT.

Author: Kyuhwa Lee
"""

import mne
import numpy as np
import pycnbi.utils.q_common as qc
mne.set_log_level('ERROR')

if __name__ == '__main__':
    # setting
    mat_dir = r'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'
    channel_names = ['LeftAD_bad', 'RightAC']
    
    # start
    out_dir = r'%s/fif' % mat_dir
    event_file = mat_dir + '/PD19_gaitStateVals.mat'
    qc.make_dirs(out_dir)
    event_data = qc.loadmat(event_file)['PD19_stateVals']
    
    # run for each data file
    for trial in event_data:
        if trial == 'trials':
            continue
        mat_file = '%s/%s.mat' % (mat_dir, trial)
        data = qc.loadmat(mat_file)        
        
        # get metadata
        sfreq = float(data['LFP']['Fs'])
        n_times = len(event_data[trial]['stateVector'])
        n_channels = data['LFP']['nChannels'] + 1
        fif_channels = ['TRIGGER'] + channel_names
        
        # write data channels (channels x times)
        signals = np.zeros([n_channels, n_times], dtype=np.float64)
        signals[0, :] = np.nan_to_num(event_data[trial]['stateVector'], nan=0)
        signals[1:, :] = data['LFP']['data'].astype(np.float64).T
    
        # create RawArray and save into fif
        ch_info = ['stim'] + ['eeg'] * (n_channels-1)
        info = mne.create_info(fif_channels, sfreq, ch_info)
        raw = mne.io.RawArray(signals, info)
        fif_file = '%s/%s.fif' % (out_dir, trial)
        raw.save(fif_file, verbose=False, overwrite=True, fmt='double')
        print('fif data saved to', fif_file)
