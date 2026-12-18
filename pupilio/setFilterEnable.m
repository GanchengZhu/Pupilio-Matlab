function [success, status] = setFilterEnable(trackerHandler, enable)
%SETFILTERENABLE Enable or disable gaze smoothing filter for the active session.
%   [success, status] = setFilterEnable(trackerHandler, enable)

    success = false;
    status = int32(-1);

    if nargin < 2 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName') || ...
       ~isfield(trackerHandler, 'isInitialized') || ~trackerHandler.isInitialized
        error('setFilterEnable:invalidInput', 'Initialized trackerHandler and boolean enable flag are required.');
    end

    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('setFilterEnable:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end

    try
        status = int32(calllib(LIB_NAME, 'pupil_io_set_filter_enable', uint8(logical(enable))));
        success = (status == 0);
        if ~success
            detail = getLastError(LIB_NAME);
            if ~isempty(detail)
                warning('setFilterEnable:failed', 'Failed to set filter (status %d): %s', status, detail);
            else
                warning('setFilterEnable:failed', 'Failed to set filter: %s', interpretStatus(status));
            end
        end
    catch ME
        warning('setFilterEnable:exception', 'Error setting filter state: %s', ME.message);
    end
end
