function unitestOfflineSimulation()
%UNITESTOFFLINESIMULATION Headless end-to-end smoke test using DummyPupilioET.dll.
%   Exercises DefaultConfig, CalibrationMode, ET_ReturnCode, Calculator,
%   interpretStatus, and the full native lifecycle without hardware or PTB.

    fprintf('=== Pupilio-Matlab Offline Simulation Test ===\n');

    % 1. Config, paths, localization & enums
    cfg = DefaultConfig();
    cfg.validatePaths();
    for lang = {'zh', 'en', 'fr', 'es', 'jp', 'ko', 'zh-CN', 'zh-TW', 'en-US'}
        cfg.lang = lang{1};
    end
    cfg.lang = 'en-US';
    cfg.cali_mode = 9;
    cfg.cali_mode = 5;
    cfg.cali_mode = 2;
    cfg.simulation_mode = true;
    assert(~cfg.manual_calibration, 'manual_calibration should default to false');
    cfg.manual_calibration = true;
    assert(cfg.manual_calibration);
    cfg.manual_calibration = false;

    assert(CalibrationMode.fromInteger(9) == CalibrationMode.NINE_POINTS);
    assert(CalibrationMode.NINE_POINTS.isStandardMode());
    assert(~CalibrationMode.NO_CALI.isStandardMode());
    assert(int32(ET_ReturnCode.ET_NOT_CALIBRATED) == 5);
    assert(int32(ET_ReturnCode.ET_BAD_CALI_DATA) == 6);
    assert(int32(ET_ReturnCode.ET_EXCEPTION) == 10);
    assert(~isempty(interpretStatus(0)));
    assert(~isempty(interpretStatus(5)));
    assert(~isempty(interpretStatus(6)));
    assert(~isempty(interpretStatus(9)));

    % 2. Calculator double-precision check (no int32 truncation)
    calc = Calculator(int32(2560), int32(1440), 34.13, 19.32);
    assert(abs(calc.pixels_per_cm_width - (2560 / 34.13)) < 1e-6);
    assert(isnan(calc.error([0, 0], [10, 10], 0)));
    ang = calc.error([960, 540], [960, 540], 60);
    assert(abs(ang) < 1e-9);

    % 3. Initialize in simulation mode (DummyPupilioET.dll)
    tracker = [];
    tmpDir = tempname;
    mkdir(tmpDir);
    cleanupDir = onCleanup(@() rmdir(tmpDir, 's'));
    try
        [ok, tracker] = initializeTracker(cfg, true);
        assert(ok && tracker.isInitialized, 'initializeTracker(simulation) failed');

        [sdkVer, wrapVer, verOk] = getVersionString(tracker);
        assert(verOk && ~isempty(sdkVer) && ~isempty(wrapVer));

        [camOk, camMode, lRoi, rRoi] = getCameraMode(tracker);
        assert(camOk && numel(lRoi) == 4 && numel(rRoi) == 4);
        rates = querySupportSamplingRate(tracker);
        assert(~isempty(rates));
        fprintf('Camera mode=%d, supported rates=%s\n', camMode, mat2str(rates));

        % 4. Calibration mode switching (0, 2, 5, 9) & recalibration boolean polarity
        for mode = [0, 2, 5, 9]
            [tracker, pts] = setCalibrationMode(tracker, mode);
            if mode == 0
                assert(size(pts, 1) == 2 && size(pts, 2) == 2);
            else
                assert(size(pts, 1) == mode && size(pts, 2) == 2);
            end
        end
        [recalOk, recalStatus] = trackerCalibrationInit(tracker);
        assert(recalOk && recalStatus == 0, 'trackerCalibrationInit returned false on success');

        % 4b. Arbitrary-order calibration via DummyPupilioET.dll (point 1 -> point 0)
        [tracker, ~] = setCalibrationMode(tracker, 2);
        [recalOk, ~] = trackerCalibrationInit(tracker);
        assert(recalOk);
        for k = 1:99
            assert(getCalibrationStatus(tracker, 1) == int32(ET_ReturnCode.ET_CALI_CONTINUE));
        end
        assert(getCalibrationStatus(tracker, 1) == int32(ET_ReturnCode.ET_CALI_NEXT_POINT));
        % Repeating already-completed point must not resample
        assert(getCalibrationStatus(tracker, 1) == int32(ET_ReturnCode.ET_CALI_NEXT_POINT));
        for k = 1:99
            assert(getCalibrationStatus(tracker, 0) == int32(ET_ReturnCode.ET_CALI_CONTINUE));
        end
        assert(getCalibrationStatus(tracker, 0) == int32(ET_ReturnCode.ET_SUCCESS));
        [recalOk, ~] = trackerCalibrationInit(tracker);
        assert(recalOk);

        % 5. DeepGaze 2.4.7+ calibration persistence
        caliBin = fullfile(tmpDir, 'cali_test.bin');
        [saveCaliOk, ~] = saveCalibrationParam(tracker, caliBin);
        assert(saveCaliOk && exist(caliBin, 'file') == 2, 'saveCalibrationParam failed');
        [loadCaliOk, ~] = loadCalibrationParam(tracker, caliBin);
        assert(loadCaliOk, 'loadCalibrationParam failed');

        % 6. Session, sampling status (1-byte bool ABI), triggers, gaze, save
        [sessStatus, tracker] = createSession(tracker, 'sim_unit_test');
        assert(sessStatus == 0, 'createSession failed with code %d', sessStatus);

        [statOk, isSamp] = getSamplingStatus(tracker);
        assert(statOk && ~isSamp, 'Expected isSampling == false before startSampling');

        [startOk, ~, tracker] = startSampling(tracker);
        assert(startOk, 'startSampling failed');
        [statOk, isSamp] = getSamplingStatus(tracker);
        assert(statOk && isSamp, 'Expected isSampling == true after startSampling');

        assert(sendTrigger(tracker, 42), 'sendTrigger failed');
        pause(0.15);

        [gOk, gL, gR, gB, gTs] = estimateGaze(tracker);
        assert(gOk && numel(gL) == 14 && numel(gR) == 14 && numel(gB) == 10 && isscalar(gTs));

        [gfOk, gFull, gfTs] = estimateGazeFull(tracker);
        assert(gfOk && numel(gFull) == 38 && isscalar(gfTs));

        [cgOk, cL, cR, cB] = getCurrentGaze(tracker);
        assert(cgOk && numel(cL) == 3 && numel(cR) == 3 && numel(cB) == 3);

        [fpStatus, eyePos] = getFacePosition(tracker);
        assert(fpStatus == 0 && numel(eyePos) == 3);

        [stopOk, tracker] = stopSampling(tracker);
        assert(stopOk, 'stopSampling failed');
        [statOk, isSamp] = getSamplingStatus(tracker);
        assert(statOk && ~isSamp, 'Expected isSampling == false after stopSampling');

        csvPath = fullfile(tmpDir, 'sim_recording.csv');
        assert(saveDataTo(tracker, csvPath), 'saveDataTo failed');
        assert(exist(csvPath, 'file') == 2);

        % 7. Previewer init/fps/start/stop & filter toggle
        assert(facePreviewerInit(tracker, '127.0.0.1', 5012, true, 30) == 0);
        assert(facePreviewerSetFps(tracker, 25));
        assert(facePreviewerGetFps(tracker) == 25);
        assert(facePreviewerStart(tracker) == 0);
        assert(facePreviewerStop(tracker) == 0);
        assert(setFilterEnable(tracker, true));

        % 8. Release
        [relOk, tracker] = releaseTracker(tracker);
        assert(relOk && ~tracker.isInitialized);
    catch ME
        if ~isempty(tracker)
            try
                releaseTracker(tracker);
            catch
            end
        end
        rethrow(ME);
    end

    clear cleanupDir;
    fprintf('=== ALL OFFLINE SIMULATION CHECKS PASSED ===\n');
end
