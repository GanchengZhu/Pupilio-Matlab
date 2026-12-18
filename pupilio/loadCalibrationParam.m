function [success, status] = loadCalibrationParam(trackerHandler, filePath)
%LOADCALIBRATIONPARAM Load previously saved calibration parameters from file (DeepGaze 2.4.7+).
%   [success, status] = loadCalibrationParam(trackerHandler, filePath)
%   Injects a saved calibration blob (e.g. cali.bin) to skip recalibration.
%   Recommended to call after setting calibration mode and before pupil_io_init.

    success = false;
    status = -1;

    if nargin < 2 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('loadCalibrationParam:invalidInput', 'loadCalibrationParam requires (trackerHandler, filePath)');
    end
    if isstring(filePath)
        if ~isscalar(filePath)
            error('loadCalibrationParam:invalidInput', 'filePath must be a scalar string or char vector');
        end
        filePath = char(filePath);
    end
    if ~ischar(filePath) || isempty(filePath)
        error('loadCalibrationParam:invalidInput', 'filePath must be a non-empty character vector or string');
    end

    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('loadCalibrationParam:libraryNotLoaded', 'Library %s is not loaded', LIB_NAME);
    end

    status = calllib(LIB_NAME, 'pupil_io_load_cali_param', filePath);
    success = (status == 0);
    if ~success
        detail = getLastError(LIB_NAME);
        if ~isempty(detail)
            warning('loadCalibrationParam:failed', '[%s] loadCalibrationParam failed (code %d): %s', LIB_NAME, status, detail);
        end
    end
end
