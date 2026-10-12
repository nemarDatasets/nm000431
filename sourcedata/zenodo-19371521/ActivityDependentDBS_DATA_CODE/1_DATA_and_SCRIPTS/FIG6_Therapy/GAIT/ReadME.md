## Gait Analysis (Principal Component Analysis)

### Environment Setup
To ensure the scripts run correctly, first create a Python virtual environment (venv) and install the required dependencies listed in `requirements.txt`.

## Project Structure
Please download the repository without modifying the folder structure.
The scripts rely on predefined relative paths for data loading, and altering the structure may result in errors.
The `_Data` folder contains:
- `config.json` with the recording ids and affected side to analyse for each participant.
- `PARAMS` folder with the anonymized .txt files with the extracted gait features for each participant and healthy control.

## Running Analysis
 ### PCA
 Run the following script to reproduce the PCA results shown in Fig 6 and ExtFig 9:
 ```bash
 python visualization_PCA.py
 ```
 ### Distance to controls Boxplots
 After running the PCA compute the statistical analysis and generate the boxplots shown in Fig 6 with:
 ```bash
 python visualization_boxplot.py
 ```

### Nomenclature

The following terminology is used to describe the therapeutic conditions included in the analysis and in the `_Data` folder:

- **Standard-of-care DBS**:
  - `cDBS`: continuous deep brain stimulation  
  - `std_aDBS`: beta-based adaptive deep brain stimulation  

- **Activity-dependent DBS**:
  - `aDBS`: activity-dependent adaptive deep brain stimulation  


## DESCRIPTION

`visualization_PCA.py` performs data preprocessing, feature selection, dimensionality reduction through principal component analysis (PCA), and visualization of gait cycle data from participants and healthy controls.
PCs are ranked by separability between the two therapeutic conditions using Fisher scores, and both the 2D subspace composed by the first two PCs and the 2D subspace maximizing conditions separation are used for visualization 

`visualization_boxplot.py` computes and visualizes the distance between participant gait patterns and healthy controls in a low-dimensional principal component (PC) space. It is designed to quantify how different therapeutic conditions (e.g., activity-dependent DBS vs standard-of-care DBS) modulate gait dynamics relative to healthy behavior.

The analysis relies on PCA-transformed gait features and uses the Bhattacharyya distance to compare distributions of gait patterns across conditions.

The core analysis computes the Bhattacharyya distance between:

participant gait data under different conditions
gait data from multiple healthy controls

Distances are computed in the PCA space using the minimum number of components required to explain at least 50% of the variance, ensuring robust estimation while avoiding numerical instability.

For each condition:

gait cycles are grouped by label (e.g., therapy condition)
the centroid and covariance of each group are computed
distances to each healthy participant are calculated
results are stored for statistical comparison
Statistical Analysis

Pairwise comparisons between conditions are performed using a Wilcoxon signed-rank test, as samples are paired (same healthy controls across conditions).

For each comparison, the script reports:

test statistic
p-value
effect size (r)

Significant differences are annotated in the plots.

Visualization

The script generates:

boxplots of Bhattacharyya distances across conditions
overlaid scatter points representing individual comparisons
statistical annotations (significance stars, p-values, effect sizes)

Plots are saved in both PNG and PDF formats.

Loads all required data for a given participant, including:

PCA datasets
labels
session information
affected side

Data paths are automatically constructed based on the project structure.

Entry point of the script.
Prompts the user for a participant number, loads the corresponding data, and runs the distance computation.

Input Data

The script expects the following:

- PCA models saved as .pkl files
- preprocessed datasets (datasets.pkl)
- label information (labels_temp.pkl)
- configuration file (config.json) defining sessions and affected side

All files must follow the predefined folder structure within the _Data/ directory.

Output

The script generates:

boxplots comparing distances across conditions
PDF and PNG versions of the plots
JSON files containing computed distances

Results are saved in:

<patient>/RESULTS/.../PC_space/distance/

Usage

Run the script and enter the participant number (i.e., 1,2,3,4) when prompted
Process each participant separately

Notes
The number of principal components is automatically selected to explain at least 50% of the variance.
Using too many components may lead to unstable covariance estimates and invalid Bhattacharyya distances.
Statistical comparisons assume paired samples across conditions.