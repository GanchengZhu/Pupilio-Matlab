function [success, status] = eventDetection(trackerHandler, dataPath, outputDir, whichEye, minimumDuration, dispersionThreshold)
%EVENTDETECTION Run offline I-DT fixation/saccade/blink event detection on recorded CSV data.
%   [success, status] = eventDetection(trackerHandler, dataPath, outputDir, whichEye, minimumDuration, dispersionThreshold)

    success = false;
    status = int32(-1);
    
    if nargin < 6 || isempty(dispersionThreshold)
        dispersionThreshold = 1.0;
    end
    if nargin < 5 || isempty(minimumDuration)
        minimumDuration = 30;
    end
    if nargin < 4 || isempty(whichEye)
        whichEye = 'bino';
    end
    
    if nargin < 3 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('eventDetection:invalidInput', 'Valid trackerHandler, dataPath, and outputDir are required.');
    end

    if isstring(dataPath),  dataPath  = char(dataPath);  end
    if isstring(outputDir), outputDir = char(outputDir); end
    if isstring(whichEye),  whichEye  = char(whichEye);  end

    if ~ischar(dataPath) || isempty(dataPath)
        error('eventDetection:invalidInput', 'dataPath must be a non-empty string or char vector.');
    end
    if ~ischar(outputDir) || isempty(outputDir)
        error('eventDetection:invalidInput', 'outputDir must be a non-empty string or char vector.');
    end
    if ~ischar(whichEye) || ~any(strcmp(whichEye, {'left', 'right', 'bino'}))
        error('eventDetection:invalidEye', 'whichEye must be ''left'', ''right'', or ''bino''.');
    end
    if ~isnumeric(minimumDuration) || ~isscalar(minimumDuration) || minimumDuration <= 0
        error('eventDetection:invalidDuration', 'minimumDuration must be a positive scalar.');
    end
    if ~isnumeric(dispersionThreshold) || ~isscalar(dispersionThreshold) || ~isfinite(dispersionThreshold) || dispersionThreshold <= 0
        error('eventDetection:invalidThreshold', 'dispersionThreshold must be a finite positive scalar.');
    end
    
    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('eventDetection:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end

    SUCCESS_CODE = 0;
    
    try
        status = int32(calllib(LIB_NAME, 'pupil_io_event_detection', ...
            dataPath, outputDir, whichEye, int32(minimumDuration), single(dispersionThreshold)));
        if status == SUCCESS_CODE
            success = true;
        else
            detail = getLastError(LIB_NAME);
            if ~isempty(detail)
                warning('eventDetection:failed', '[%s] Event detection failed (status %d): %s', LIB_NAME, status, detail);
            else
                warning('eventDetection:failed', '[%s] Event detection failed: %s', LIB_NAME, interpretStatus(status));
            end
        end
    catch ME
        fprintf('Event detection error: %s\n', ME.message);
    end
end
