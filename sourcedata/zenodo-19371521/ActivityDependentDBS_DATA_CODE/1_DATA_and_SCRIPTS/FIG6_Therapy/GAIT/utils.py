import numpy as np
import pandas as pd
import math
import matplotlib.pyplot as plt
#from scipy.spatial.distance import distance as euclidean_distance
from sklearn.preprocessing import normalize
import cv2
from sklearn.decomposition import PCA
from scipy.signal import resample
import math
import sys

### Toolbox for gait analysis ###

def get_height(pos, invalid_chunk, Lsho_IDX, Rsho_IDX, Lank_IDX, Rank_IDX):
    '''
    Computes average height over all the frames in the recording excluding the frames part of invalid chunks. Note that the height is computed as the distance between mid_ankle to mid_shoulder.

    :param pos:         Array of joint positions (num_frames, num_joints, 3).
    :param invalid_chunk: Frame range tuple ((start1, end1), (start2, end2)).
    :param Lsho_IDX:    Index of left shoulder.
    :param Rsho_IDX:    Index of right shoulder.
    :param Lank_IDX:    Index of left ankle.
    :param Rank_IDX:    Index of right ankle.

    :return:            Average height as mean distance from shoulders to ankles.
    '''

    #Create a mask with the valid frames
    valid_mask = np.ones(len(pos), dtype=bool)
    for start, end in invalid_chunk:
        valid_mask[start:end+1] = False  

    # Midpoints of shoulders and ankles
    mid_shoulder = (pos[valid_mask, Lsho_IDX, :] + pos[valid_mask, Rsho_IDX, :]) / 2
    mid_foot = (pos[valid_mask, Lank_IDX, :] + pos[valid_mask, Rank_IDX, :]) / 2

    # Average distance between shoulders and feet
    return np.abs(np.mean(mid_shoulder[:,2] - mid_foot[:,2]))


def get_user_input(prompt, default=None, cast_type=str, required=False):
    '''
    Function used to get the manual input from the user
    '''
    while True:
        if default is not None and not required:
            response = input(f"{prompt} [{default}]: ").strip()
        else:
            response = input(f"{prompt}: ").strip()

        if not response:
            if required:
                print("This field is required. Please enter a value.")
                continue
            return default

        try:
            return cast_type(response)
        except ValueError:
            print(f"Invalid input. Using default: {default}")
            return default

def apply_low_pass_filter(joint_positions, window_size):
    '''
    Applies a simple moving average low-pass filter to smooth joint position data.

    :param joint_positions: A NumPy array of shape (num_frames, num_joints, 3),
                            representing x, y, z coordinates of joints over time.
    :param window_size:     The size of the moving window used for smoothing.

    :return: A NumPy array of the same shape as `joint_positions`,
             containing the smoothed joint positions.
    '''
    
    # Get the number of frames, joints, and coordinate components (x, y, z)
    num_frames, num_joints, _ = joint_positions.shape

    # Initialize an output array with the same shape to hold the smoothed positions
    smoothed_positions = np.zeros_like(joint_positions)

    # Apply the moving average filter to each joint and each coordinate (x, y, z)
    for j in range(num_joints):
        for c in range(3):  # 0: x, 1: y, 2: z
            # Convolve the coordinate values with a uniform kernel to smooth
            smoothed_positions[:, j, c] = np.convolve(
                joint_positions[:, j, c], 
                np.ones(window_size) / window_size,  # Normalized kernel
                mode='same'  # Keep output the same size as input
            )

    return smoothed_positions

def is_struck_v2(arr, idx, thr):
    '''
    Determines if the current frame is a foot strike or not

    :param arr:         array of the ankle velocity of the participant
    :param idx:         index of the time to define as struck
    :param thr:         threshold for speed

    :return: True if the index is a strike, False otherwise
    '''

    if (arr[idx] < thr) and (arr[idx-1] > thr):
                return True
    return False

def is_off_v2(arr, idx, thr):
    '''
    Determines if the current frame is a foot off or not

    :param arr:         array of the ankle velocity of the participant
    :param idx:         index of the time to define as struck
    :param thr:         threshold for speed

    :return: True if the index is a off, False otherwise
    '''

    if (arr[idx] > thr) and (arr[idx-1] < thr):
                return True
    return False

def play_video(video_path, frame):

    """
    displays the video at the frame enter

    :param video_path:  path of the video to display
    :param frame:       frame number to start the display

    Key uses:
        q: stop playing the video
        j: previous frame (-1)
        k: previous 20 frames (-20)
        l: next frame (+1)
        i: next 20 frames (+20)

    :return: no return, only display the video
    """ 

    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        print('Error, couldn t open the video')
        return

    frame_count = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    current_frame = frame

    scaling_factor = 0.4  # Adjust the scaling factor as needed

    while True:
        cap.set(cv2.CAP_PROP_POS_FRAMES, current_frame)
        ret, frame = cap.read()
        if not ret:
            break

        # Resize the frame with the scaling factor
        height, width, _ = frame.shape
        new_width = int(width * scaling_factor)
        new_height = int(height * scaling_factor)
        resized_frame = cv2.resize(frame, (new_width, new_height))

        #cv2.putText(resized_frame, f'Frame: {current_frame}/{frame_count}', (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 0, 0), 2) #Print frame number in black
        cv2.putText(resized_frame, f'Frame: {current_frame}/{frame_count}', (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 1, (255, 255, 255), 2) #Print frame number in white
        # print(resized_frame.shape)
        cv2.imshow('Frame', resized_frame)

        key = cv2.waitKey(0) & 0xFF

        if key == ord('q'):
            break
        elif key == ord('p'):
            cv2.waitKey(-1)
        elif key == ord('j'):  # Left arrow key
            current_frame = max(current_frame - 1, 0)
        elif key == ord('l'):  # Right arrow key
            current_frame = min(current_frame + 1, frame_count - 1)
        elif key == ord('k'):  # Right arrow key
            current_frame = max(current_frame - 20, 0)
        elif key == ord('i'):  # Right arrow key
            current_frame = min(current_frame + 20, frame_count - 1)
            
    cap.release()
    cv2.destroyAllWindows()

def filter_data(data, chunks):

    '''
    Removes the event that happend in the outlier chunks
    
    :argument data:     The event array
    :argument chunks:   The frame chunk from which to remove the events
    
    :return: The array of event without the events in chunks
    '''

    filtered_data = [value for value in data if not any(start <= value <= end for start, end in chunks)]
    return filtered_data
    
def angle_between_degrees(v1, v2):
    '''
    Gets the angle in degrees between two vectors using their dot product
    '''
    v1_u = v1 / np.linalg.norm(v1)
    v2_u = v2 / np.linalg.norm(v2)
    dot_product = np.clip(np.dot(v1_u, v2_u), -1.0, 1.0)
    return np.degrees(np.arccos(dot_product))

def extract_cycles(Lfo, Lfs, Rfo, Rfs, invalid_chunk, sampling_frequency):
    """
    Extract valid gait cycles based on foot strike (fs) and foot off (fo) events.

    Parameters:
    - Lfo: list or array of left foot off timestamps
    - Lfs: list or array of left foot strike timestamps
    - Rfo: list or array of right foot off timestamps
    - Rfs: list or array of right foot strike timestamps
    - invalid_chunk: list of (timestamp, _) tuples indicating times during turning or in which the patient is off-field to exclude

    Returns:
    - left_cycles: list of tuples (start, foot_off, end) for left gait cycles
    - right_cycles: list of tuples (start, foot_off, end) for right gait cycles
    """

    left_cycles = []
    right_cycles = []

    min_time_cycle = 5 * sampling_frequency / 30    # Minimum allowed cycle duration
    max_time_cycle = 100 * sampling_frequency / 30    # Maximum allowed cycle duration

    # Extract left gait cycles
    for i in range(len(Lfs) - 1):
        start = Lfs[i]
        end = Lfs[i + 1]
        duration = end - start

        if min_time_cycle < duration < max_time_cycle:
            # Sanity check to exclude cycles that coincide with an invalid_chunk
            overlaps = [s for s, _ in invalid_chunk if start <= s <= end]
            if overlaps:
                continue

            LFO_in_cycle = [val for val in Lfo if start < val < end]
            if len(LFO_in_cycle) == 1:
                left_cycles.append((start, LFO_in_cycle[0], end))
            else:
                print('Skipped left cycle due to incorrect foot off count')

    print(f"{len(left_cycles)} Left gait cycles")

    # Extract right gait cycles
    for i in range(len(Rfs) - 1):
        start = Rfs[i]
        end = Rfs[i + 1]
        duration = end - start

        if min_time_cycle < duration < max_time_cycle:
            overlaps = [s for s, _ in invalid_chunk if start <= s <= end]
            if overlaps:
                continue

            RFO_in_cycle = [val for val in Rfo if start < val < end]
            if len(RFO_in_cycle) == 1:
                right_cycles.append((start, RFO_in_cycle[0], end))
            else:
                print('Skipped right cycle due to incorrect foot off count')

    print(f"{len(right_cycles)} Right gait cycles")

    return left_cycles, right_cycles

def get_gravity(data, NOSE, HIP):
    """
    Return the gravity vector. It is defined as the vector pointing from the nose coordinate to the mid-hip (pelvic center) coordinate

    :param data: numpy array of all the joint positions over time [times, joint, dimension]

    :return: a  numpy array with the gravity vector (unitary)
    """
    nose_height = np.mean(data[:, NOSE, 2]) #Extract z coordinate of the nose position
    hip_height = np.mean(data[:, HIP, 2]) #Extract z coordinate of the hip position

    if np.abs(nose_height - hip_height) < 50:
        print('Z axis is not matching gravity direction, need to repeat the reconstruction step')
        sys.exit()

    if (nose_height - hip_height) < 0:
        return np.array([0, 0, 1])

    return np.array([0, 0, -1])

def get_direction(left_hip, right_hip, gravity):
    """
    Gets the direction and sagittal vectors at anytime. The sagittal is calculated as the difference between the hips, projected onto the horizontal plane (by ignoring the vertical offset). 
    The forward is calculated as the vector perpendicular to the gravity and the sagittal (thus the cross product between them).

    The direction will tell us which is the dimension that indicates the forward direction of the movement. It will either be 0 or 1 since dimension 2 is the z axis (the gravity axis).

    :param left_hip:    left hip position over time [frames, dimensions]
    :param right_hip:   right hip position over time [frames, dimensions]
    :param gravity:     gravity vector

    :return: two numpy array containing for every frame the direction and sagittal vector respectively (always normalised)
    """

    sagital = np.array(left_hip - right_hip) #Defined from right to left hip such that the forward vector using the cross-product is in the direction in which the patient is walking
    sagital[:, 2] = 0 #Project into the horizontal plane
    sagital = sagital.astype(np.float64)
    sagital = sagital / np.linalg.norm(sagital, axis=1)[:, np.newaxis] #Make unitary

    forward = []

    for j in range(len(sagital)):
        vec = np.cross(gravity, sagital[j, :])
        forward.append(vec / np.linalg.norm(vec))
    
    forward = np.array(forward)
    sagital = np.array(sagital)

    # Check whether dimension 0 or dimension 1 better aligns with the forward vector
    direction_counter_save = []

    for dimension in range(2):
        counter = 0
        for frame in range(forward.shape[0]):
            if (forward[frame, dimension] > 0.9) or (forward[frame, dimension] < -0.9):
                counter += 1

        direction_counter_save.append(counter)
    
    if direction_counter_save[0] > direction_counter_save[1]:
        direction = 0
    else:
        direction = 1

    return forward, sagital, direction

def get_vel_acc(positions, sampling_frequency):
    """
    Compute the velocity and acceleration of all joints 

    :param positions:           body joint positions data [frames, joints, dimensions]
    :param sampling_frequency:  sampling frequency of the video
    :param smoothing:           number of frame to smooth on

    :return: two array ontaining the velocity and acceleration of each body joint (same format than positions instance)
    """

    # Calculate time interval between samples
    if len(positions.shape) != 3:
        print('There was an error in the reconstruction. The joints positions data are not 3D.\n')
        sys.exit()
    dt = 1 / sampling_frequency
    positions = positions.astype(np.float64)

    # Calculate velocity
    velocity = np.gradient(positions, dt, axis=0)

    # Calculate acceleration
    acceleration = np.gradient(velocity, dt, axis=0)

    return np.abs(velocity), np.abs(acceleration)

def project_vectors_onto_plane(vectors_to_project, vector1, vector2):
    """
    Given a vector, gives its projection into a plane defined by two other vectors

    :param vectors_to_project:  the vetor we want to project
    :param vector1:             first vector constituting the plane
    :param vector2:             second vector constituting the plane

    :return: the projected vector
    """

    # Calculate the normal vector of the plane
    normal = np.cross(vector1, vector2)
    # Calculate the magnitude of the normal vector
    n_norm = np.sqrt(np.sum(normal**2, axis=1, keepdims=True))
    # Calculate the projection of vectors_to_project onto the plane
    proj_of_u_on_n = (np.sum(vectors_to_project * normal, axis=1, keepdims=True) / n_norm**2) * normal
    # Subtract the projection from the original vectors to get the projection onto the plane
    projected_vectors = vectors_to_project - proj_of_u_on_n
    
    return projected_vectors

def extract_angle(point1, point2, point3):
    '''
    Computes the angle (in degrees) at point2 formed by point1-point2-point3 for each frame.

    :param point1: Array of first points (e.g., joint A) over time.
    :param point2: Array of middle points (joint where angle is measured).
    :param point3: Array of third points (e.g., joint B) over time.

    :return:       Array of angles in degrees for each frame.
    '''

    # Vectors from point2 to point1 and point3
    vector1 = np.array(point1) - np.array(point2)
    vector2 = np.array(point3) - np.array(point2)

    angles = []
    for i in range(len(vector1)):
        # Compute angle using dot product formula
        dot_product = np.dot(vector1[i], vector2[i])
        norm_product = np.linalg.norm(vector1[i]) * np.linalg.norm(vector2[i])
        cosine_angle = dot_product / norm_product
        angles.append(np.degrees(np.arccos(cosine_angle)))

    return np.array(angles)

def get_elevation_angle(prox, dist, gravity, forward):
    """
    Gets the elevation angle from two points in the forward direction. 
    For clarification purposes, the shoulder elevation angle refers to the angle that you create by lifting the arm towards the front, with 90º being the extended arm towards the front.

    :param dist:        the distal body joint (end of the vector)
    :param prox:        the proximal body joint (base of the vector)
    :param gravity:     the gravity vector
    :param forward:     the forward vectors

    :return: the elevation angle over time
    """

    array1 = np.array(dist - prox)
    g = np.tile(gravity, (len(array1), 1))
    array1 = project_vectors_onto_plane(array1, g, forward)
    assert array1.shape == forward.shape, "Arrays must have the same shape"
    # Calculate dot product for each pair of vectors
    dot_products = np.sum(array1 * forward, axis=1)

    # Calculate magnitudes of each vector
    magnitudes1 = np.linalg.norm(array1, axis=1)
    magnitudes2 = np.linalg.norm(forward, axis=1)

    # Calculate cosine of the angle using dot products and magnitudes
    cos_theta = dot_products / (magnitudes1 * magnitudes2)

    # Clip cos_theta to [-1, 1] to avoid numerical errors
    cos_theta = np.clip(cos_theta, -1.0, 1.0)

    # Calculate angle in radians using arccosine
    angles_rad = np.arccos(cos_theta)

    # Convert angle to degrees and account for the complementary angle by subtracting 90º. This way, the relaxed arm facing down will be 0º
    angles_deg = -1 * (np.degrees(angles_rad) - 90)

    # Adjust for sign criteria, with positive angles moving from the floor towards the person's front and negative signs towards the back
    for i in range(len(angles_deg)):
        if np.sign(array1[i, 2]) !=  np.sign(gravity[2]):
            if angles_deg[i] < 0:
                angles_deg[i] = -180 - angles_deg[i]
            else:
                angles_deg[i] = 180 - angles_deg[i]

    return angles_deg 

def get_coronal_angle(left, right, gravity):
    """
    Gets the coronal angle from two points (typicaly hips or shoulder).
    It computes the angle from a vector in a coronal plane (thus, a vector we previously defined to be the sagittal vector) and the horizon to check for asymmetry. This way, the angle is computed against the gravity vector and then subtracted 90º.

    :param left:        the left body joint
    :param right:       the right body joint to analyse
    :param gravity:     the gravity vector

    :return: the coronal angle over time
    """

    array1 = np.array(left - right)
    array2 = np.tile(gravity, (len(array1), 1))

    assert array1.shape == array2.shape, "Arrays must have the same shape"
    # Calculate dot product for each pair of vectors
    dot_products = np.sum(array1 * array2, axis=1)

    # Calculate magnitudes of each vector
    magnitudes1 = np.linalg.norm(array1, axis=1)
    magnitudes2 = np.linalg.norm(array2, axis=1)

    # Calculate cosine of the angle using dot products and magnitudes
    cos_theta = dot_products / (magnitudes1 * magnitudes2)

    # Calculate angle in radians using arccosine
    angles_rad = np.arccos(cos_theta)

    # Substract 90º. This way, if the two hips or shoulders are at the same height, meaning there is no asymmetry, the angle will be 0º
    angles_deg = np.degrees(angles_rad) - 90

    return angles_deg

def get_elevation_cor_angle(prox, dist, gravity, sagital):
    """
    Gets the elevation angle from two points in the coronal plane. For example, the arms in cross position will indicate a 90º
    
    :param dist:        the distal body joint (end of the vector)
    :param prox:        the proximal body joint (base of the vector)
    :param gravity:     the gravity vector
    :param sagital:     the sagittal vectors

    :return: the coronal elevation angle over time
    """

    ## if the arm goes really up can be a problem, then do this (not normally happening in walk scenario)

    angle = get_elevation_angle(prox, dist, gravity, sagital)
    for i in range(len(angle)):
        if angle[i] < -135:
            angle[i] += 360

    return angle

def get_horizontal_angle(prox, dist, forward, sagital):
    """
    Gets the angle of the vector formed by prox and dist with the forward direction in the horizontal plane

    :param dist:        the distal body joint (end of the vector)
    :param prox:        the proximal body joint (base of the vector)
    :param gravity:     the gravity vector
    :param forward:     the forward vectors

    :return: the elevation angle over time
    """

    array1 = np.array(dist - prox)
    array1 = project_vectors_onto_plane(array1, forward, sagital)

    assert array1.shape == sagital.shape, "Arrays must have the same shape"
    # Calculate dot product for each pair of vectors
    dot_products = np.sum(array1 * forward, axis=1)

    # Calculate magnitudes of each vector
    magnitudes1 = np.linalg.norm(array1, axis=1)
    magnitudes2 = np.linalg.norm(forward, axis=1)

    # Calculate cosine of the angle using dot products and magnitudes
    cos_theta = dot_products / (magnitudes1 * magnitudes2)

    # Clip cos_theta to [-1, 1] to avoid numerical errors
    cos_theta = np.clip(cos_theta, -1.0, 1.0)

    # Calculate angle in radians using arccosine
    angles_rad = np.arccos(cos_theta)

    # Convert angle to degrees
    angles_deg = np.degrees(angles_rad)
    dot_products_sagital = np.sum(array1 * sagital, axis=1)

    for i in range(len(angles_deg)):
        if dot_products_sagital[i] < 0:
            angles_deg[i] = - angles_deg[i]

    return angles_deg

def get_vel_acc_ang_elv(values, sampling_frequency, smoothing=5):
    """
    for each frame (timpoint), set the derivative of the angle to the value of the preceeding and following chunks

    :param data:                all angle values over time [frames, angle]
    :param sampling_frequency:  sampling frequency of the video
    :param smoothing:           number of frame to smooth on

    :return: angular velocities and acceleration at any time in a numpy array (same format than values instance)
    """

    # Calculate time interval between samples
    if len(values.shape) != 2:
        print('The position array must be 2 dimensional, there was an error in the angle computation.\n')
        sys.exit()
    dt = 1 / sampling_frequency
    values = values.astype(np.float64)

    # Calculate velocity
    velocity = np.gradient(values, dt, axis=1)

    # Calculate acceleration
    acceleration = np.gradient(velocity, dt, axis=1)

    return np.abs(velocity), np.abs(acceleration)

def get_stance_off(start, strike, end, contra_off, contra_strike):
    """
    Gets the stance of ipsi and contra foot during the cycle, for cycle delimitated by off events

    :param start:           start of the cycle
    :param strike:          foot strike of the cycle
    :param end:             end of the cycle
    :param contra_off:      contra foot off during the cycle
    :param contra_strike:   contra foot strike during the cycle

    :return: for each side, and array of containing 0 for no stance and 1 for stance.
    """

    skip = False
    ipsi_stance = np.zeros(end - start)
    contra_stance = np.zeros(end - start)
    duration = len(ipsi_stance)

    #Set a 1 in the positions of ipsilateral foot touching the ground (after the strike)
    for i in range(duration):
        if i >= (strike - start):
            ipsi_stance[i] = 1

    if len(contra_off) == 0:
        return ipsi_stance, np.ones(end - start), skip

    
    co = contra_off[0] #Moment of off event for the contralateral foot
    lenn = len(contra_strike) #Events of strike of contralateral foot

    if lenn == 0:
        #If there were no strike events, the contralateral foot was already in stance from the start
        for i in range(duration):
            if i < (co - start):
                contra_stance[i] = 1

    elif lenn == 1:
        if contra_strike[0] > co:
            #If strike happened after the off event, the contralateral foot was in stance up to the off event and after the strike
            for i in range(duration):
                if (i < (co - start)) or (i >= (contra_strike[0] - start)):
                    contra_stance[i] = 1
        
        elif contra_strike[0] < co:
            #If the strike event happened before the off event, the contralateral foot was in stance phase just between the strike and the off event
            for i in range(duration):
                if (i < (co - start)) and (i >= (contra_strike[0] - start)):
                    contra_stance[i] = 1

        else:
            contra_stance = np.ones(end - start)
            contra_stance[(co - start -1):(co - start + 1)] = 0
            print('strike and off at the same time:: problem! made only contra stance', start, strike, end, contra_off, contra_strike, contra_stance, ipsi_stance)
    
    elif lenn == 2:
        if (contra_strike[0] >= co):
            #If the two strike events happened after the off event, there must have been another off event in between strike events. We will just consider the last strike event 
            if (i < (co - start)) or (i >= (contra_strike[1] - start)):
                    contra_stance[i] = 1

        elif (contra_strike[1] <= co):
            #This would mean a previous off event in between the strike events was not detected so this cycle will be skipped
            skip = True
        
        else:
            for i in range(duration):
                if ((i < (co - start)) and (i >= (contra_strike[0] - start))) or (i >= (contra_strike[1] - start)):
                    contra_stance[i] = 1

    elif lenn > 2:
        print('Too much contralateral off events for the given ipsilateral cycle, this cycle will be skipped', len(contra_strike))
        skip = True
    
    return ipsi_stance, contra_stance, skip

def get_stance(start, off, end, contra_off, contra_strike):
    """
    Gets the stance of ipsi and contra foot during the cycle, for cycle delimitated by strike events

    :param start:           start of the cycle
    :param off:             foot off of the cycle
    :param end:             end of the cycle
    :param contra_off:      contra foot off during the cycle
    :param contra_strike:   contra foot strike

    :return: for each side, and array of containing 0 for no stance and 1 for stance.
    """

    skip = False
    ipsi_stance = np.zeros(end - start)
    contra_stance = np.zeros(end - start)
    duration = len(ipsi_stance)

    for i in range(duration):
        if i < (off - start):
            ipsi_stance[i] = 1

    if len(contra_strike) == 0:
        return ipsi_stance, np.ones(end - start), skip

    cs = contra_strike[0]
    lenn = len(contra_off)

    if lenn == 0:
        for i in range(duration):
            if i >= (cs - start):
                contra_stance[i] = 1

    if lenn == 1:
        if contra_off[0] > cs:

            for i in range(duration):
                if (i >= (cs - start)) and (i < (contra_off[0] - start)):
                    contra_stance[i] = 1
        
        elif contra_off[0] < cs:

            for i in range(duration):
                if (i >= (cs - start)) or (i < (contra_off[0] - start)):
                    contra_stance[i] = 1
        else:
            contra_stance = np.ones(end - start)
            contra_stance[(cs - start -1):(cs - start + 1)] = 0
            print('Strike and off at the same time: problem! made only contra stance', start, off, end, contra_off, contra_strike, contra_stance, ipsi_stance)
    
    if lenn == 2:
        if (contra_off[0] >= cs) or (contra_off[1] <= cs):
            print('ERROR: not possible off/strike in contra leg strike', contra_off[0], cs, contra_off[1])
            skip = True
        else:
            for i in range(duration):
                if ((i >= (cs - start)) and (i < (contra_off[1] - start))) or (i < (contra_off[0] - start)):
                    contra_stance[i] = 1

    elif lenn > 2:
        print('problème: a lot too much contra off, skip', len(contra_off))
        skip = True
    
    return ipsi_stance, contra_stance, skip

def get_cycle_features(cycle, ipsi_stance, contra_stance, foot, foot_contra, heel, hip, gravity, forward, off):
    """
    Gets step features

    :param cycle:           the cycle timers
    :param ipsi_stance:     strike of ipsi foot
    :param contra_strike:   strike of contra foot
    :param foot:            ipsi ankle positions 
    :param foot_contra:     contra ankle positions
    :param heel:            ipsi heel positions
    :param hip:             ipsi hip positions
    :param gravity:         the gravity vector
    :param forward:         the forward vectors

    :return: an array containing the step parameters
    """
    start, mid, end = cycle
    time = end - start
    swing_time = np.sum(ipsi_stance == 0)
    stance_time = np.sum(ipsi_stance == 1)
    prop_stance = stance_time / time
    prop_swing = swing_time / time
    #step_time = np.sum((ipsi_stance == 1) & (contra_stance == 0)) #This way of calculating the step time is just computing the time the contralateral foot is in the air
    
    #Step time = time between one foot's initial contact and the contralateral foot's initial contact. 
    #We will therefore compute the strike events for both foot
    if off=='off':
        #We are in the case were the gait cycles are defined between off events
        ipsi_strike = mid-start
    else:
        #We are in the case were the gait cycles are defined between strike events
        ipsi_strike = 0

    contra_strike = np.where((contra_stance[1:] == 1) & (contra_stance[:-1] == 0))[0] + 1 #Define strike as the transition from swing to stance (a 0 to 1 transition in the stance vector)
    future_contra = contra_strike[contra_strike > ipsi_strike] #Check the contralateral strike closer to the first ipsilateral strike detected
    past_contra = contra_strike[contra_strike < ipsi_strike]

    if len(future_contra) > 0:
        #Normal case, consider future contralateral strike
        step_time = future_contra[0] - ipsi_strike
    elif len(past_contra) > 0:
        #Sometimes when we have gait cycles delimited by 'off', consider the previous contralateral strike if it exists
        step_time = ipsi_strike - past_contra[-1]
    elif np.all(contra_stance == 1):
        #Contralateral leg always in stance (could be in PD patients not lifting the contralateral leg) fallback to full cycle duration
        step_time = end - start
    elif len(np.where((contra_stance[1:] == 0) & (contra_stance[:-1] == 1))[0] + 1) > 0:
        #The contralateral leg starts with a stance and then goes to swing but we don't see the strike event. In this case, just consider the contralateral index 0 as a fake strike
        step_time = ipsi_strike
    else:
        # No valid strike — skip or flag
        step_time = np.nan

    forward = normalize(np.mean(forward[start:end], axis=0).reshape(1, -1), norm='l2').flatten()
    sag = np.cross(gravity, forward)

    double_stance_time = np.sum((ipsi_stance == 1) & (contra_stance == 1))
    prop_double = double_stance_time / time

    assert abs(prop_stance + prop_swing - 1) <= 0.005
    
    #step_len = np.abs(np.dot((foot[end] - foot[start]), forward)) / height
    step_len = np.abs(np.dot((foot[end] - foot[start]), forward))

    timer = end
    if off:
        #We want to compare the relative difference with respect to the other foot at the end of the ipsilateral step. Thus, if we start the cycle with an off event, the contralateral foot position 
        #to consider is the one before performing the ipsilateral step (since then the contralateral foot will produce another step).
        timer = start
    #step_relative_len = np.abs(np.dot((foot[end] - foot_contra[timer]), forward)) / height
    step_relative_len = np.abs(np.dot((foot[end] - foot_contra[timer]), forward))

    tot_traj = 0
    for i in range(time):
        tot_traj += np.linalg.norm(foot[start+i+1] - foot[start+i])
    #foot_traj = tot_traj / height
    foot_traj = tot_traj

    #step_height = (np.max(foot[start:end, vertical]) - np.min(foot[start:end, vertical])) / height
    #heel_height = (np.max(heel[start:end, vertical]) - np.min(heel[start:end, vertical])) / height
    #hip_height = np.max(hip[start:end, vertical]) - np.min(hip[start:end, vertical]) / height
    vertical = 2
    step_height = (np.max(foot[start:end, vertical]) - np.min(foot[start:end, vertical]))
    heel_height = (np.max(heel[start:end, vertical]) - np.min(heel[start:end, vertical]))
    hip_height = np.max(hip[start:end, vertical]) - np.min(hip[start:end, vertical])

    projections = np.dot(foot[start:end], sag)
    step_lateral_amp = np.max(projections) - np.min(projections)
    #step_lateral_amp = np.max(projections) - np.min(projections)/height

    return [time, swing_time, stance_time, step_time, double_stance_time, prop_double, prop_stance, prop_swing, step_len,
             step_relative_len, foot_traj, step_height, heel_height, hip_height, step_lateral_amp]

def get_ang_features(data, vel, start, end):
    """
    Gets the feature related to an angle over time

    :param data:        the angle data over time
    :param vel:         angle velocity over time
    :param start:       starting frame of cycle
    :param end:         ending frame of cycle

    :return: max/mean/min of the angle and max velocity
    """

    instance_return = []
    for i in range(len(data)):
        ang_cycle = data[i, start:end]
        vel_angl = vel[i, start:end]
        instance_return.extend([np.max(ang_cycle), np.min(ang_cycle), (np.max(ang_cycle) - np.min(ang_cycle)), np.max(vel_angl)])
    
    instance_return = np.array(instance_return)

    return instance_return

def get_planar_cov(hip_ang, kne_ang, ank_ang, start, end, forward, gravity):
    """
    Get the planar covariance of the lower limb

    :param hip_ang:         ipsi hip angle over time
    :param kne_ang:         ipsi knee angle over time
    :param ank_ang:         ipsi ankle angle over time
    :param start:           starting frame of cycle
    :param end:             ending frame of cycle
    :param forward:         the forward vectors
    :param gravity:         the gravity vector

    :return: explained variance of PCA 0 an 1, and correlation of PC3 with the gravity, forward and sagittal vectors
    """

    pca = PCA(n_components=3)
    f = np.sum(forward[start:end], axis=0)
    f = f / np.linalg.norm(f)
    data = np.array([hip_ang[start:end], kne_ang[start:end], ank_ang[start:end]])
    pca.fit(np.transpose(data))

    output = [pca.explained_variance_ratio_[0]]
    output.append(pca.explained_variance_ratio_[1])
    output.append(np.degrees(np.arccos(np.dot(pca.components_[2], np.cross(f, gravity)))))
    output.append(np.degrees(np.arccos(np.dot(pca.components_[2], f))))
    output.append(np.degrees(np.arccos(np.dot(pca.components_[2], gravity))))

    return np.array(output)

def get_cross_cov(data1, data2, start, end):
    """
    Gets the maximal cross correlation between two angles

    :param data1:       First angle to correlate
    :param data2:       Second angle to correlate
    :param start:       starting frame of cycle
    :param end:         end frame of cycle

    :return: The maximal cross correlation and the corresponding lag in percent of the cycle
    """

    a = resample(data1[start:end], 100)
    b = resample(data2[start:end], 100)

    ma = np.mean(a)
    mb = np.mean(b)
    sa = np.std(a) * np.sqrt(len(a) - 1)
    sb = np.std(b) * np.sqrt(len(b) - 1)
    
    a = (a - ma) / sa  # normalization
    b = (b - mb) / sb  # normalization
    
    lowest_val_init = -150000
    max_val = lowest_val_init
    lag = 0
    for k in range(len(b)):

        cov = np.abs(np.dot(a, b))
        if cov > max_val:
            max_val = cov
            lag = k

        b = np.roll(b, 1)  # circular shift
    if lag > 75:
        lag -= 100

    return np.array([cov, lag])

def get_stability_v2(Lshoulder, Rshoulder, Lhip, Rhip, Nose, start, end, stance, contra_stance, sagital, frontal, gravity, is_left):
    """
    Gets the stability/balance measurements

    :param Lshoulder:       ipsi shoulder position over time
    :param Rshoulder:       contra shoulder position over time
    :param Lhip:            ipsi hip position over time
    :param Rhip:            ipsi hip position over time
    :param Nose:            nose position over time
    :param start:           starting frame of cycle
    :param end:             ending frame of cycle
    :param stance:          ipsi stance during cycle
    :param contra_stance:   contra stance during cycle
    :param sagital:         the sagittal vectors
    :param frontal:         the forward vectors
    :param gravity:         the gravity vector
    :param is_left:         cycle side

    :return: an array containing trunk and head stability during the cycle
    """

    if is_left:
        #Need to define the sagittal vector appropriately for the body reference system, since pelvic rotation due to the le used for the gait cycle might affect the analysis
        sagital = (-1 * sagital)

    #Mean frontal and sagital vectors
    F = np.mean(frontal[start:end, :], axis=0)
    S = np.mean(sagital[start:end, :], axis=0)

    #Define the points and vectors of interest
    trunk_vector = ((Lshoulder[start:end] + Rshoulder[start:end]) / 2) - ((Lhip[start:end] + Rhip[start:end]) / 2)
    trunk_vector = trunk_vector / np.linalg.norm(trunk_vector, axis=1)[:, np.newaxis]
    head_vector = Nose[start:end] - ((Lshoulder[start:end] + Rshoulder[start:end]) / 2)
    head_vector = head_vector / np.linalg.norm(head_vector, axis=1)[:, np.newaxis]

    mass_center = ((Lshoulder[start:end] + Rshoulder[start:end] + Lhip[start:end] + Rhip[start:end]) / 4)
    #head_center = (((Lshoulder[start:end] + Rshoulder[start:end]) / 2)  + Nose[start:end]) / 2
    head_center = Nose[start:end] #From a previous version in MATLAB


    #Might need to better define the center of mass
    new_array = np.expand_dims(mass_center, axis=1) #This is done since we need to add here a new dimension indicating the number of joints (1) so this will be reformat from (n_frames, 3) to (n_frames, 1, 3)
    mass_center_vel, _ = get_vel_acc(new_array, 30)
    mass_center_vel = mass_center_vel[:, 0, :] #Go back to removing the additional dimension

    mass_center_vel = np.abs(mass_center_vel)
    mean_mass_center_vel_vert = np.mean(mass_center_vel[:, 2])
    std_mass_center_vel_vert = np.std(mass_center_vel[:, 2])
    max_mass_center_vel_vert = np.max(mass_center_vel[:, 2])

    #Express in new reference system, note that we are not using here a simple rotation matrix multiplication since the basis defined by [S, F, gravity] is not necessarily orthonormal since the vectors were computed as the average for the cycle
    mass_center_BRF = np.zeros_like(mass_center)
    for i in range(mass_center.shape[0]):
        mass_center_BRF[i, :] = np.linalg.solve([S, F, gravity], mass_center[i, :])
    
    head_center_BRF = np.zeros_like(head_center)
    for i in range(head_center.shape[0]):
        head_center_BRF[i, :] = np.linalg.solve([S, F, gravity], head_center[i, :])
    
    Len_trunk_travel_rot = np.diff(mass_center_BRF[:, [0, 2]], axis=0)
    #Len_trunk_travel_rot = np.sum(np.linalg.norm(Len_trunk_travel_rot, axis=1)) / height
    #trunk_lat_amp_rot = (np.max(mass_center_BRF[:, 0]) - np.min(mass_center_BRF[:, 0])) / height
    #trunk_vert_amp_rot = (np.max(mass_center_BRF[:, 2]) - np.min(mass_center_BRF[:, 2])) / height
    Len_trunk_travel_rot = np.sum(np.linalg.norm(Len_trunk_travel_rot, axis=1)) 
    trunk_lat_amp_rot = (np.max(mass_center_BRF[:, 0]) - np.min(mass_center_BRF[:, 0])) 
    trunk_vert_amp_rot = (np.max(mass_center_BRF[:, 2]) - np.min(mass_center_BRF[:, 2])) 


    Len_head_travel_rot = np.diff(head_center_BRF[:, [0, 2]], axis=0)
    #Len_head_travel_rot = np.sum(np.linalg.norm(Len_head_travel_rot, axis=1)) / height
    #head_lat_amp_rot = (np.max(head_center_BRF[:, 0]) - np.min(head_center_BRF[:, 0])) / height
    #head_vert_amp_rot = (np.max(head_center_BRF[:, 2]) - np.min(head_center_BRF[:, 2])) / height
    Len_head_travel_rot = np.sum(np.linalg.norm(Len_head_travel_rot, axis=1))
    head_lat_amp_rot = (np.max(head_center_BRF[:, 0]) - np.min(head_center_BRF[:, 0])) 
    head_vert_amp_rot = (np.max(head_center_BRF[:, 2]) - np.min(head_center_BRF[:, 2]))

    #Getting the composant of vector in the axis
    gravity = np.tile(gravity, ((end - start), 1))
    v_vertical_trunk = np.sum(gravity * trunk_vector, axis=1)
    v_forward_trunk = np.sum(frontal[start:end] * trunk_vector, axis=1)
    v_sagital_trunk = np.sum(sagital[start:end] * trunk_vector, axis=1)

    v_vertical_head = np.sum(gravity * head_vector, axis=1)
    v_forward_head = np.sum(frontal[start:end] * head_vector, axis=1)
    v_sagital_head = np.sum(sagital[start:end] * head_vector, axis=1)

    #Calculating parameter of interest for the trunk
    rollangle = np.arctan2(v_sagital_trunk, (-v_vertical_trunk)) * 180 / math.pi #Side-to-side tilt
    tiltangle = np.arctan2(v_forward_trunk, (-v_vertical_trunk)) * 180 / math.pi

    roll_2stance = rollangle[(stance == 1) & (contra_stance == 1)]

    trunk_mean_roll_2stance = 0
    if len(roll_2stance) > 0:
        trunk_mean_roll_2stance = np.mean(roll_2stance)

    max_roll_trunk_1stance = np.max(np.abs(rollangle[stance == 1]))
    amp_roll_trunk_1stance = np.abs(np.max(rollangle[stance == 1]) - np.min(rollangle[stance == 1]))

    max_roll_trunk_swing = np.max(np.abs(rollangle[contra_stance == 1]))
    amp_roll_trunk_swing = np.abs(np.max(rollangle[contra_stance == 1]) - np.min(rollangle[contra_stance == 1]))

    tilt_2stance = tiltangle[(stance == 1) & (contra_stance == 1)]

    trunk_mean_tilt_2stance = 0
    if len(tilt_2stance) > 0:
        trunk_mean_tilt_2stance = np.mean(tilt_2stance)

    max_tilt_trunk_1stance = np.max(np.abs(tiltangle[stance == 1]))
    amp_tilt_trunk_1stance = np.abs(np.max(tiltangle[stance == 1]) - np.min(tiltangle[stance == 1]))

    max_tilt_trunk_swing = np.max(np.abs(tiltangle[contra_stance == 1]))
    amp_tilt_trunk_swing = np.abs(np.max(tiltangle[contra_stance == 1]) - np.min(tiltangle[contra_stance == 1]))

    #Repeat calculation of angles but for the head
    rollangle = np.arctan2(v_sagital_head, (-v_vertical_head)) * 180 / math.pi
    tiltangle = np.arctan2(v_forward_head, (-v_vertical_head)) * 180 / math.pi

    roll_2stance = rollangle[(stance == 1) & (contra_stance == 1)]

    head_mean_roll_2stance = 0
    if len(roll_2stance) > 0:
        head_mean_roll_2stance = np.mean(roll_2stance)

    max_roll_head_1stance = np.max(np.abs(rollangle[stance == 1]))
    amp_roll_head_1stance = np.abs(np.max(rollangle[stance == 1]) - np.min(rollangle[stance == 1]))

    max_roll_head_swing = np.max(np.abs(rollangle[contra_stance == 1]))
    amp_roll_head_swing = np.abs(np.max(rollangle[contra_stance == 1]) - np.min(rollangle[contra_stance == 1]))

    tilt_2stance = tiltangle[(stance == 1) & (contra_stance == 1)]

    head_mean_tilt_2stance = 0
    if len(tilt_2stance) > 0:
        head_mean_tilt_2stance = np.mean(tilt_2stance)

    max_tilt_head_1stance = np.max(np.abs(tiltangle[stance == 1]))
    amp_tilt_head_1stance = np.abs(np.max(tiltangle[stance == 1]) - np.min(tiltangle[stance == 1]))

    max_tilt_head_swing = np.max(np.abs(tiltangle[contra_stance == 1]))
    amp_tilt_head_swing = np.abs(np.max(tiltangle[contra_stance == 1]) - np.min(tiltangle[contra_stance == 1]))


    return np.array([Len_trunk_travel_rot,
                    trunk_lat_amp_rot,
                    trunk_vert_amp_rot,
                    trunk_mean_roll_2stance,
                    max_roll_trunk_1stance,
                    amp_roll_trunk_1stance,
                    max_roll_trunk_swing,
                    amp_roll_trunk_swing,
                    trunk_mean_tilt_2stance,
                    max_tilt_trunk_1stance,
                    amp_tilt_trunk_1stance,
                    max_tilt_trunk_swing,
                    amp_tilt_trunk_swing,
                    Len_head_travel_rot,
                    head_lat_amp_rot,
                    head_vert_amp_rot,
                    head_mean_roll_2stance,
                    max_roll_head_1stance,
                    amp_roll_head_1stance,
                    max_roll_head_swing,
                    amp_roll_head_swing,
                    head_mean_tilt_2stance,
                    max_tilt_head_1stance,
                    amp_tilt_head_1stance,
                    max_tilt_head_swing,
                    amp_tilt_head_swing,
                    mean_mass_center_vel_vert,
                    std_mass_center_vel_vert,
                    max_mass_center_vel_vert
                    ])

def get_fatigue(start, end, total):
    """
    Get the time of the cycle in the video, in value and percentage

    :param start:       starting frame of the cycle
    :param end:         ending frame of the cycle
    :param total:       number of frame in the video

    :return: the mean of the cycle time and the percentage of the video it happend
    """
    Mean = (start + end) / 2
    return np.array([Mean, (Mean / total)])

def get_pause_time(turn, reference):
    """
    Gets the time the patient takes to reinitiate the movement after the turn

    :param still:           an array containing the time chunk during patient's turn
    :param reference:       mid hip position as stable reference

    :return: The time that the patient takes to turn
    """

    output = [(end - start) for (start, end) in turn]
    _, END = turn[-1]
    if (len(reference) - END) > 10:
        #This will check if after the last turn, the movement was reinitiated or not
        return output
    else: 
        output.pop()
        return output

def get_deviation_and_speed(turns, reference, sagital, forward):
    """
    Gets the deviation parameters and speed of the crossing (compares before and after a turn)

    :param turns:       the turn chunks
    :param reference:   mid hip point over time
    :param sagital:     the sagittal vectors
    :param forward:     the forward vectors

    :return: 3 instances representing the total sagital deviation and fluctuation, and speed, for each cross
    """

    ends = [max(0, (start - 10)) for (start, end) in turns] #Ending frames of walking segments before a turn
    starts = [min(len(reference)-1, (end + 10)) for (start, end) in turns] #Starting frames of walking segments after a turn

    positions_sagital = []
    total_sagital_movements = []
    speed = []

    for i in range(len(ends)):
        displacement = reference[ends[i], :] - reference[starts[i], :]
        displacement_norm = displacement / np.linalg.norm(displacement)
        positions_sagital.append(np.abs(np.dot(sagital, displacement_norm)))

        forw = reference[ends[i], :] - reference[starts[i], :]
        speed.append(np.abs(np.dot(forward, forw) / (ends[i] - starts[i])))

        tsm = 0
        if starts[i] > ends[i]:
            for j in range(ends[i], starts[i] - 1):
                move = reference[j + 1, :] - reference[j, :]
                tsm += np.abs(np.dot(sagital, move))
            displacement_norm = np.linalg.norm(reference[starts[i], :] - reference[ends[i], :])
            tsm = tsm / displacement_norm if displacement_norm > 1e-6 else 0
        else:
            tsm = 0
        total_sagital_movements.append(tsm)
    
    return positions_sagital, total_sagital_movements, speed




