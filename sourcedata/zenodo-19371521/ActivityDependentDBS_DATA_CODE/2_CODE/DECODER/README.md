# Decoder for Locomotor Activity and L-DOPA Medication State

---

## File structure :
```
YOUR_ROOT_PATH/
├── README.md
├── src/                                                # decoder source code
│   ├── python/                                         # contains useful python scripts
│   ├── Triggerdef/                                     # contains .txt files of label legends
│   └── other folders and files...  
├── Visualization/
│   ├── Script_LDOPA_Selector_output_visualization.m    # MATLAB script to visualize L-DOPA classifier results
│   ├── Script_Motor_Activity_Decoder_visualization.m   # MATLAB script to visualize motor activity classifier results
│   └── Functions/                                      # useful functions for visualization
├── Data/                                               # example data folder
│   ├── P3/                                             # example participant for L-DOPA classification         
│   │   └── fif/                                        # contains .fif files (decoder input) and trained classifiers
│   │       ├── dataFile_*.fif                          # training data
│   │       ├── classifier/                             # output of the cross-validation
│   │       ├── classifier-except*/                     # output of the Leave-One-Out training
│   │       ├── online_probs/                           # output of Pseudo-Online Decoding
│   │       └── Test/                                   # folder containing test data for Pseudo-Online Decoding
│   │           └── TestSet.fif                      
│   └── P4/                                             # example participant for locomotor classification  
│       ├── ON/                                         # Data for MED-ON therapy-specific decoding of motor activity
│       │   └── fif/
│       │       ├── dataFile_*.fif                      # decoder training files
│       │       └── classifier_*/                       # output of the cross-validation 
│       └── OFF/                                        # Data for MED-OFF therapy-specific decoding of motor activity
│            └── fif/
│               ├── dataFile_*.fif                      
│               └── classifier_*/                       
└── conda_env/
    └── NeuroPDdecoder.zip                              # compressed conda environment to clone in order to use the decoder
```

## Instructions : 

### Python Environment Set-Up:

A python environment with pre-installed libraries and dependencies is necessary to run the decoder. To do this, we provide 
a complete and compressed conda environment in `conda_env/`.

⚠️ `conda_env/NeuroPDdecoder` is a large folder, therefore we provide a compressed file. Make sure to extract the files to use the environment.

⚠️ As this code requires old library versions, we strongly recommend **cloning the environment by copying the complete 
`NeuroPDdecoder` folder and pasting it in your local anaconda environments folder** (usually located in 
`XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX` in Windows. You should then have a `XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX` directory).


### Generation of Input Data:

The script `src/python/mat_to_fif.py` converts processed data from `.mat` format to `.fif` format and generates in the 
participant's data folder the following structure:
```
fif/
├── dataFile_X1.fif
│...
└── dataFile_XN.fif
```
where `dataFile_*` is a LFP recording with its aligned labels.

The script takes as input `stateVals.mat` (example in `data_mat` folder) structured as follows:
- stateVals (struct) with N fields:
  - dataFile_X1 (struct)
  - dataFile_X2 (struct)

    …
  - dataFile_XN (struct)

These structures (struct) contain the vector `walk_stand` of the same length as the corresponding LFP file, containing the label for 
each time point of the LFP recording.

In the same folder as `stateVals.mat`, there needs to be `.mat` files **named exactly** as the fields of `stateVals.mat`: 
- `dataFile_X1.mat`

    …
- `dataFile_XN.mat`

These `.mat` files contain the corresponding LFP data aligned to the labels in `stateVals.mat`

### Example Data

As an example of decoder performance, you can use data of our feasibility clinical study on activity-dependent aDBS:
- P3 to run the classifier for L-DOPA medication state 
- P4 to run the decoder for Locomotor activity

### Decoder Parameters Configuration:

The script `src/python/config_trainer_gait.py` is the configuration file where all parameters of the decoder can be set 
and modified. 
In particular:

- `ROOT_PATH` your root path containing the folders `src`, `Data` and `Visualization`
- `DATA_PATH` the path (absolute or relative) of the folder containing the `.fif` files, serving as input for the decoder
- `GAIT` Flag variable that equals `True` for decoding locomotor activity; equals `False` for L-DOPA classifier
- `EPOCH` the epoch length, in seconds, for state definition 
  - `[0, 1.5]`, for decoding locomotor activity 
  - `[0, 60]`,  for medication state classification
- `TRIGGER_FILE` the path (absolute or relative) of the file containing the labels legend (contained in `src/Triggerdef/`)
- `TRIGGER_DEF` the states used for classification: they need to match with the states defined in `TRIGGER_FILE`
- `EXCLUDED_CHANNELS` exclude channels 
  - `['LEFT']` for decoding only using right-hemisphere
  - `['RIGHT']` for decoding only using left-hemisphere
  - `[]` for decoding using both hemispheres 
- `FEATURES` the dictionary defining the features of the dataset (PSD of the LFP), with:
  - `fmin` the minimum frequency of interest (Hz)
    - 10 Hz for locomotor activity 
      - ⚠️ with activity-dependent aDBS change to 7Hz, (15 Hz if there is cardiac artefact)
    - 15 Hz for medication state
  - `fmax` the maximum frequency of interest (Hz)
    - 100 Hz for both locomotor activity and medication state
      - ⚠️ with activity-dependent aDBS change to 70 Hz for locomotor activity
  - `wlen` length of the window for feature calculation (⚠️ seconds)
    - 1 second for locomotor activity 
    - 60 seconds for medication state
  - `wstep` step of the sliding window (⚠️ number of samples)
- `CLASSIFIER` the dictionary defining all decoders that can be used, the `selected` key specifies the decoder to be used. Default: `RF` the random forest
- `CV_PERFORM` the cross-validation parameters: in particular a dictionary in key `StratifiedShuffleSplit` containing:
  - `test_ratio` the ratio of samples to be used as test data in each fold
  - `folds` the number of folds to compute Cross-Validation


### Cross-Validation (CV) and Feature contribution

Run in a command prompt in the `src` directory and with the `NeuroPDdecoder` environment activated the following command:
```
.\trainer_gait.cmd
```
This will generate the following structure in `Data/fif/`:

```
classifier/
├── classifier-64bit.pkl
├── cv_result.txt
└── good_features.txt
```
- `classifier-64bit.pkl` contains the trained model in pickle format
- `cv_result.txt` contains the details of the decoder inputs and cross-validation performance, including the confusion matrix
- `good_features.txt` contains the ranking of the best contributing features (frequencies)

⚠️ When performing CV on each hemisphere individually, it is highly recommended to rename the `classifier` folder with 
`classifier_L` and `classifier_R`for Left and Right hemispheres respectively. The expected file structure in `Data/`, 
for therapy-specific locomotor decoder is the following:

```
P*/                               
 ├── ON/                                         
 │   └── fif/
 │       ├── dataFile_*.fif                      
 │       ├── classifier_L/
 │       │   ├── classifier-64bit.pkl
 │       │   ├── cv_result.txt
 │       │   └── good_features.txt
 │       └── classifier_R/
 │           ├── classifier-64bit.pkl
 │           ├── cv_result.txt
 │           └── good_features.txt
 └── OFF/                                        
      └── fif/
         ├── dataFile_*.fif                      
         ├── classifier_L/
         │   ├── classifier-64bit.pkl
         │   ├── cv_result.txt
         │   └── good_features.txt
         └── classifier_R/
             ├── classifier-64bit.pkl
             ├── cv_result.txt
             └── good_features.txt
```

### Leave-One-Out Training and Pseudo-Online Prediction:

The script `src/python/trainer_loo.py` performs Leave-One-Out (LOO) training using all specified files:
⚠️ Manually copy `TestSet.fif` located in `Data/fif/Test/` and paste in `Data/fif/` to include it in LOO-training

It will create in `/fif/` the folders `classifier-except*` for every trained decoder leaving one file out.
The configuration parameters specified in `src/python/config_trainer_gait.py` are used. In each generated folder, 
a `good_features.txt` file containing the ranking of best contributing features is generated.

**Note:** The folder `classifier-exceptTestSet` is the one of interest for the pseudo-Online decoding on `TestSet.fif` and that will be processed during the pseudo-online computation with the same model as `Data/P*/fif/classifier/classifier-64bit.pkl`.

The script `src/python/decode_online_loo.py`, and its function `multi_clf_multi_fif()` perform Pseudo-Online Prediction.

⚠️ Run `decode_online_loo.py` from `src/python` directory


### Plotting results

- Run the MATLAB script `Visualization/Script_LDOPA_Selector_output_visualization.m` to visualize L-DOPA classifier performance.
- Run the MATLAB script `Visualization/Script_Motor_Activity decoder_visualization.m` to visualize Locomotor activity decoder performance.

⚠️ Make sure to manually change your base directory and subject index in the script