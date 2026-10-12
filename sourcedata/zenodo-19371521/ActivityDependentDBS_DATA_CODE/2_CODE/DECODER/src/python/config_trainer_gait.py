#-------------------------------------------
# Data
#-------------------------------------------
import os

ROOT_PATH = "YOUR-DATA-PATH" # INSERT YOUR OWN DATA PATH

DATA_PATH = ROOT_PATH + r'\Data\P4\OFF\fif' # data folder, to modify according to your own structure

# If Locomotor decoder GAIT = True, if L-DOPA classifier GAIT = False
GAIT = True

## Gait [0, 1.5], L-DOPA [0, 60]
EPOCH = [0, 1.5] if GAIT else [0, 60]

#-------------------------------------------
# Trigger
#-------------------------------------------

# file with the label legend, change according to the task (can also be SIT, STAND and WALK)
if GAIT:
    TRIGGER_FILE = ROOT_PATH + r'\src\Triggerdef\triggerdef_Rest_Walk.ini' # for 2 classes motor classification
else:
    TRIGGER_FILE = ROOT_PATH + r'\src\Triggerdef\triggerdef_STIM_MED.ini'

# States for classification : should match labels in TRIGGER_FILE
TRIGGER_DEF = ['REST', 'WALK']  if GAIT else ['STIM', 'MED']

LOAD_EVENTS = {'selected': 'False', 'False': None, 'True': 'C:'}

#-------------------------------------------
# Channels specification
#-------------------------------------------
# Select or Reject Channels
PICKED_CHANNELS = None#[]
EXCLUDED_CHANNELS = []#, 'RIGHT''LEFT'
REF_CHANNELS_OLD = []
REF_CHANNELS_NEW = []
REREFERENCE = {'selected': 'False', 'False': None, 'True': dict(new=[], old=[])}

#-------------------------------------------
# Filters
#-------------------------------------------
SP_FILTER = None
SP_CHANNELS = PICKED_CHANNELS
TP_FILTER = {'selected': 'False', 'False': None, 'True': [1, 40]}
NOTCH_FILTER = {'selected': 'False', 'False': None, 'True': [50]}

#-------------------------------------------
# Unit conversion
#-------------------------------------------
MULTIPLIER = 1

#-------------------------------------------
# PSD (feature set)
#-------------------------------------------

if GAIT:
    fmin = 10
    fmax = 100
    wlen = 1
    wstep = 1
else:
    fmin = 15
    fmax= 100
    wlen = 60
    wstep = 50

FEATURES = {'selected': 'PSD', 'PSD': dict(fmin=fmin, fmax=fmax, wlen=wlen, wstep=wstep, decim=1)}

EXPORT_GOOD_FEATURES = True
FEAT_TOPN = 20

#-------------------------------------------
# Feature types   #class_weight='balanced_subsample'
#-------------------------------------------
CLASSIFIER =    {'selected': 'RF', \
                'LGB': dict(n_estimators=1000, learning_rate=0.01, num_leaves=7, subsample=0.5, max_depth=5, seed=666), \
                'XGB': dict(n_estimators=1000, learning_rate=0.1, max_depth=3, seed=666), \
                'GB': dict(loss='deviance', n_estimators=1000, learning_rate=0.05, subsample=0.5, max_features='sqrt', max_depth=3, random_state=666), \
                'RF': dict(n_estimators=1000, max_features='auto', max_depth=5, oob_score=False, class_weight='balanced_subsample', random_state=666), \
                'rLDA': dict(reg_cov=0.3), \
                'LDA': dict()}

EXPORT_CLS = True

#-------------------------------------------
# Cross-Validation & testing
#-------------------------------------------
CV_PERFORM =   {'selected': 'StratifiedShuffleSplit', \
                'False': None, \
                'StratifiedShuffleSplit': dict(test_ratio=0.2, folds=8, seed=0, export_result=True), \
                'LeaveOneOut': dict(export_result=False)}

#-------------------------------------------
# Parallel processing
#-------------------------------------------
N_JOBS = None
