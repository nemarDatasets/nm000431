import pandas as pd
import numpy as np
import os
import glob
from pathlib import Path
from sklearn.decomposition import PCA
import joblib
import matplotlib.pyplot as plt
import matplotlib.colors as mcolors 
from itertools import combinations
from sklearn.preprocessing import StandardScaler
import seaborn as sns
import matplotlib.cm as cm
import sys
import itertools
from matplotlib.colors import LinearSegmentedColormap
from scipy.stats import rankdata, zscore, sem, wilcoxon
from scipy.spatial import distance
from scipy.signal import resample
from statsmodels.formula.api import ols
import statsmodels.api as sm
import json
import pickle
from collections import defaultdict
from feature_engine.selection import MRMR
from utils import get_user_input
import warnings
warnings.filterwarnings("ignore")


def import_data(PATIENT_NUM, num_dims = 8):
    '''
    Function used to load all the paths required and import the data from the arguments 
    '''

    print_pc_plots = True
    print_composant_plots = True
    phase = 'strike'

    PATIENT = f'P{PATIENT_NUM}'

    script_dir = Path(__file__).resolve().parent
    MAIN_PATH_DATA = script_dir / "_Data" 
    MAIN_PATH_TO_PATIENT_FOLDER = script_dir / "_Data" / PATIENT

    with open(script_dir / "_Data" / "config.json" ) as f:
        config = json.load(f)

    sessions = config[PATIENT]["sessions"]
    sessions_features = config[PATIENT]["sessions_features"]

    sessions_selection = True
    session_annot = '__sessions_' + '_'.join(str(num) for num in sessions)

    dimension_pairs = list(itertools.combinations(range(num_dims), 2))

    #Ensure path exists in the server (and create it otherwise)
    newpath = f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}'
    if not os.path.exists(newpath):
        os.makedirs(newpath)

    #Import gait cycle data from the paths
    right_cycles, left_cycles, INDEX, cycles_labels, specific_values = load_data_patient(PATIENT, MAIN_PATH_TO_PATIENT_FOLDER, phase)
    global_features_array_healthy, right_cycles_healthy, left_cycles_healthy, INDEX_healthy, cycles_labels_healthy = load_data_healthy(MAIN_PATH_DATA, phase)

    return (PATIENT, MAIN_PATH_DATA, MAIN_PATH_TO_PATIENT_FOLDER, print_pc_plots, print_composant_plots,
    session_annot, right_cycles, left_cycles, INDEX, cycles_labels, specific_values, global_features_array_healthy, right_cycles_healthy, left_cycles_healthy, 
    INDEX_healthy, cycles_labels_healthy, sessions_selection, sessions, sessions_features, dimension_pairs, phase, config)

def load_data_patient(patient, path_to_patient_folder, phase):
    '''
    Loads gait data and labels for a patient from specified files.

    - param patient:                Patient identifier string.
    - path_to_patient_folder:       Folder with the patient data
    - phase:                        Either 'strike' or 'off' to consider the initial event for the gait cycle
    
    :return:             Loaded feature arrays, labels, index info, and flags.
    '''
    
    right_cycles = []
    left_cycles = []
    INDEX = []

    # Load label arrays
    cycles_labels = np.loadtxt(f'{path_to_patient_folder}/PARAMS/cycles_labels_vfinal.txt', dtype=str)
    cycles_labels = np.append(cycles_labels, 'IDX')

    current_directory = os.path.join(f'{path_to_patient_folder}', 'PARAMS')

    for side, array, pattern, splitting in [('left', left_cycles, f'left_gait_params_{phase}_*_vf2_{patient}.txt', f'left_gait_params_{phase}_'),
        ('right', right_cycles, f'right_gait_params_{phase}_*_vf2_{patient}.txt', f'right_gait_params_{phase}_')]:

        # Find matching files and sort by numeric session ID
        matching_files = glob.glob(os.path.join(current_directory, pattern))
        matching_files.sort(key=lambda x: int(os.path.basename(x).split(splitting)[-1].split('_')[0]))
        
        for file_path in matching_files:
            # Load cycle data from text file
            array.append(np.loadtxt(file_path))
            # Save index identifiers from right side filenames
            if splitting == f'right_gait_params_{phase}_':
                INDEX.append(file_path[67:-14])

    # Load specific label values and check for outlier sessions
    with open(f'{path_to_patient_folder}/specific_values_{patient}.json', 'r') as f:
        specific_values = json.load(f)
        return right_cycles, left_cycles, INDEX, cycles_labels, specific_values

def load_data_healthy(path_to_homegait, phase):
    '''
    Loads gait data and labels for multiple healthy subjects from specified files.

    :return: Lists of global features, right/left cycle data, index info, and labels.
    '''

    global_features_array = []
    right_cycles = []
    left_cycles = []
    INDEX = []

    # Load label files for the first healthy subject (labels assumed consistent)
    cycles_labels = np.loadtxt(f'{path_to_homegait}/Healthy/Healthy1/PARAMS/cycles_labels_vfinal.txt', dtype=str)
    cycles_labels = np.append(cycles_labels, 'IDX')

    base_directory = f'{path_to_homegait}'
    
    # Loop through healthy subjects 1 to 6
    for i in range(1, 7):
        current_directory_temp = os.path.join(base_directory, f'Healthy/Healthy{i}/PARAMS')

        # Define data sources: global features (pickle), left & right cycles (text files)
        for side, array, pattern, splitting in [
            ('global', global_features_array, 'global*vf2_patient_Healthy*.pkl', 'global_parameters'),
            ('left', left_cycles, f'left_gait_params_{phase}_*_vf2_Healthy*.txt', f'left_gait_params_{phase}_'),
            ('right', right_cycles, f'right_gait_params_{phase}_*_vf2_Healthy*.txt', f'right_gait_params_{phase}_')
        ]:
            matching_files = glob.glob(os.path.join(current_directory_temp, pattern))

            # Sort files by numeric session ID extracted from filename
            matching_files.sort(key=lambda x: int(os.path.basename(x).split(splitting)[-1].split('_')[0]))

            for file_path in matching_files:
                if side == 'global':
                    # Load global features from pickle file
                    with open(file_path, 'rb') as file:
                        array.append(pickle.load(file))
                else:
                    # Load cycle data from text file
                    array.append(np.loadtxt(file_path))
                    # Save IDX identifiers from right side filenames
                    if splitting == f'right_gait_params_{phase}_':
                        INDEX.append(file_path[84:-17])

    return global_features_array, right_cycles, left_cycles, INDEX, cycles_labels

def load_adapgait_labels(labels):
    '''
    Add additional labels to data coming from an Excel file or transform them into a useful format specific to the ADAPGAIT project
    '''
    if not pd.api.types.is_datetime64_any_dtype(labels['jour_enregistrement']):
        labels['jour_enregistrement'] = pd.to_datetime(labels['jour_enregistrement'])

    labels['heure_enregistrement'] = labels['jour_enregistrement'] + pd.to_timedelta(labels['heure_enregistrement'].astype(str))
    labels['half_day'] = labels['heure_enregistrement'].apply(lambda x: 'morning' if x.hour < 13 else 'afternoon')

    columns_to_combine = ['programm_DBS', 'half_day']
    labels['half_day_DBS'] = labels.apply(lambda row: combine_labels(row, columns_to_combine), axis=1)    
    return labels

def combine_labels(row, columns):
    '''Combine values from specified columns in a row into a single underscore-separated string.'''
    return '_'.join(str(row[col]) for col in columns)

def make_df(cycles_labels, right_cycles, left_cycles):
    '''
    Create pandas DataFrames for left, right, and combined gait cycles data with appropriate column naming and indexing for cycles.

    Parameters:
    - cycles_labels: list or array of feature names (strings)
    - right_cycles: list of numpy arrays, each array is a right-side cycle segment
    - left_cycles: list of numpy arrays, each array is a left-side cycle segment

    Returns:
    - left_df: DataFrame with left cycle data and columns labeled with '_L'
    - right_df: DataFrame with right cycle data and columns labeled with '_R'
    - all_df: DataFrame combining both sides with left-side column labels
    - number_left_cycles: total number of left cycles (rows in left_df)
    '''
    # Create column names for left side, append '_L' except for 'walk_dir' and 'IDX'
    columns_L = [s if s in ("walk_dir", "IDX") else s + "_L" for s in cycles_labels]
    # Create column names for right side, append '_R' except for 'walk_dir' and 'IDX'
    columns_R = [s if s in ("walk_dir", "IDX") else s + "_R" for s in cycles_labels]
    
    # Combine left and right column names, but exclude last two (to avoid duplicates)
    columns_ALL = columns_L + columns_R
    columns_ALL = columns_ALL[:-2]

    # For each array in right_cycles and left_cycles, add an index column identifying the cycle number
    for array in [right_cycles, left_cycles]:
        for i in range(len(array)):
            # array[i] corresponds to rec i. Its shape will be [n_cycles, n_features]. We will add an extra feature with the index of the session for all the gait cycles, making new shape be [n_cycles, n_features+1]    
            if array[i].ndim == 2:
                #If the array is 2D -> the array has shape [n_cycles, n_features]
                idx_column = np.full((array[i].shape[0], 1), (i+1))

                #Add column indicating whether the cycle corresponds to the first or the second half
                if 'half' in cycles_labels:
                    n_cycles = array[i].shape[0] 
                    half = n_cycles // 2
                    half_column = np.concatenate([ np.ones(half), np.full(n_cycles - half, 2) ]).reshape(-1, 1)
                    array[i] = np.hstack((array[i], idx_column, half_column))
                else:
                    array[i] = np.hstack((array[i], idx_column))
            else:
                half_value = 1 #There is just one cycle --> make it be the first half
                if 'half' in cycles_labels:
                    array[i] = np.append(array[i], [i+1, half_value]).reshape(1, -1)
                else:
                    array[i] = np.append(array[i], i+1).reshape(1, -1)

    # Concatenate all left cycle arrays vertically (stack rows). By concatenating, we put together all the rows for all the sessions
    all_left_cycles = np.concatenate(left_cycles, axis=0)
    print("Shape of left_cycles array:", all_left_cycles.shape)

    # Concatenate all right cycle arrays vertically
    all_right_cycles = np.concatenate(right_cycles, axis=0)
    print("Shape of right_cycles array:", all_right_cycles.shape)

    # Vertically stack left and right concatenated arrays to combine both sides
    all_cycles = np.vstack((all_left_cycles, all_right_cycles))
    print("Shape of combined cycles array:", all_cycles.shape)

    # Create pandas DataFrames with appropriate column names for left, right, and combined cycles
    left_df = pd.DataFrame(all_left_cycles, columns=columns_L)
    right_df = pd.DataFrame(all_right_cycles, columns=columns_R)

    # Use left-side column names for the combined DataFrame
    all_df = pd.DataFrame(all_cycles, columns=columns_L)
    all_df.columns = all_df.columns.astype(str)

    # Ensure all DataFrame columns are strings (again, for safety)
    for array in [left_df, right_df, all_df]:
        array.columns = [str(col) for col in array.columns]

    # Number of rows in left cycles DataFrame (total left cycles)
    number_left_cycles = all_left_cycles.shape[0]

    return left_df, right_df, all_df, number_left_cycles

def remove_undesired_features(left_df, right_df, all_df, left_df_healthy, right_df_healthy, all_df_healthy, strings_to_remove):
    '''
    Function used to filter the dataframes, removing the features that are not needed/relevant for the PCA analysis according to a manual input
    '''
    print(f'Removing the columns containing : {strings_to_remove}')

    for element in strings_to_remove:
        left_df = left_df.loc[:, ~left_df.columns.str.contains(element)]
        right_df = right_df.loc[:, ~right_df.columns.str.contains(element)]
        all_df = all_df.loc[:, ~all_df.columns.str.contains(element)]
        left_df_healthy = left_df_healthy.loc[:, ~left_df_healthy.columns.str.contains(element)]
        right_df_healthy = right_df_healthy.loc[:, ~right_df_healthy.columns.str.contains(element)]
        all_df_healthy = all_df_healthy.loc[:, ~all_df_healthy.columns.str.contains(element)]

    return left_df, right_df, all_df, left_df_healthy, right_df_healthy, all_df_healthy

def create_cmap(cmap, n_coolgray=2):
    """Create a colormap based on the given cmap and number of coolgray levels.
    Args:
        cmap (str): The name of the colormap.
        n_coolgray (int, optional): The number of coolgray levels. Defaults to 2.
    Returns:
        list: The lookup table matrix representing the colormap.
    """
    if cmap in ["nr", "neurorestore", "impulse_red"] + [
        "voltage_yellow",
        "vy",
        "volt",
    ] + ["br", "bluered"] + ["ybw", "yellowblackwhite"] + ["ybr", "yellowblackred"] + [
        "ywb",
        "ywwwb",
        "bwr",
        "bwwwr",
        "ygb",
    ]:
        deep_black = (49, 51, 53)
        cool_gray = [
            (84, 86, 91),  # coolgray 11
            (117, 118, 121),  # coolgray 9
            (150, 152, 153),  # coolgray 7
            (150, 152, 153),  # coolgray 4
            (219, 219, 221),
        ]  # coolgray 1
        impulse_red = (250, 82, 91)
        voltage_yellow = (240, 223, 0)
        # negative_blue = (83, 13, 162)
        negative_blue = (102, 206, 198)
        # negative_blue = (0, 0, 250)
        light_black = (20, 20, 20)
        white = (255, 255, 255)
        # white = (220, 220, 220)
        # the colormap has a variable number of grays in between
        grays = []
        for n in range(n_coolgray):
            grays.append(cool_gray[n])
        # if cmap == "nr" or cmap == "neurorestore" or cmap == "impulse_red":
        if cmap in ["nr", "neurorestore", "impulse_red"]:
            colors = [deep_black] + grays + [impulse_red]
        # elif cmap == "voltage_yellow" or cmap=="vy" or cmap=="volt":
        elif cmap in ["voltage_yellow", "vy", "volt"]:
            colors = [voltage_yellow] + grays[::-1] + [deep_black]
            # cathodic (neg) stimulation causes fibers to activate,
            # so put voltage yellow to neg values, and greys in inverse order.
        elif cmap in ["br", "bluered"]:
            colors = [negative_blue, light_black, impulse_red]
        elif cmap in ["ybw", "yellowblackwhite"]:
            colors = [voltage_yellow, light_black, white]
        elif cmap in ["ybr", "yellowblackred"]:
            colors = [voltage_yellow, light_black, impulse_red]
        elif cmap == "ywb":
            colors = [voltage_yellow, white, light_black]
        elif cmap == "ywwwb":
            colors = [
                voltage_yellow,
                white,
                white,
                white,
                light_black,
            ]  # triple the amount of white, to only focus on very high values
        elif cmap == "bwr":
            colors = [light_black, white, impulse_red]
        elif cmap == "bwwwr":
            colors = [light_black, white, white, white, impulse_red]
        elif cmap == "ygb":  # for electrodes: yellow for cathode (neg),
            # grey for neutral (contrast with white WM), black for anode (+)
            colors = [voltage_yellow, cool_gray[3], light_black]
        # manually, linearly interpolate between colors (equally spaced)
        L = 256  # number of points in the colormap. Must be 256 for Mayavi.
        lut = np.zeros((L, 4))  # look-up table matrix
        lut[:, -1] = 255  # the last dimension is alpha (opacity), 255 by default.
        steps = int(np.ceil(L / (len(colors) - 1)))
        grad = np.linspace(0, 1, steps).reshape(-1, 1)
        for n in range(len(colors) - 1):
            a = np.array(colors[n]).reshape(1, -1)
            b = np.array(colors[n + 1]).reshape(1, -1)
            if (n + 1) * steps <= L:
                lut[n * steps : (n + 1) * steps, : a.shape[1]] = a + (b - a) * grad
            else:
                lut[n * steps :, : a.shape[1]] = (
                    a + (b - a) * grad[: L - (n + 1) * steps]
                )
    else:
        lut = None
    return lut

def remove_outliers(left, right, all, threshold=4):
    '''
    Removes rows from three DataFrames where any value exceeds the z-score threshold.

    :param left:      Left DataFrame.
    :param right:     Right DataFrame.
    :param all:       Combined or reference DataFrame.
    :param threshold: Z-score threshold for identifying outliers.

    :return:          Filtered versions of left, right, and all DataFrames.
    '''
    original_left_idx = left['IDX']
    original_right_idx = right['IDX']

    #Compute z-scores per column and remove rows with any z-score outside ±threshold
    z_scores_left = left.apply(zscore)
    left = left[(z_scores_left.abs() < threshold).all(axis=1)]
    z_scores_right = right.apply(zscore)
    right = right[(z_scores_right.abs() < threshold).all(axis=1)]
    z_scores_all = all.apply(zscore)
    all = all[(z_scores_all.abs() < threshold).all(axis=1)]

    removed_left = original_left_idx.value_counts() - left['IDX'].value_counts()
    removed_right = original_right_idx.value_counts() - right['IDX'].value_counts()

    print(f"\nRemoved rows per IDX in left df (threshold={threshold}):")
    print(removed_left[removed_left > 0])

    print(f"\nRemoved rows per IDX in right df (threshold={threshold}):")
    print(removed_right[removed_right > 0])

    return left, right, all

def generate_feature_lists(features):
    '''
    Appends '_L' and '_R' to features for left and right sides, preserving 'IDX' and 'walk_dir'
    '''

    features_left = []
    features_right = []

    for feature in features:
        if feature in ['IDX', 'walk_dir']:
            # Keep shared features unchanged
            features_left.append(feature)
            features_right.append(feature)
        else:
            # Append side-specific suffix
            features_left.append(feature + '_L')
            features_right.append(feature + '_R')

    return features_left, features_right

def standardizing_with_healthy(left, right, left_healthy, right_healthy, MAIN_PATH_TO_PATIENT_FOLDER_SERVER, PATIENT_NUM, session_annot, save, suffix):
    '''
    Standardizes patient and healthy datasets using StandardScaler. 

    - param left:          DataFrame of left-side patient data
    - param right:         DataFrame of right-side patient data
    - param left_healthy:  DataFrame of left-side healthy data
    - param right_healthy: DataFrame of right-side healthy data

    - return: 12 standardized DataFrames
        1. std_left: left patient data, standardized, no metadata (IDX, walk_dir removed)
        2. std_left_temp: left patient data, standardized with metadata (IDX, dir)
        3. std_right: right patient data, standardized, no metadata
        4. std_right_temp: right patient data, standardized with metadata
        5. std_all: combined left + right patient data, standardized, no metadata
        6. std_all_temp: combined left + right patient data, standardized with metadata
        7. std_left_healthy: left healthy data, standardized using left patient scaler, no metadata
        8. std_left_healthy_temp: left healthy data, standardized with metadata
        9. std_right_healthy: right healthy data, standardized using right patient scaler, no metadata
        10. std_right_healthy_temp: right healthy data, standardized with metadata
        11. std_all_healthy: combined left + right healthy data, standardized, no metadata
        12. std_all_healthy_temp: combined left + right healthy data, standardized with metadata

    '''
    if not os.path.exists(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/scalers'):
        os.makedirs(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/scalers')

    saved_std, saved_std_temp = [], []
    saved_std_healthy, saved_std_temp_healthy = [], []

    for array, array_healthy, side in [(left, left_healthy, 'left'), (right, right_healthy, 'right')]:
        std_arrays, std_arrays_temp = [], []
        std_arrays_healthy, std_arrays_temp_healthy = [], []

        for direction in [0, 1]:
            #Process each direction differently since it relies on the camera/angle acquisition that could bias the results
            arr = array[array.walk_dir == direction]
            IDX_arr = arr.IDX.values
            dir_arr = arr.walk_dir.values
            #half_arr = arr.half.values
            arr = arr.drop(columns=['IDX', 'walk_dir'])

            #Standardize patient's data: in case we are processing a subset of the data, use the same scaler as when all the data was considered, to have all the results in the same space
            if os.path.exists(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/scalers/scaler_{direction}_{side}{suffix}.pkl'):
                scaler = joblib.load(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/scalers/scaler_{direction}_{side}{suffix}.pkl')
                std_arr = scaler.transform(arr)
            else:
                scaler = StandardScaler()
                std_arr = scaler.fit_transform(arr)
                if save:
                    joblib.dump(scaler, f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/scalers/scaler_{direction}_{side}{suffix}.pkl')

            std_arr = pd.DataFrame(std_arr, columns=arr.columns)
            std_arrays.append(std_arr)

            #Keep temp copy with metadata
            std_arr_temp = std_arr.copy()
            std_arr_temp['IDX'] = IDX_arr
            std_arr_temp['walk_dir'] = dir_arr
            std_arrays_temp.append(std_arr_temp)

            #Standardize corresponding healthy data (scales with the mean and std of the patient's data to bring the healthy to the same space as the patient)
            arr_healthy = array_healthy[array_healthy.walk_dir == direction]
            IDX_arr_healthy = arr_healthy.IDX.values
            dir_arr_healthy = arr_healthy.walk_dir.values

            arr_healthy = arr_healthy.drop(columns=['IDX', 'walk_dir'])
            std_arr_healthy = scaler.transform(arr_healthy)
            std_arr_healthy = pd.DataFrame(std_arr_healthy, columns=arr.columns)
            std_arrays_healthy.append(std_arr_healthy)
            
            #Keep temp copy with metadata
            std_arr_temp_healthy = std_arr_healthy.copy()
            std_arr_temp_healthy['IDX'] = IDX_arr_healthy
            std_arr_temp_healthy['walk_dir'] = dir_arr_healthy
            std_arrays_temp_healthy.append(std_arr_temp_healthy)
        
        #Concatenate both directions
        saved_std_temp.append(pd.concat([std_arrays_temp[0], std_arrays_temp[1]]))   
        saved_std.append(pd.concat([std_arrays[0], std_arrays[1]]))  

        saved_std_temp_healthy.append(pd.concat([std_arrays_temp_healthy[0], std_arrays_temp_healthy[1]]))   
        saved_std_healthy.append(pd.concat([std_arrays_healthy[0], std_arrays_healthy[1]]))   

    #Combine left and right sides. Note that this dataframe preserves the original columns in the left and the right dataframes (suffix _L and _R respectively), so each 
    #row will apparently have twice the number of features BUT filled with NaN for all the values coming from one side.
    std_all_temp_ = pd.concat([saved_std_temp[0], saved_std_temp[1]])
    std_all_ = pd.concat([saved_std[0], saved_std[1]])

    std_all_temp__healthy = pd.concat([saved_std_temp_healthy[0], saved_std_temp_healthy[1]])
    std_all__healthy = pd.concat([saved_std_healthy[0], saved_std_healthy[1]])

    return saved_std[0], saved_std_temp[0], saved_std[1], saved_std_temp[1], std_all_, std_all_temp_, saved_std_healthy[0], saved_std_temp_healthy[0], saved_std_healthy[1], saved_std_temp_healthy[1], std_all__healthy, std_all_temp__healthy

def feature_selection_mrmr(std_left_temp, std_right_temp, labels, Label = 'programm_DBS'):
    
    if 'walk_dir' in std_left_temp.columns:
        std_left_temp = std_left_temp.drop(columns=['walk_dir'])

    if 'walk_dir' in std_right_temp.columns:
        std_right_temp = std_right_temp.drop(columns=['walk_dir'])
    
    #Some patients were computed with other feature names
    if 'dir' in std_left_temp.columns:
        std_left_temp = std_left_temp.drop(columns=['dir'])

    if 'dir' in std_right_temp.columns:
        std_right_temp = std_right_temp.drop(columns=['dir'])
    
    df_left_clean =  std_left_temp.copy()
    df_left_clean.columns = [col.rsplit('_', 1)[0] if col.endswith(('_L', '_R')) else col for col in df_left_clean.columns]

    df_right_clean =  std_right_temp.copy()
    df_right_clean.columns = [col.rsplit('_', 1)[0] if col.endswith(('_L', '_R')) else col for col in df_right_clean.columns]

    df_combined = pd.concat([df_left_clean, df_right_clean], axis=0).reset_index(drop=True)

    label_map = labels.set_index('IDX')[Label].to_dict()
    y = df_combined['IDX'].map(label_map).reset_index(drop=True)
    X = df_combined.drop(columns=['IDX'])

    sel = MRMR(random_state=42)
    sel.fit(X, y)
    scores = np.array(sel.relevance_)
    features = sel.variables_
    threshold = np.percentile(scores, 1) #Keep top 99% relevant features

    selected_features = [feature for feature, score in zip(features, scores) if score > threshold]
    if len(selected_features) == 0:
        #There is very low variability in the data (for example, all the features having the same score since the label to target is the same in all the recordings) so we will just keep all of them
        selected_features = features
    print(f'The remaining features after redundancy cleaning with 99 percentile are {len(selected_features)} for label {Label}')

    selected_features_R = [f + '_R' for f in selected_features]
    selected_features_L = [f + '_L' for f in selected_features]
    
    return selected_features_R, selected_features_L, selected_features

def set_color_and_indexes(main_param, sub_params):
    """
    Assigns colors and sorted labels based on the main parameter and its sub-parameters.

    Parameters:
    - main_param: str, main category or parameter name
    - sub_params: list of str, sub-category labels to assign colors to

    Returns:
    - sorted_labels: list of labels, ordered labels to be used for plotting/legend
    - colors: list or array of RGBA tuples corresponding to each label
    """

    color_good   = (250/255, 82/255, 91/255)     # impulse red
    color_medium = (247/255, 185/255, 176/255)   # soft salmon
    color_bad    = (102/255, 153/255, 153/255)   # muted teal
    color_nan    = (204/255, 204/255, 255/255)   # dusty blue
    color_grey_nr = (108/255, 111/255, 115/255)  # grey nr palette

    color_a = (200/256, 229/256, 224/256)
    color_b = (148/256, 208/256, 202/256)
    color_c = (25/256, 211/256, 197/256)
    color_d = (4/256, 127/256, 109/256)
    color_e = (0/256, 71/256, 61/256)

    soft_yellow     = (248/255, 235/255, 132/255)
    mustard_yellow  = (188/255, 165/255, 0/255)

    def default_cmap(n):
        cmap = plt.get_cmap('viridis')
        return cmap(np.linspace(0, 1, n))

    if main_param == 'gait_quality':
        label_color_map = {
            'good': color_good,
            'medium': color_medium,
            'bad': color_bad,
            'NaN': color_nan
        }
        sorted_labels = [label for label in ['good', 'medium', 'bad', 'NaN'] if label in sub_params]
        colors = [label_color_map[label] for label in sorted_labels]
        return sorted_labels, colors

    if main_param == 'medication':
        sorted_labels = [label for label in ['on', 'off'] if label in sub_params]
        colors = default_cmap(len(sorted_labels))
        return sorted_labels, colors

    if main_param == 'half_day':
        sorted_labels = [label for label in ['morning', 'afternoon'] if label in sub_params]
        colors = [color_a, color_d]
        return sorted_labels, colors

    if main_param == 'half_day_medication':
        sorted_labels = [label for label in ['morning_on', 'morning_off', 'afternoon_on', 'afternoon_off'] if label in sub_params]
        colors = [color_a, color_d, soft_yellow, mustard_yellow]
        return sorted_labels, colors

    if main_param == 'programm_DBS':
        base_colors = [ '#8971B0', '#B4AB7C', color_c, color_d, color_e]
        indices = np.arange(len(sub_params))
        colors = [base_colors[i] for i in indices]
        sorted_labels = sorted(sub_params)
        return sorted_labels, colors

    sorted_labels = sorted(map(str, sub_params)) if 'meal' in main_param else sorted(sub_params)
    colors = default_cmap(len(sorted_labels))
    return sorted_labels, colors
    
def plotting_PC(MAIN_PATH_TO_PATIENT_FOLDER_SERVER, PATIENT_NUM, session_annot, std_label, Label, labels_temp, dims, datasets, side, num_dims=8):
    '''
    This function will plot the PC data in annoted/not_annotated way, as well as just with the patient, together with the healthy participants individually and together with the healthy participants as one. It will also provide
    some lists with the centroids and covariances of the healthy participants as one in order to compute the Fisher scores for the best PC space to compute.
    '''
    
    colors_charcoal = [
        "#D8D7D8",  # light ash (tint)
        "#C6C5C6",  # soft gray
        "#9E9C9D",  # muted gray
        "#5A5657",  # medium charcoal
        "#3A3637",  # deep charcoal
        "#231F20"   # base charcoal
        ]
    
    if not os.path.exists(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models'):
        os.makedirs(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models')

    fig, axs = plt.subplots(1, 1, figsize=(6, 6))

    for j, (data, data_df_temp, data_healthy, data_df_temp_healthy, Lab) in enumerate(datasets):
        
        if Lab != side:
            continue
        
        if not(os.path.exists(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models/pca_model_singlecycle_{Lab}.pkl')):
            if PATIENT_NUM == 4:
                #Fit the PCA just on the series 3&4 to maximize the visualization differences regarding the fatigue
                pca = PCA(n_components=num_dims)
                std_left_2 = pd.merge(data_df_temp, labels_temp, how='left', on='IDX')
                mask = std_left_2['repetition'].isin([3, 4])
                data_endurance = data[mask]
                pca.fit(data_endurance)
            
            else:
                pca = PCA(n_components=num_dims)
                pca.fit(data)
            
            joblib.dump(pca, f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models/pca_model_singlecycle_{Lab}.pkl')
        
        else:
            pca = joblib.load(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models/pca_model_singlecycle_{Lab}.pkl')
            data = data.reindex(columns=pca.feature_names_in_)
            data_healthy = data_healthy.reindex(columns=pca.feature_names_in_)
        
        if (std_label!= [3,4]) and PATIENT_NUM==4:
            print((std_label!= [3,4]) and PATIENT_NUM==4)
            #For P4 we would just like to show the plots with series 3&4 since they are the most relevant to show the fatigue-related effects
            continue

        principal_components_healthy = pca.transform(data_healthy)
        pc1_healthy = principal_components_healthy[:, dims[0]]
        pc2_healthy = principal_components_healthy[:, dims[1]]

        unique_individual = range(1, 7) #For the moment we only have 6 healthy participants but this could be changed

        cmap_charcoal = LinearSegmentedColormap.from_list("custom_yellow_map", colors_charcoal)

        colors = [cmap_charcoal(i / (len(unique_individual) - 1)) for i in range(len(unique_individual))]

        for i, label in enumerate(unique_individual):
            mask = data_df_temp_healthy.IDX == label
            axs.scatter(pc1_healthy[mask], pc2_healthy[mask], alpha=0.7, label=f'healthy{i+1}', color=colors[i % len(colors)])

        # Plot centroids
        for i, label in enumerate(unique_individual):
            mask = data_df_temp_healthy.IDX == label
            centroid = (np.mean(pc1_healthy[mask]), np.mean(pc2_healthy[mask]))
            plot_ellipse_ax(pc1_healthy, pc2_healthy, mask, centroid, colors, j, axs, i, 1.5)
            axs.scatter(*(np.median(pc1_healthy[mask]), np.median(pc2_healthy[mask])), color=colors[i % len(colors)], s=100, marker='o', edgecolor='k') #Plot the median instead of the centroid

        # Fit the PCA to the patient data to extract the principal components
        principal_components = pca.transform(data)

        # Create a DataFrame with labels and principal components
        std_left_2 = pd.merge(data_df_temp, labels_temp, how='left', on='IDX')

        # Extract PC components according to the given dimensions
        pc1 = principal_components[:, dims[0]]
        pc2 = principal_components[:, dims[1]]

        labelss = std_left_2[Label].unique()
        labelss, colors = set_color_and_indexes(Label, labelss)

        # Plot the points in the PC space with different colors for each label
        plt.figure(figsize=(8, 6))
        # Plot points
        for i, label in enumerate(labelss):
            mask = std_left_2[Label] == label
            axs.scatter(pc1[mask], pc2[mask], alpha=0.7, label=label, color=colors[i % len(colors)])

        # Plot centroids
        for i, label in enumerate(labelss):
            mask = std_left_2[Label] == label
            centroid = (np.mean(pc1[mask]), np.mean(pc2[mask]))
            plot_ellipse_ax(pc1, pc2, mask, centroid, colors, j, axs, i, 1.5)
            axs.scatter(*(np.median(pc1[mask]), np.median(pc2[mask])), color=colors[i % len(colors)], s=100, marker='o', edgecolor='k') #Plot the median instead of the mean

        axs.set_xlabel(f'PC{dims[0]+1}')
        axs.set_ylabel(f'PC{dims[1]+1}')
        axs.grid(True)
        axs.legend()

        plt.title(f'PC space for {Lab} side')
        plt.tight_layout()
        fig.savefig(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PC{dims[0]+1}_PC{dims[1]+1}_{Lab}.png', transparent=True)
        fig.savefig(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PC{dims[0]+1}_PC{dims[1]+1}_{Lab}.pdf', transparent=True, facecolor='none')
        plt.close()

def plot_ellipse_ax(Pcomp1, Pcomp2, mask, center, col, idx, axs, subidx, factor=1):
    '''
    Function used to plot the scattered points corresponding to each row of the PC and a filled ellipse of their distribution.
    '''
    
    pc_1 = Pcomp1[mask]
    pc_2 = Pcomp2[mask]
    if len(pc_1) < 3:
        return
    cov = np.cov(pc_1, pc_2)
    val, rot = np.linalg.eig(cov)
    val = np.sqrt(val)

    t = np.linspace(0, 2.0 * np.pi, 1000)
    xy = np.stack((np.cos(t), np.sin(t)), axis=-1)
    ellipse_points = np.array(center).reshape(-1, 1) + factor * (rot @ (val * xy).T)

    # Plot filled ellipse
    axs.fill(ellipse_points[0], ellipse_points[1], color=col[subidx % len(col)], alpha=0.3)

def fisher_separation(fisher_stats, output_path, side, Label):
    '''
    Given a structured data container, this function will produce a text file with three columns:
    - first column: pair of PC components or dimensions
    - second column: pair of labels
    - third column: Fisher score (the higher, the better separation between classes) 
    '''

    grouped_stats = defaultdict(list) #Initiate a dictionary with an empty list so that we don't have to check if a key exists before appending
    
    for entry in fisher_stats:
        grouped_stats[entry['dimensions']].append(entry) #Append the entry grouping by the field 'dimensions'
    
    fisher_score_list = []

    #Output the text file
    if not os.path.exists(output_path):
        os.makedirs(output_path)
    output_path = output_path + f"fisher_scores_{side}_{Label}.txt"
    if os.path.exists(output_path):
        os.remove(output_path)

    with open(output_path, "w") as f: 
        for dim_pair, entries in grouped_stats.items(): 
            for a, b in combinations(entries, 2): 
                # Combinations will be used to generate all pairwise combinations of different labels
                score = fisher_score(a['centroid'], b['centroid'], a['covariance'], b['covariance']) 
                line = f"{dim_pair}, {a['label']}-{b['label']}, {score:.4f}\n" 
                f.write(line)

                entry = {'pair': f'{dim_pair}', 'score': score}
                fisher_score_list.append(entry)

    return fisher_score_list

def fisher_score(mu1, mu2, cov1, cov2):
    '''
    This function will compute the fisher score between two classes.
    - mu1: centroid of class 1
    - mu2: centroid of class 2
    - cov1: covariance matrix of class 1
    - cov2: covariance matrix of class 2
    '''

    #Compute within-class scatter
    S_w = cov1 + cov2
    #Compute centroid difference
    delta = mu1 - mu2
    score = float(delta.T @ np.linalg.inv(S_w) @ delta)
    return score

def produce_fisher(MAIN_PATH_TO_PATIENT_FOLDER_SERVER, PATIENT_NUM, session_annot, std_label, datasets, num_dims, labels_temp, Label, dimension_pairs):
    '''
    This function will prepare a list from the patient's data and will call the Fisher score for separation between classes
    '''

    fisher_stats_left = []
    fisher_stats_right = []

    for j, (data, data_df_temp, data_healthy, data_df_temp_healthy, Lab) in enumerate(datasets):

        pca = PCA(n_components=num_dims)
        pca.fit(data)

    
        principal_components_patient = pca.transform(data)
        std_temp_merged = pd.merge(data_df_temp, labels_temp, how='left', on='IDX')

        if std_label!=[3,4] and PATIENT_NUM==4:
            fisher_score_2D_left = []
            fisher_score_2D_right = []
            continue

        for d1, d2 in dimension_pairs:

            pc1 = principal_components_patient[:, d1]
            pc2 = principal_components_patient[:, d2]
            labelss = std_temp_merged[Label].unique()

            for label in labelss:
                mask = std_temp_merged[Label] == label
                centroid = np.array([np.mean(pc1[mask]), np.mean(pc2[mask])])
                cov = np.cov(np.stack((pc1[mask], pc2[mask])))
                entry = {'label': label, 'centroid': centroid, 'covariance': cov, 'dimensions': f'{d1+1}-{d2+1}', 'side': Lab, 'label_type': Label}

                if Lab == "left":
                    fisher_stats_left.append(entry)
                else:
                    fisher_stats_right.append(entry)
    
            fisher_score_2D_left = fisher_separation(fisher_stats_left,  f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/', 'left', Label)
            fisher_score_2D_right = fisher_separation(fisher_stats_right,  f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/', 'right', Label)
          
    return fisher_score_2D_left, fisher_score_2D_right

def composant_information(MAIN_PATH_TO_PATIENT_FOLDER_SERVER, PATIENT_NUM, session_annot, globals, num_dims):
    '''
    This function will focus on the analysis of the main contributing features to each of the PC, separately for the right and left legs.
    - The first part of the function will produce an Excel with the explained variance of all the PC components (according to num_dims wanted) and a heatmap with the top [3, 5, 10, 15] features for these components
    - The second part of the function will produce a plot of the mean of the most important parameters
    '''

    newpath = f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}'
    if not os.path.exists(newpath):
        os.makedirs(newpath)

    for i, (data, annot) in enumerate(globals):

        save_path = f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}'            

        pca = joblib.load(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models/pca_model_singlecycle_{annot}.pkl')
        data = data.reindex(columns=pca.feature_names_in_)

        current_dims = num_dims
        pca.transform(data)

        # Save all the feature loadings for this PCA with their contribution and explained variance as a .csv
        full_loadings = pd.DataFrame(pca.components_.T, index=data.columns, columns=[f'PC{i+1}' for i in range(current_dims)])
        explained_variance = pd.DataFrame({"PC": [f'PC{i+1}' for i in range(current_dims)], "Explained Variance Ratio": pca.explained_variance_ratio_})

        if annot == "right":
            suffix = 'R'
        else:
            suffix = 'L'

        try:
            full_loadings.to_csv(save_path + f'/all_features_loadings_{suffix}.csv')
            explained_variance.to_csv(save_path + f'/explained_variance_{suffix}.csv', index=False)
        except Exception as e:
            print(f"Could not save to {save_path}/all_features_loadings_{suffix}.csv ({e}). Saving locally instead...")
            full_loadings.to_csv(f'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX')
            explained_variance.to_csv(f'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX', index=False)



def main():
    PATIENT_NUM = get_user_input("Enter participant number", cast_type=int, required=True)
    num_dims = 8 #Number of PC components computed

    #Data import and dataframe preparation
    (PATIENT, MAIN_PATH_DATA, MAIN_PATH_TO_PATIENT_FOLDER, print_pc_plots, print_composant_plots,
    session_annot, right_cycles, left_cycles, INDEX, cycles_labels, specific_values, global_features_array_healthy, right_cycles_healthy, left_cycles_healthy, 
    INDEX_healthy, cycles_labels_healthy, sessions_selection, sessions, sessions_features, dimension_pairs, phase, config) = import_data(PATIENT_NUM, num_dims)

    labels_to_plot = specific_values['parameters_to_plot']
    labels = pd.read_excel(f'{MAIN_PATH_TO_PATIENT_FOLDER}/labels_patient{PATIENT}_final.xlsx') #Labels used for annotation of that session (not features in the PCA)

    labels = labels.assign(IDX=np.arange(1, len(labels) + 1))
    labels.IDX = labels.IDX.astype(int)

    labels = load_adapgait_labels(labels)

    #Check that the size of the data and labels are consistent
    if not(len(right_cycles) == len(left_cycles) == len(labels)):
        print('The loaded data and labels dont match in length... check sizes')
        print(f'len right = {len(right_cycles)}')
        print(f'len left = {len(left_cycles)}')
        print(f'len labels = {len(labels)}')
        sys.exit()
    
    left_df, right_df, all_df, number_left_cycles = make_df(cycles_labels, right_cycles, left_cycles)
    left_df_healthy, right_df_healthy, all_df_healthy, _ = make_df(cycles_labels_healthy, right_cycles_healthy, left_cycles_healthy)

    all_df_for_clusters_unique_cycles = all_df.copy()

    #Filtering the df to just keep the desired columns. This is a manual removal from a json file knowing some features should not be considered for analysis. 
    original_features = set(left_df.columns) #Original column names from the left side (contain '_L' suffix)
    original_features = {col[:-2] if col.endswith('_L') else col for col in original_features} #Original features removing the suffix
    left_df, right_df, all_df, left_df_healthy, right_df_healthy, all_df_healthy = remove_undesired_features(left_df, right_df, all_df, left_df_healthy, right_df_healthy, all_df_healthy, specific_values['string_in_column_to_ignore'])

    if sessions_selection:
        all_cases_to_plot = ['std_w_selected_sessions']
    else:
        all_cases_to_plot = ['std_w_all_sessions']
    
    Multiple_programms = False
    if PATIENT_NUM == 4:
        #This is the case of P4, where we have several timepoints (AM and PM) and we want to analyze fatigue-related effects (series 1&2 vs 3&4 for each repetition of the task)
        repetitions = labels.repetition.unique()
        all_cases_to_plot.extend([[1,2], [3,4]])
    
    labels_to_plot_original = labels_to_plot

    #Create copies of the variables to work safely inside the loop
    labels_temp = labels.copy()
    labels_temp_features = labels.copy()
    df_dict = {'left_df_copy': left_df.copy(), 'right_df_copy': right_df.copy(), 'all_df_copy': all_df.copy(), 'left_df_healthy_copy': left_df_healthy.copy(), 'right_df_healthy_copy': right_df_healthy.copy(),'all_df_healthy_copy': all_df_healthy.copy()}
    df_dict_features = {'left_df_copy': left_df.copy(), 'right_df_copy': right_df.copy(), 'all_df_copy': all_df.copy(), 'left_df_healthy_copy': left_df_healthy.copy(), 'right_df_healthy_copy': right_df_healthy.copy(),'all_df_healthy_copy': all_df_healthy.copy()}

    #Sessions for analysis
    labels_temp = labels_temp[labels_temp.IDX.isin(sessions)]
    labels_temp.reset_index(inplace=True)
    labels_sessions = labels_temp

    #Sessions to extract the most relevant features from. They are the same as the sessions except for P4, where we want to consider the most relevant features for fatigue-related effects (series 3&4 across all timepoints in 
    #the day which are only available for this patient).
    labels_temp_features = labels_temp_features[labels_temp_features.IDX.isin(sessions_features)]
    labels_temp_features.reset_index(inplace=True)
    labels_sessions_features = labels_temp_features
  
    print(f'All cases to plot are: {all_cases_to_plot}')
    for std_label in all_cases_to_plot:
        print(f'Processing the following main program: {std_label}')
        
        labels_to_plot = labels_to_plot_original

        #Filtering step before the outlier removal to include here only the desired sessions
        for name, df in df_dict.items():
            if 'healthy' in name: 
                continue
            df_dict[name] = df[df.IDX.isin(labels_sessions.IDX)]
            df_dict[name].reset_index(drop=True, inplace=True)
            df_dict_features[name] = df[df.IDX.isin(labels_sessions_features.IDX)]
            df_dict_features[name].reset_index(drop=True, inplace=True)
        
        #Outlier removal
        left_df_temp, right_df_temp, all_df_temp = remove_outliers(df_dict['left_df_copy'], df_dict['right_df_copy'], df_dict['all_df_copy'])
        left_df_temp_features, right_df_temp_features, all_df_temp_features = remove_outliers(df_dict_features['left_df_copy'], df_dict_features['right_df_copy'], df_dict_features['all_df_copy'])
        left_df_healthy, right_df_healthy, all_df_healthy = remove_outliers(df_dict['left_df_healthy_copy'], df_dict['right_df_healthy_copy'], df_dict['all_df_healthy_copy'])

        if std_label == [3, 4]:
            left_df_temp.to_csv(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/outliers_left.csv', index=False) 

        #Filtering step after the outlier removal to filter the data for a PCA with only a subset of the data (to analyze series 1&2 vs 3&4 of P4 independently, to assess fatigue-related effects)
        if PATIENT_NUM == 4:
            if all(x in repetitions for x in std_label):
                labels_temp = labels_sessions[labels_sessions.repetition.isin(std_label)]
                labels_temp.reset_index(drop=True, inplace=True)

                left_df_temp = left_df_temp[left_df_temp.IDX.isin(labels_temp.IDX)].reset_index(drop=True)
                right_df_temp = right_df_temp[right_df_temp.IDX.isin(labels_temp.IDX)].reset_index(drop=True)
                all_df_temp = all_df_temp[all_df_temp.IDX.isin(labels_temp.IDX)].reset_index(drop=True)

        #Data standardization
        std_left_features, std_left_temp_features, std_right_features, std_right_temp_features, std_all_features, std_all_temp_features, std_left_healthy_features, std_left_temp_healthy_features, std_right_healthy_features, std_right_temp_healthy_features, std_all_healthy_features, std_all_temp_healthy_features = standardizing_with_healthy(left_df_temp_features, right_df_temp_features, left_df_healthy, right_df_healthy, MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, True, '_features')
        std_left, std_left_temp, std_right, std_right_temp, std_all, std_all_temp, std_left_healthy, std_left_temp_healthy, std_right_healthy, std_right_temp_healthy, std_all_healthy, std_all_temp_healthy = standardizing_with_healthy(left_df_temp, right_df_temp, left_df_healthy, right_df_healthy, MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, True, '')

        if std_label == [3,4]:
            std_left_temp.to_csv(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/std_left.csv', index=False)

        #Output excel file with the information of removal process
        if (std_label == 'std_w_selected_sessions') or (std_label == 'std_w_all_sessions'):
            cycle_counts = {
                'Initial_Left_Patient': df_dict['left_df_copy'].groupby('IDX').size().reset_index(name='Count'),
                'Initial_Right_Patient': df_dict['right_df_copy'].groupby('IDX').size().reset_index(name='Count'),
                'Initial_Left_Healthy': df_dict['left_df_healthy_copy'].groupby('IDX').size().reset_index(name='Count'),
                'Initial_Right_Healthy': df_dict['right_df_healthy_copy'].groupby('IDX').size().reset_index(name='Count'),
                'Final_Left_Patient': std_left_temp.groupby('IDX').size().reset_index(name='Count'),
                'Final_Right_Patient': std_right_temp.groupby('IDX').size().reset_index(name='Count'),
                'Final_Left_Healthy': std_left_temp_healthy.groupby('IDX').size().reset_index(name='Count'),
                'Final_Right_Healthy': std_right_temp_healthy.groupby('IDX').size().reset_index(name='Count')}

            # Save to Excel with one sheet per condition
            output_path = f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/cycle_counts_P{PATIENT_NUM}.xlsx'
            with pd.ExcelWriter(output_path) as writer:
                for sheet_name, df in cycle_counts.items():
                    df.to_excel(writer, sheet_name=sheet_name, index=False)
                    
        if print_pc_plots:
            print(100*'*')
            print('New section of plotting: PC SPACE of different datasets')
            print(100*'*')

            # This function will produce the PC plots for the first 2 components, as well as for the dimensions with the best separability between classes previously determined by the Fisher score between them.

            labels_to_plot_PC = labels_to_plot
                        
            for Label in labels_to_plot_PC:
                if not(os.path.exists(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/used_features_programm_DBS.txt')):
                    #Selection of features using MRMR and the target label for the relevance-redundancy to be the Label (which for ADAPGAIT is only 'programm_DBS' but in case more labels were to be analyzed)
                    selected_features_R, selected_features_L, selected_features = feature_selection_mrmr(std_left_temp_features, std_right_temp_features, labels_temp_features, Label)
                    
                    selected_features = set(selected_features)
                    removed_columns = original_features - selected_features

                    # Write to text files the original and the final features used
                    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/removed_features_{Label}.txt', 'w') as f:
                        for col in removed_columns:
                            f.write(f"{col}\n")

                    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/used_features_{Label}.txt', 'w') as f:
                        for col in selected_features:
                            f.write(f"{col}\n")

                else:
                    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/used_features_programm_DBS.txt', 'r') as f: 
                        selected_features = f.read().splitlines()

                    selected_features_L, selected_features_R = generate_feature_lists(selected_features)

                std_left_reduced = std_left[selected_features_L]
                std_left_temp_reduced = std_left_temp[selected_features_L + ['IDX']]
                std_right_reduced = std_right[selected_features_R]
                std_right_temp_reduced = std_right_temp[selected_features_R + ['IDX']]
                std_left_healthy_reduced = std_left_healthy[selected_features_L]
                std_left_temp_healthy_reduced = std_left_temp_healthy[selected_features_L + ['IDX']]
                std_right_healthy_reduced = std_right_healthy[selected_features_R]
                std_right_temp_healthy_reduced = std_right_temp_healthy[selected_features_R + ['IDX']]
                
                datasets = [(std_left_reduced, std_left_temp_reduced, std_left_healthy_reduced, std_left_temp_healthy_reduced, "left"), (std_right_reduced, std_right_temp_reduced, std_right_healthy_reduced, std_right_temp_healthy_reduced, "right")]
                
                with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/datasets.pkl', "wb") as f:
                    pickle.dump(datasets, f)
                
                with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/labels_temp.pkl', "wb") as f:
                    pickle.dump(labels_temp, f)
                
                #Produce Fisher scores
                fisher_score_2D_left, fisher_score_2D_right = produce_fisher(MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, std_label, datasets, num_dims, labels_temp, Label, dimension_pairs)
                
                selected_dims = None 

                #If there is only one class in the label, we cannot compute the Fisher score between classes
                if len(fisher_score_2D_left) != 0:
                    scoring_fisher = [("left", fisher_score_2D_left), ("right", fisher_score_2D_right)]
                    selected_dims = {}
                    for (side, fisher_list) in scoring_fisher:
                        highest_score = float('-inf')
                        highest_pair = ''

                        for i in range(len(fisher_list)):
                            score = fisher_list[i]['score']
                            pair = fisher_list[i]['pair']

                            if score > highest_score:
                                highest_score = score
                                highest_pair = pair

                        d1, d2 = [int(x) - 1 for x in highest_pair.split('-')]
                        selected_dims[side] = [d1, d2]
                
                if selected_dims == None:
                    #Default to the first two principal components
                    selected_dims = {}
                    selected_dims["left"] = [0,1]
                    selected_dims["right"] = [0,1]

                plotting_PC(MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, std_label, Label, labels_temp, [0, 1], datasets, config[PATIENT]["affected_side"], num_dims) #PC1-2 for the most affected side
                plotting_PC(MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, std_label, Label, labels_temp, selected_dims["left"], datasets, "left", num_dims) #Best dimensions for the left side
                plotting_PC(MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, std_label, Label, labels_temp, selected_dims["right"], datasets, "right", num_dims) #Best dimensions for the right side

        if print_composant_plots:
            print(100*'*')
            print('New section of plotting: PC composant plots')
            print(100*'*')
            for Label in labels_to_plot:
                if not(os.path.exists(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/used_features_programm_DBS.txt')):
                    #Selection of features using MRMR and the target label for the relevance-redundancy to be the Label (which for adapGait is only 'programm_DBS' but in case more labels were to be analyzed)
                    selected_features_R, selected_features_L, selected_features = feature_selection_mrmr(std_left_temp_features, std_right_temp_features, labels_temp_features, Label)

                    selected_features = set(selected_features)
                    removed_columns = original_features - selected_features

                    # Write to text files the original and the final features used
                    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/removed_features_{Label}.txt', 'w') as f:
                        for col in removed_columns:
                            f.write(f"{col}\n")

                    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/used_features_{Label}.txt', 'w') as f:
                        for col in selected_features:
                            f.write(f"{col}\n")

                else:
                    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/used_features_programm_DBS.txt', 'r') as f: 
                        selected_features = f.read().splitlines()

                    selected_features_L, selected_features_R = generate_feature_lists(selected_features)

                if (std_label!= [3,4]) and PATIENT_NUM==4:
                    #For P4 we would just like to show the plots with series 3&4 since they are the most relevant to show the fatigue-related effects
                    continue

                std_left_reduced = std_left[selected_features_L]
                std_left_temp_reduced = std_left_temp[selected_features_L + ['IDX']]
                std_right_reduced = std_right[selected_features_R]
                std_right_temp_reduced = std_right_temp[selected_features_R + ['IDX']]
                std_left_temp_healthy_reduced = std_left_temp_healthy[selected_features_L + ['IDX']]
                std_right_temp_healthy_reduced = std_right_temp_healthy[selected_features_R + ['IDX']]

                global_datasets =  [(std_left_reduced, 'left'), (std_right_reduced, 'right')]
                composant_information(MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, global_datasets, num_dims)

if __name__ == "__main__":
    main()