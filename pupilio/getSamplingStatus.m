function [success, isSampling] = getSamplingStatus(trackerHandler)
%GETSAMPLINGSTATUS Check if the eye tracker is currently sampling data
%   [success, isSampling] = getSamplingStatus(trackerHandler)
%
%   Input:
%       trackerHandler - Struct returned by initializeTracker
%   Output:
%       success        - True if status was successfully obtained (logical)
%       isSampling     - True if tracker is currently sampling (logical)

    success = false;
    isSampling = false;
    
    if nargin < 1 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('getSamplingStatus:invalidInput', 'Invalid or uninitialized tracker handle');
    end
    
    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        warning('getSamplingStatus:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
        return;
    end
    
    SUCCESS = 0;
    
    try
        % Native signature: int pupil_io_sampling_status(bool* status)
        % C++ bool is 1 byte; PupilioET.h declares uint8_t* -> uint8Ptr.
        statusPtr = libpointer('uint8Ptr', uint8(0));
        returnCode = calllib(LIB_NAME, 'pupil_io_sampling_status', statusPtr);
        
        if returnCode == SUCCESS
            statusValue = statusPtr.Value;
            success = true;
            isSampling = (statusValue ~= 0);
        elseif returnCode == 9
            % PUPILIO_ET_FAILED is returned when no session exists yet;
            % treat gracefully without noisy stack trace.
            isSampling = false;
        else
            warning('getSamplingStatus:failed', ...
                '[%s] pupil_io_sampling_status returned %d (%s)', ...
                LIB_NAME, returnCode, interpretStatus(returnCode));
        end
        
        clear statusPtr;
        
    catch ME
        fprintf('Error checking sampling status: %s\n', ME.message);
    end
end
