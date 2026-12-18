function [success, mode, leftRoi, rightRoi] = getCameraMode(libNameOrTracker)
%GETCAMERAMODE Query active camera mode and left/right sensor ROI rectangles.
%   [success, mode, leftRoi, rightRoi] = getCameraMode(trackerHandler)
%   [success, mode, leftRoi, rightRoi] = getCameraMode(libName)

    success = false;
    mode = int32(0);
    leftRoi = [0, 0, 0, 0];
    rightRoi = [0, 0, 0, 0];
    
    if nargin < 1 || isempty(libNameOrTracker)
        error('getCameraMode:invalidInput', 'Tracker handle or library name must be specified.');
    end

    if isstruct(libNameOrTracker) && isfield(libNameOrTracker, 'libName')
        libName = char(libNameOrTracker.libName);
    elseif ischar(libNameOrTracker) || isstring(libNameOrTracker)
        libName = char(libNameOrTracker);
    else
        error('getCameraMode:invalidInput', 'Input must be a tracker struct with libName or a library name string.');
    end

    if ~libisloaded(libName)
        fprintf('getCameraMode: Library %s is not loaded.\n', libName);
        return;
    end

    SUCCESS_CODE = 0;
    
    try
        modePtr = libpointer('int32Ptr', int32(0));
        leftPtr = libpointer('int32Ptr', int32([0, 0, 0, 0]));
        rightPtr = libpointer('int32Ptr', int32([0, 0, 0, 0]));
        
        status = calllib(libName, 'pupil_io_get_camera_mode', modePtr, leftPtr, rightPtr);
        
        if status == SUCCESS_CODE
            mode = modePtr.Value;
            leftRoi = double(leftPtr.Value);
            rightRoi = double(rightPtr.Value);
            success = true;
        else
            fprintf('getCameraMode: Failed with status %d (%s)\n', status, interpretStatus(status));
        end
        
        clear modePtr leftPtr rightPtr;
        
    catch ME
        fprintf('Error in getCameraMode: %s\n', ME.message);
    end
end
