function [tracker, caliPoints] = setCalibrationMode(tracker, mode, caliPointsIn)
    %SETCALIBRATIONMODE Switch the tracker's calibration mode at runtime.
    %   Mirrors pupil_io_set_cali_mode(int mode, float* cali_points).
    %
    %   [tracker, caliPoints] = setCalibrationMode(tracker, mode)
    %   [tracker, caliPoints] = setCalibrationMode(tracker, mode, caliPointsIn)
    LIB_NAME = tracker.libName;
    SUCCESS_CODE = 0;

    modeInt = int32(mode);
    if modeInt == 0
        expectedLen = 4; % Non-empty dummy buffer required by native DLL
    elseif modeInt > 0
        expectedLen = double(modeInt) * 2;
    else
        error('setCalibrationMode: invalid calibration mode %d', modeInt);
    end

    if nargin >= 3 && ~isempty(caliPointsIn)
        flatPoints = single(caliPointsIn(:)');
        if numel(flatPoints) < expectedLen
            error('setCalibrationMode: caliPoints buffer too small for mode %d (expected >= %d floats, got %d)', ...
                modeInt, expectedLen, numel(flatPoints));
        end
        caliBuf = flatPoints(1:expectedLen);
    else
        caliBuf = single(zeros(1, expectedLen));
    end

    caliPtr = libpointer('singlePtr', caliBuf);
    rc = calllib(LIB_NAME, 'pupil_io_set_cali_mode', modeInt, caliPtr);
    if rc ~= SUCCESS_CODE
        clear caliPtr;
        error('setCalibrationMode(%d) failed with code %d', modeInt, rc);
    end

    rawOut = caliPtr.Value;
    clear caliPtr;

    caliPoints = reshape(rawOut(1:expectedLen), 2, [])';
    tracker.caliPoints = caliPoints;
    if isfield(tracker, 'config') && ~isempty(tracker.config)
        tracker.config.cali_mode = modeInt;
    end
end
