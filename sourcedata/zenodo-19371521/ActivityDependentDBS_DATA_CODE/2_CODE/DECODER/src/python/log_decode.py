"""
Helper for decode_online.py
"""

import sys
import os
current_dir = os.path.dirname(__file__)
project_root = os.path.abspath(os.path.join(current_dir, ".."))

# Add it to Python path
sys.path.append(project_root)

from pycnbi.decoder.decoder import log_decoding, BCIDecoderDaemon

if __name__ == '__main__':
    cls_file, amp_name, log_file = sys.argv[1:]
    decoder = BCIDecoderDaemon(cls_file, buffer_size=1.0, amp_name=amp_name, amp_serial=None, parallel=None, wait_init=False)
    log_decoding(decoder, log_file, amp_name, amp_serial=None, pklfile=True, matfile=True, autostop=True, prob_smooth=False)
