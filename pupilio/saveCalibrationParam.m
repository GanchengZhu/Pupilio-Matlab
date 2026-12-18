function [success, status] = saveCalibrationParam(trackerHandler, filePath)
%SAVECALIBRATIONPARAM Save current calibration parameters to a binary file (DeepGaze 2.4.7+).
%   [success, status] = saveCalibrationParam(trackerHandler, filePath)
%   Exports the 168-byte calibration blob (e.g. cali.bin) after calibration succeeds.

    success = false;
    status = -1;

    if nargin < 2 || ~isfield(trackerHandler, 'libName')
        error('saveCalibrationParam requires (trackerHandler, filePath)');
    end
    if isstring(filePath)
        filePath = char(filePath);
    end
    if ~ischar(filePath) || isempty(filePath)
        error('filePath must be a non-empty character vector or string');
    end

    LIB_NAME = trackerHandler.libName;
    if ~libisloaded(LIB_NAME)
        error('Library %s is not loaded', LIB_NAME);
    end

    status = calllib(LIB_NAME, 'pupil_io_save_cali_param', filePath);
    success = (status == 0);
end
