from __future__ import print_function, division

from config_trainer_gait import DATA_PATH, TRIGGER_FILE


"""
Decode using multiple classifiers in leave-one-file-out style.

Kyuhwa Lee
Swiss Federal Institute of Technology (EPFL)

"""

import sys
import os
current_dir = os.path.dirname(__file__)
project_root = os.path.abspath(os.path.join(current_dir, ".."))

play_script = os.path.join(current_dir, 'play_fif.py')
decode_script = os.path.join(current_dir, 'log_decode.py')

# Add it to Python path
sys.path.append(project_root)

import time
import numpy as np
import pycnbi.utils.q_common as qc
import pycnbi.utils.pycnbi_utils as pu
import multiprocessing as mp
import pycnbi.stream_player.stream_player as sp
from pycnbi.decoder.decoder import log_decoding
from pycnbi.decoder.decoder import sample_decoding, BCIDecoderDaemon, BCIDecoder, check_speed
from pycnbi import logger

def decode_online():
    model_path = '' # to complete with your own model path
    logname = '' # to complete with your own

    model_file = model_path + '/classifier-64bit.pkl'
    amp_name = 'StreamPlayer'
    amp_serial = None
    alpha_new = 0.2
    prob_smooth = False
    
    outdir = '%s/online' % qc.parse_path(model_file).dir
    qc.make_dirs(outdir)
    logfile = '%s/%s.pkl' % (outdir, logname)

    # run on background
    parallel = None # no process interleaving
    decoder = BCIDecoderDaemon(model_file, buffer_size=1.0, amp_name=amp_name, amp_serial=amp_serial, parallel=parallel, alpha_new=alpha_new, wait_init=False)

    # run on foreground
    #decoder = BCIDecoder(model_file, buffer_size=1.0, amp_name=amp_name, amp_serial=amp_serial)

    log_decoding(decoder, logfile, amp_name, amp_serial, pklfile=True, matfile=True, autostop=True, prob_smooth=prob_smooth)

def run_background(python_file, arg_string):
    logger.info_blue('%s started (PID %d)' % (python_file, os.getpid()))
    os.system('start "%s" /wait python %s %s' % (python_file, python_file, arg_string))
    logger.info_blue('%s finished (PID %d)' % (python_file, os.getpid()))

def play_and_decode(amp_name, fif_file, cls_file, trigger_file, log_name=None, chunk_size=32):
    """
    play fif file(s) and decode using pre-trained model(s) in batch
    
    chunk_size = 2 # PERCEPT
    chunk_size = 32 # 1+ KHz
    """
    for x in [amp_name, fif_file, cls_file, trigger_file, log_name, chunk_size]:
        print('>%s<'% x)
    alpha_new = False # valid only for printing on screenb; log file will always contain raw values
    prob_smooth = False
    chunk_size = int(chunk_size)

    # prepare
    outdir = '%s/online' % qc.parse_path(cls_file).dir
    qc.make_dirs(outdir)
    if log_name is None:
        log_name = 'record'
    log_file = '%s/%s' % (outdir, log_name)
    
    # run stream player as a child process
    arg_string = '%s %s %s %s' % (chunk_size, fif_file, amp_name, trigger_file)
    proc = mp.Process(target=run_background, args=('play_fif.py', arg_string))
    proc.start()

    # run decoder as a child process
    decoder = BCIDecoderDaemon(cls_file, buffer_size=1.0, amp_name=amp_name, amp_serial=None, parallel=None, alpha_new=alpha_new, wait_init=False)
    log_decoding(decoder, log_file, amp_name, amp_serial=None, pklfile=True, matfile=True, autostop=True, prob_smooth=prob_smooth)

    proc.join()
    proc.close()

def single_clf_multi_fif():
    max_process = 4 # high value may affect the decoding speed; half of max_cores is recommended #6
    if max_process % 2 == 1:
        raise ValueError('max_process must be an even number. we need 1 core for player and 1 core for decoder')
    chunk_size = 32
    test_nums = [11, 12]
    trigger_file = './../triggerdef_gait_states.ini'
    base_dir = '' # to complete with your own participant directory
    prob_smooth = False

    pool = mp.Pool(max_process)
    results = []
    for test_num in test_nums:
        amp_name = 'StreamPlayer%d' % test_num
        fif_file = r'%s\mixed\record%d_notch_50-100Hz.fif' % (base_dir, test_num)
        cls_file = r'%s\single\classifier\classifier-64bit.pkl' % base_dir
        outdir = '%s/online' % qc.parse_path(cls_file).dir
        qc.make_dirs(outdir)
        log_file = '%s/record%d.pkl' % (outdir, test_num)
        args_player = '%s %s %s %s' % (chunk_size, fif_file, amp_name, trigger_file)
        results.append(pool.apply_async(run_background, (play_script, args_player)))
        args_decoder = '%s %s %s' % (cls_file, amp_name, log_file)
        results.append(pool.apply_async(run_background, (decode_script, args_decoder)))
    for r in results:
        r.get()
    pool.close()
    pool.join()

def multi_clf_multi_fif():
    """
    Pseudo-online classifier
    """
    #chunk_size = 2 # PERCEPT
    #chunk_size = 32 # 1+ KHz

    chunk_size = 32
    base_dir = DATA_PATH
    fif_tpl = '%s/%s.fif'
    test_nums = ['TestSet'] # name of the file to use as a test

    # parallel running
    # it requires one process for streaming and one process for decoding
    # for CPU with 4 cores with hyperthreading, set this value to 4 or 6
    # high value may affect the decoding speed
    max_process = 4
    if max_process % 2 == 1:
        raise ValueError('max_process must be an even number. we need 1 core for player and 1 core for decoder')

    trigger_file = TRIGGER_FILE # file with the label legend, change according to the task

    prob_smooth = False
    outdir = '%s/online_probs' % base_dir#
    qc.make_dirs(outdir)

    pool = mp.Pool(max_process)
    results = []
    for test_num in test_nums:
        amp_name = 'StreamPlayer%s' % test_num#%d
        fif_file = fif_tpl % (base_dir, test_num)
        cls_file = r'%s\classifier-except%s\classifier-64bit.pkl' % (base_dir, test_num)#%d
        log_file = '%s/record%s.pkl' % (outdir, test_num)#d
        args_player = '%s %s %s %s' % (chunk_size, fif_file, amp_name, trigger_file)
        results.append(pool.apply_async(run_background, ('play_fif.py', args_player)))
        args_decoder = '%s %s %s' % (cls_file, amp_name, log_file)
        results.append(pool.apply_async(run_background, ('log_decode.py', args_decoder)))
    for r in results:
        r.get()
    pool.close()
    pool.join()

if __name__ == '__main__':
    #decode_online()
    #single_clf_multi_fif()
    multi_clf_multi_fif()
