function [success, trackerHandler] = releaseTracker(trackerHandler)
%RELEASETRACKER Release all tracker resources and unload library.
%   [success, trackerHandler] = releaseTracker(trackerHandler) properly releases
%   native resources, clears MATLAB objects referencing the library, and unloads
%   the library. Returns true if successful, and the updated tracker handle.

    success = false;
    
    % Validate input
    if nargin < 1 || isempty(trackerHandler) || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('releaseTracker:invalidInput', 'Invalid tracker handle');
    end
    
    LIB_NAME = char(trackerHandler.libName);
    MAX_ATTEMPTS = 3;
    RETRY_DELAY = 0.25;
    
    % Early return if library not loaded
    if ~libisloaded(LIB_NAME)
        fprintf('[%s] Library not loaded - nothing to release\n', LIB_NAME);
        if isfield(trackerHandler, 'isInitialized')
            trackerHandler.isInitialized = false;
        end
        if isfield(trackerHandler, 'isSampling')
            trackerHandler.isSampling = false;
        end
        success = true;
        return;
    end
    
    %% Release native tracker resources (if initialized)
    shouldRelease = ~isfield(trackerHandler, 'isInitialized') || trackerHandler.isInitialized;
    if shouldRelease
        pause(0.2); % Brief settle window for active threads
        
        for attempt = 1:MAX_ATTEMPTS
            try
                releaseStatus = calllib(LIB_NAME, 'pupil_io_release');
                if releaseStatus == 0
                    fprintf('[%s] Successfully released internal resources\n', LIB_NAME);
                    break;
                else
                    fprintf('[%s] Release returned code %d (%s) (attempt %d/%d)\n', ...
                            LIB_NAME, releaseStatus, interpretStatus(releaseStatus), attempt, MAX_ATTEMPTS);
                end
            catch ME
                fprintf('[%s] Release error on attempt %d/%d: %s\n', ...
                        LIB_NAME, attempt, MAX_ATTEMPTS, ME.message);
            end
            if attempt < MAX_ATTEMPTS
                pause(RETRY_DELAY);
            end
        end
    end

    %% Clear outstanding MATLAB objects referencing the library
    fprintf('[%s] Clearing outstanding MATLAB objects...\n', LIB_NAME);
    trackerHandler = clearOutstandingObjects(trackerHandler, LIB_NAME);
    
    %% Unload library
    try
        unloadlibrary(LIB_NAME);
        fprintf('[%s] Library unloaded successfully\n', LIB_NAME);
        
        pause(0.2);
        
        if isfield(trackerHandler, 'isInitialized')
            trackerHandler.isInitialized = false;
        end
        if isfield(trackerHandler, 'isSampling')
            trackerHandler.isSampling = false;
        end
        
        success = true;
        
    catch ME
        fprintf('[%s] Unload error: %s\n', LIB_NAME, getReport(ME, 'extended'));
        if isfield(trackerHandler, 'isInitialized')
            trackerHandler.isInitialized = false;
        end
        if isfield(trackerHandler, 'isSampling')
            trackerHandler.isSampling = false;
        end
        fprintf('[%s] FATAL: Library could not be unloaded (outstanding libpointer/libstruct references may still exist).\n', LIB_NAME);
    end
end

%% Helper function
function obj = clearOutstandingObjects(obj, libName)
% Recursively clear all libpointer/libstruct fields from a struct or cell
    
    if isstruct(obj)
        fnames = fieldnames(obj);
        for i = 1:length(fnames)
            field = fnames{i};
            value = obj.(field);
            if isa(value, 'libpointer') || isa(value, 'libstruct')
                fprintf('[%s] Clearing field ''%s''\n', libName, field);
                obj.(field) = [];
            elseif isstruct(value) || iscell(value)
                obj.(field) = clearOutstandingObjects(value, libName);
            end
        end
    elseif iscell(obj)
        for i = 1:numel(obj)
            obj{i} = clearOutstandingObjects(obj{i}, libName);
        end
    end
end
