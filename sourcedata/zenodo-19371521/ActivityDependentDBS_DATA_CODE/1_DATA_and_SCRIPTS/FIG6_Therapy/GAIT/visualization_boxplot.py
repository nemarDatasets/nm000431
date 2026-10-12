import pandas as pd
import numpy as np
import os
import joblib
import matplotlib.pyplot as plt
import itertools
from scipy.stats import wilcoxon
import json
import warnings
from utils import get_user_input
import pickle
from pathlib import Path

warnings.filterwarnings("ignore")

def bhattacharyya_distance(mu1, mu2, cov1, cov2):
    cov_avg = 0.5 * (cov1 + cov2)
    diff = mu2 - mu1
    term1 = 0.125 * np.dot(np.dot(diff.T, np.linalg.inv(cov_avg)), diff)
    term2 = 0.5 * np.log(np.linalg.det(cov_avg) / np.sqrt(np.linalg.det(cov1) * np.linalg.det(cov2)))
    distance = term1 + term2
    return distance

def compute_distances(MAIN_PATH_TO_PATIENT_FOLDER_SERVER, PATIENT_NUM, session_annot, datasets, labels_temp, Label, side):
    '''
    This function will compute the Bhattacharyya distance between the patient's data and each of the healthy participants. By default, this function will compute the distance using the minimum
    number of components to explain 50% of the variance in the data. However, the argument selected_dims can be changed to select the 2 dimensions (to compute the distance for a given 2D plot).
    '''

    for j, (data, data_df_temp, data_healthy, data_df_temp_healthy, Lab) in enumerate(datasets):

        if Lab != side:
            continue

        distance_b_dict_over50 = {}

        pca = joblib.load(f'{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/PCA_models/pca_model_singlecycle_{Lab}.pkl')
        data = data.reindex(columns=pca.feature_names_in_)
        data_healthy = data_healthy.reindex(columns=pca.feature_names_in_)

        principal_components_patient = pca.transform(data)
        num_comp_over50 = np.argmax(np.cumsum(pca.explained_variance_ratio_) > 0.5)
        if np.argmax(np.cumsum(pca.explained_variance_ratio_) > 0.5) == 0:
            num_comp_over50 = pca.n_components_
        principal_components_healthy = pca.transform(data_healthy)
        std_temp_merged = pd.merge(data_df_temp, labels_temp, how='left', on='IDX')
        
        principal_components_patient_over50 = principal_components_patient[:, :num_comp_over50]
        principal_components_healthy_over50 = principal_components_healthy[:, :num_comp_over50]
                
        labelss = list(std_temp_merged[Label].unique())

        for i, label in enumerate(labelss):
            mask = std_temp_merged[Label] == label
            principal_components_patient_label_over50 = principal_components_patient_over50[mask]
            centroid_patient_over50 = np.mean(principal_components_patient_label_over50, axis=0)
            cov_patient_over50 = np.cov(principal_components_patient_label_over50, rowvar=False)

            distances_b_over50 = []
                
            unique_individual_healthy = range(1, 7)
            for label_h in unique_individual_healthy:
                mask_h = data_df_temp_healthy.IDX == label_h

                principal_components_healthy_label_over50 = principal_components_healthy_over50[mask_h]
                centroid_healthy_over50 = np.mean(principal_components_healthy_label_over50, axis=0)
                cov_healthy_over50 = np.cov(principal_components_healthy_label_over50, rowvar=False)
                distances_b_over50.append(bhattacharyya_distance(centroid_patient_over50, centroid_healthy_over50, cov_patient_over50, cov_healthy_over50))

                distance_b_dict_over50[label] = distances_b_over50
        
        # For the statistics, we will compute pairwise Wilcoxon test since the samples are paired (each label vs the 6 healthy participants) but not independent (we are using the same healthy participants)
        pairs = list(itertools.combinations(labelss, 2))

        stat_b_result_over50 = {}

        for label1, label2 in pairs:
            stat_b_o50, p_b_o50 = wilcoxon(np.array(distance_b_dict_over50[label1]), np.array(distance_b_dict_over50[label2]))

            #Effect size (r): measure the strength of the effect
            N = 6
            mean_W = N * (N + 1) / 4
            sd_W = np.sqrt(N * (N + 1) * (2 * N + 1) / 24)
            Z_b_o50 = (stat_b_o50 - mean_W) / sd_W
            r_b_o50 = abs(Z_b_o50) / np.sqrt(N)  
            stat_b_result_over50[(label1, label2)] = (stat_b_o50, p_b_o50, r_b_o50)
        
        distance_cases = [("bhattacharyya", distance_b_dict_over50, stat_b_result_over50, "Bhattacharyya Distance >50%")]

        plt.style.use('seaborn-v0_8')
        fig, ax = plt.subplots(figsize=(8, 6))

        #Labels in reverse alphabetical order 
        labels_sorted = sorted(labelss, reverse=False)
        data_plot = [distance_b_dict_over50[label] for label in labels_sorted]

        ax.boxplot(data_plot, labels=labels_sorted, patch_artist=True, boxprops=dict(facecolor='lightblue', color='blue', alpha=0.2), medianprops=dict(color='red'), showfliers=False)
        
        for i, label in enumerate(labels_sorted):
            y = distance_b_dict_over50[label]
            x = np.random.normal(i + 1, 0.05, size=len(y))
            ax.scatter(x, y, alpha=0.7, color='black')
        
        #To start annotations high enough to not overlap the data
        max_val = max([max(vals) for vals in distance_b_dict_over50.values()])
        height = max_val + 0.5  # Start above the highest box
        step = 0.3  # Vertical spacing between annotations

        sig_idx = 0  # Counter for significant comparisons
        for (l1, l2), (stat, p, r) in stat_b_result_over50.items():
            if p >= 0.05:
                continue 

            x1, x2 = labelss.index(l1) + 1, labelss.index(l2) + 1
            y = height + sig_idx * step

            ax.plot([x1, x1, x2, x2], [y, y + 0.05, y + 0.05, y], lw=1.5, color='black')

            if p < 0.001: star = '***'
            elif p < 0.01: star = '**'
            else: star = '*'

            ax.text((x1 + x2)/2, y + 0.07, f'{star}\np={p:.3f}, r={r:.2f}', ha='center', va='bottom', fontsize=10)
            sig_idx += 1

        ax.set_ylabel('Bhattacharyya Distance')
        ax.set_title(f"Bhattacharyya Distance Comparison - {Lab} side")
        plt.tight_layout()

        path_prefix = f"{MAIN_PATH_TO_PATIENT_FOLDER_SERVER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/PC_space/distance"
        if not os.path.exists(path_prefix):
            os.makedirs(path_prefix)


        plt.savefig(f"{path_prefix}/boxplot_bhattacharyya_distance_{Label}_{Lab}_cycles")
        fig.savefig(f"{path_prefix}/boxplot_bhattacharyya_distance_{Label}_{Lab}_cycles.pdf",
                transparent=True, facecolor='none')
        json.dump(distance_b_dict_over50, open(f'{path_prefix}/bhattacharyya_distance_data_{Lab}.json', 'w' ))
        plt.close(fig)

def import_data(PATIENT_NUM):
    '''
    Function used to load all the paths required and import the data from the arguments 
    '''
    PATIENT = f'P{PATIENT_NUM}'
    script_dir = Path(__file__).resolve().parent
    MAIN_PATH_TO_PATIENT_FOLDER = script_dir / "_Data" / PATIENT

    with open(script_dir / "_Data" / "config.json" ) as f:
        config = json.load(f)

    sessions = config[PATIENT]["sessions"]
    side = config[PATIENT]["affected_side"]
    session_annot = '__sessions_' + '_'.join(str(num) for num in sessions)

    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/datasets.pkl', "rb") as f:
        datasets = pickle.load(f)

    with open(f'{MAIN_PATH_TO_PATIENT_FOLDER}/RESULTS/all_plots_analysis_p{PATIENT_NUM}{session_annot}/labels_temp.pkl', "rb") as f:
        labels_temp = pickle.load(f)

    return PATIENT, MAIN_PATH_TO_PATIENT_FOLDER, sessions, session_annot, datasets, labels_temp, side



def main():
    '''
    This function will compute the Euclidean distance and Bhattacharyya distances with the number of PC dimensions needed to explain at least 50% of the variability.
    As a remark: the Bhattacharyya distance uses a denominator with the covariances so if too many components are used in the PCA, it will include components with very small explainability leading to a covariance matrix that produces a 0 denominator. In this case, the Bhattacharyya distance will be either NaN or Inf and is useless.
    '''
    PATIENT_NUM = get_user_input("Enter participant number", cast_type=int, required=True)
    num_dims = 8 #Number of PC components computed

    PATIENT, MAIN_PATH_TO_PATIENT_FOLDER, sessions, session_annot, datasets, labels_temp, side = import_data(PATIENT_NUM)

    compute_distances(MAIN_PATH_TO_PATIENT_FOLDER, PATIENT_NUM, session_annot, datasets, labels_temp, 'programm_DBS', side)




if __name__ == "__main__":
    main()