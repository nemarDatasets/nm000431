from __future__ import print_function, division

"""
Split fif files to each trial's portions

Kyuhwa Lee
Swiss Federal Institute of Technology (EPFL)

"""

import sys
import os
current_dir = os.path.dirname(__file__)
project_root = os.path.abspath(os.path.join(current_dir, ".."))

# Add it to Python path
sys.path.append(project_root)

import pycnbi.utils.q_common as qc
import pycnbi.utils.pycnbi_utils as pu
import pycnbi.stream_player.stream_player as sp

if __name__ == '__main__':
    chunk_size = int(sys.argv[1])
    fif_file = sys.argv[2]
    amp_name = sys.argv[3]
    trigger_file = sys.argv[4]
    try:
        sp.stream_player(amp_name, fif_file, chunk_size, auto_restart=False, wait_start=True, trigger_file=trigger_file)
    except Exception as e:
        print(e)
        input()
