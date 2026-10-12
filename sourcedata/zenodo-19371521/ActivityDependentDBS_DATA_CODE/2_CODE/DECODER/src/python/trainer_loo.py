from __future__ import print_function, division

"""
Leave-one-file-out training of classifiers

Kyuhwa Lee
Swiss Federal Institute of Technology (EPFL)

"""

import sys
import os

current_dir = os.path.dirname(__file__)
project_root = os.path.abspath(os.path.join(current_dir, ".."))

# Add it to Python path
sys.path.append(project_root)

import shutil 
import pycnbi.utils.q_common as qc
import pycnbi.utils.pycnbi_utils as pu
import pycnbi.decoder.features as features
from pycnbi.triggers.trigger_def import trigger_def
from pycnbi.decoder import trainer
from pycnbi import logger

if __name__ == '__main__':

    records = ['dataFile_OFF', 'dataFile_ON', 'TestSet']# name of the files to use for the leave one out training
    fif_tpl = '%s.fif'

    
    # load config file
    cfg_file = './config_trainer_gait.py' #relative path of the configuration file
    cfg = pu.load_config(cfg_file)
    cfg = trainer.check_config(cfg)
    cfg.tdef = trigger_def(cfg.TRIGGER_FILE)

    # define folder structure
    base_dir = cfg.DATA_PATH    
    temp_dir = '%s/temp' % base_dir
    holdout_dir = '%s/holdout' % temp_dir
    qc.make_dirs(holdout_dir)
    cfg.DATA_PATH = temp_dir
    
    # create temporary storage
    for rec in records:
        fif_file = fif_tpl % rec
        shutil.copy('%s/%s' % (base_dir, fif_file), temp_dir)
    
    for rec in records:
        # leave one file out
        fif_file = fif_tpl % rec
        shutil.move('%s/%s' % (temp_dir, fif_file), holdout_dir)
        
        # Extract features
        featdata = features.compute_features(cfg)
        
        # Train a decoder
        trainer.train_decoder(cfg, featdata)
        
        # save classifier and move back the file
        shutil.move('%s/classifier' % temp_dir, '%s/classifier-except%s' % (base_dir, rec))#%d
        shutil.move('%s/%s' % (holdout_dir, fif_file), temp_dir)
    
    # clean up
    shutil.rmtree(temp_dir)
    print('Finished.')

#training LOO for docode_online_loo.py