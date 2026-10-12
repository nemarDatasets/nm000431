import optuna
import matplotlib.pyplot as plt
import matplotlib.colors as mcolors
from matplotlib.ticker import MaxNLocator
from nr_colors import NRColors
from matplotlib.cm import ScalarMappable
from matplotlib.colors import Normalize

import numpy as np
from scipy.interpolate import interp1d
from optuna.importance import get_param_importances

"""
Visualization utilities for Genetic Algorithm results
"""

def sanitize_parameter_value(value, distribution):
    low = distribution.low
    high = distribution.high
    step = distribution.step
    
    # clip value within the distribution's bounds
    value = np.clip(value, low, high)

    #if step is not None:
    #    value = round((value - low) / step) * step + low
    return value

def plot_pareto_front_per_generation(study, max_generation):
    nrc = NRColors()
    cmap = mcolors.LinearSegmentedColormap.from_list('nr_reds', nrc.cmaps['greys'][1:])
    cmap_grey = mcolors.LinearSegmentedColormap.from_list('nr_greys', nrc.cmaps['greys'][1:])
    norm = Normalize(vmin=1, vmax=max_generation)

    sm = ScalarMappable(cmap=cmap, norm=norm)
    sm.set_array([])

    for generation in range(max_generation):

        gen_trials = [t for t in study.trials if t.system_attrs.get("nsga2:generation") <= generation]
        gen_only_trials = [t for t in study.trials if t.system_attrs.get("nsga2:generation") == generation]
        temp_study = optuna.create_study(directions=study.directions)

        for trial in gen_trials:
            for param_name, param_value in trial.params.items():
                if param_name in trial.distributions:
                    distribution = trial.distributions[param_name]
                    try:
                        trial.params[param_name] = sanitize_parameter_value(param_value, distribution)
                    except:
                        pass
                else:
                    trial.params[param_name] = param_value
            temp_study.add_trial(trial)

        pareto_front = temp_study.best_trials
        pareto_front.sort(key=lambda x: x.values[0])
        
        if pareto_front:
            objectives = np.array([trial.values for trial in pareto_front if trial.values is not None])
            objectives_all = np.array([trial.values for trial in gen_only_trials if trial.values is not None])
            if objectives.size > 0:

                if len(objectives) > 1:
                    #plt.scatter(*objectives_all.T, label=f'Generation {generation}', color=cmap_grey(generation / max_generation), s=3, alpha=0.2)
                    plt.plot(*objectives.T, label=f'Generation {generation}', color=cmap(generation / max_generation), alpha=0.9)
                    

                else:
                    plt.scatter(*objectives.T, label=f'Generation {generation}', color=cmap(generation / max_generation), s=5)
                    #plt.scatter(*objectives_all.T, label=f'Generation {generation}', color=cmap_grey(generation / max_generation), s=3, alpha=0.2)

    plt.xlim((0,1.1))
    plt.ylim((0,1.1))
    plt.gca().set_aspect('equal', adjustable='box')

    cbar = plt.colorbar(sm, ax=plt.gca())
    cbar.set_label('GA generation')

    plt.title('pareto fronts by generation')
    plt.xlabel('F1 train med_off')
    plt.ylabel('F1 test med_on')
    plt.show()

def plot_pareto_front(study, min_lims=(0.45, 0.4), max_lims=(0.75, 0.7), alpha=1, scatter_size=1, pareto_alpha=0.9, pareto_width=2.5, cmap=None, pareto_color=None):

    nrc = NRColors()
    if not cmap:
        nrc = NRColors()
        cmap = nrc.cmaps['greys'][:]
        cmap = mcolors.LinearSegmentedColormap.from_list('nr_greys', cmap)

    if not pareto_color:
        pareto_color = nrc.ImpulseRed
    
    objectives = np.array([trial.values for trial in study.trials if trial.values is not None])
    generations = [t.system_attrs.get("nsga2:generation") for t in study.trials if t.values is not None]
    # plot all individuals
    plt.scatter(*objectives.T, c=generations, cmap=cmap, s=scatter_size, alpha=alpha)
            
    # plot pareto front
    pareto_front = study.best_trials
    if pareto_front:
        pareto_front.sort(key=lambda x: x.values[0])
        objectives_pareto = np.array([trial.values for trial in pareto_front if trial.values is not None])
        plt.plot(*objectives_pareto.T, color=pareto_color, alpha=pareto_alpha, linewidth=pareto_width)

    norm = Normalize(vmin=1, vmax=max(generations)+1)
    sm = ScalarMappable(cmap=cmap, norm=norm)
    sm.set_array([])

    plt.xlim((min_lims[0] ,max_lims[0]))
    plt.ylim((min_lims[1] ,max_lims[1]))
    plt.gca().set_aspect('equal', adjustable='box')

    cbar = plt.colorbar(sm, ax=plt.gca())
    cbar.set_label('GA generation')

    plt.title('Pareto Front')
    plt.xlabel('F1 train')
    plt.ylabel('F1 test')
    plt.show()

def slice_plot(study, objective=0, objective_name='objective1', params=None, ylim=(0.3,0.75), scatter_size=2, alpha=1, number_of_ticks=5, envelope_alpha=0.6, envelope_width=2.5, cmap=None):

    all_params = list(study.trials[0].params.keys())
    
    if params:
        selected_params = [param for param in params if param in all_params]
    else:
        selected_params = all_params
    
    n_params = len(selected_params)
    assert n_params > 0, 'no parameters found that match provided names!'

    fig, axs = plt.subplots(ncols=n_params, nrows=1, figsize=(9, 4),
                        layout="constrained")
    
    if not cmap:
        nrc = NRColors()
        cmap = nrc.cmaps['greys'][:]
        cmap = mcolors.LinearSegmentedColormap.from_list('nr_greys', cmap)

    
    objective_values = np.array([trial.values[objective] for trial in study.trials if trial.values is not None])
    generations = [t.system_attrs.get("nsga2:generation") for t in study.trials if t.values is not None]

    for param_idx in range(n_params): # FIXME: add plot if variable is categorical
        param_values = np.array([trial.params[selected_params[param_idx]] for trial in study.trials if trial.values is not None])
        ax = axs[param_idx]
        ax.scatter(param_values, objective_values, c=generations, cmap=cmap, s=scatter_size, alpha=alpha)
        ax.set_xlabel(selected_params[param_idx])
        ax.xaxis.set_major_locator(MaxNLocator(number_of_ticks))

        #unique_params = np.unique(param_values)
        #maxes = np.array([[unique_params[p], max(objective_values[param_values == unique_params[p]])] for p in range(len(unique_params)) if max(objective_values[param_values == unique_params[p]])>0.5])
        #ax.plot(*maxes.T, color=envelope_color, alpha=envelope_alpha, linewidth=envelope_width)

        if param_idx > 0:
            ax.set_yticklabels([]) # only labels for 1st column
        else:
            ax.set_ylabel(objective_name)

        ax.set_ylim(ylim)
    
    norm = Normalize(vmin=1, vmax=max(generations)+1)
    sm = ScalarMappable(cmap=cmap, norm=norm)
    sm.set_array([])

    cbar = plt.colorbar(sm, ax=plt.gca())
    cbar.set_label('GA generation')
    plt.show()


def plot_params_importance(study, params=None, objective=0, xlim=None, cmap=None):
    params_imp = get_param_importances(study, params=params, target=lambda t: t.values[objective])
    params_imp = {k: 100*v for k, v in sorted(params_imp.items(), key=lambda item: item[1])}

    if not cmap:
        nrc = NRColors()
        cmap = nrc.cmaps['greys'][:]
        cmap = mcolors.LinearSegmentedColormap.from_list('nr_greys', cmap)

    fig, ax = plt.subplots(figsize=(5, 3))

    colors = cmap(np.linspace(0.2, 1, len(list(params_imp.keys()))))
    bars = ax.barh(list(params_imp.keys()), list(params_imp.values()), color=colors)

    ax.set_axisbelow(True)
    #ax.xaxis.grid(color='gray', linestyle='dashed', alpha=0.7)
    ax.tick_params(axis='y', labelsize=7) 
    ax.tick_params(axis='x', labelsize=8)
    if xlim:
        ax.set_xlim(xlim)
    ax.set_xlabel('Importance (%)')
    ax.set_title('Parameters Importance')
    plt.show()