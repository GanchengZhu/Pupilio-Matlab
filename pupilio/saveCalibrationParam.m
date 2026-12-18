function [success, status] = saveCalibrationParam(trackerHandler, filePath)
%SAVECALIBRATIONPARAM Save current calibration parameters to a binary file (DeepGaze 2.4.7+).
%   [success, status] = saveCalibrationParam(trackerHandler, filePath)
%   Exports the 168-byte calibration blob (e.g. cali.bin) after calibration succeeds.

    success = false;
    status = -1;

    if nargin < 2 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('saveCalibrationParam:invalidInput', 'saveCalibrationParam requires (trackerHandler, filePath)');
    end
    if isstring(filePath)
        if ~isscalar(filePath)
            error('saveCalibrationParam:invalidInput', 'filePath must be a scalar string or char vector');
        end
        filePath = char(filePath);
    end
    if ~ischar(filePath) || isempty(filePath)
        error('saveCalibrationParam:invalidInput', 'filePath must be a non-empty character vector or string');
    end

    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('saveCalibrationParam:libraryNotLoaded', 'Library %s is not loaded', LIB_NAME);
    end

    status = calllib(LIB_NAME, 'pupil_io_save_cali_param', filePath);
    success = (status == 0);
    if ~success
        detail = getLastError(LIB_NAME);
        if ~isempty(detail)
            warning('saveCalibrationParam:failed', '[%s] saveCalibrationParam failed (code %d): %s', LIB_NAME, status, detail);
        end
    end
end
