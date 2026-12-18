function [success, trackerHandler] = initializeTracker(config, simulationMode)
%INITIALIZETRACKER Load native Pupilio DLL, apply configuration, and initialize hardware.
%   [success, trackerHandler] = initializeTracker()
%   [success, trackerHandler] = initializeTracker(config)
%   [success, trackerHandler] = initializeTracker(config, simulationMode)

    success = false;
    [libFolder, ~, ~] = fileparts(mfilename('fullpath'));
    pathHeader = fullfile(libFolder, 'lib', 'PupilioET.h');

    SUCCESS_CODE = 0;

    CAMERA_MODE_SYNC_400 = 0;   % 400 Hz
    CAMERA_MODE_SYNC_200 = 3;   % 200 Hz
    HARDWARE_RATES       = [200, 400];   % sync_400 sensor capability

    % --- Config handling ---
    if nargin < 1 || isempty(config)
        config = DefaultConfig();
        fprintf('Using default configuration\n');
    elseif ~isa(config, 'DefaultConfig')
        error('initializeTracker:invalidConfig', ...
              'Configuration must be a DefaultConfig object');
    end

    if nargin >= 2 && ~isempty(simulationMode)
        config.simulation_mode = logical(simulationMode);
    end

    if config.simulation_mode
        LIB_NAME = 'DummyPupilioET';
        pathDll  = fullfile(libFolder, 'lib', 'DummyPupilioET.dll');
    else
        LIB_NAME = 'PupilioET';
        pathDll  = fullfile(libFolder, 'lib', 'PupilioET.dll');
    end

    % Determine the number of calibration targets to allocate.
    % Mirrors the Python binding: cali_mode = 0 (NO_CALI) gets a 2-point-sized
    % placeholder because the native call ignores the buffer when mode = 0 but
    % still requires a valid, non-empty pointer.
    if config.cali_mode == 0
        caliPointCount = 2;
    else
        caliPointCount = double(config.cali_mode);
    end

    trackerHandler = struct( ...
        'config',          config, ...
        'libName',         LIB_NAME, ...
        'caliPoints',      zeros(caliPointCount, 2, 'single'), ...
        'isInitialized',   false, ...
        'isSampling',      false, ...
        'simulationMode',  logical(config.simulation_mode), ...
        'libPath',         pathDll);

    % ===== Load DLL =====
    try
        if ~exist(pathDll, 'file')
            error('initializeTracker:missingDLL', ...
                  'Library not found at: %s', pathDll);
        end
        if ~exist(pathHeader, 'file')
            error('initializeTracker:missingHeader', ...
                  'Header not found at: %s', pathHeader);
        end
        if ~libisloaded(LIB_NAME)
            loadlibrary(pathDll, pathHeader, 'alias', LIB_NAME);
            fprintf('[%s] Library loaded successfully\n', LIB_NAME);
        end
    catch ME
        fprintf('[%s] Load error: %s\n', LIB_NAME, getReport(ME, 'basic'));
        return;
    end

    % ===== Print native library version =====
    try
        libFns = libfunctions(LIB_NAME);
        if any(strcmp(libFns, 'pupil_io_get_version'))
            versionStr = calllib(LIB_NAME, 'pupil_io_get_version');
            if ~isempty(versionStr)
                fprintf('[%s] Native Pupilio Version: %s\n', LIB_NAME, versionStr);
            end
        end
    catch ME
        fprintf('[%s] Could not query version: %s\n', LIB_NAME, ME.message);
    end

    % ===== Configure parameters =====
    try
        trackerHandler.caliPoints = applyTrackerConfig(LIB_NAME, config, caliPointCount);
    catch ME
        fprintf('[%s] Configuration error: %s\n', LIB_NAME, getReport(ME, 'basic'));
        return;
    end

    % ===== Initialize tracker first =====
    % Camera mode is only meaningful AFTER pupil_io_init() has succeeded, so
    % the rate/mode-resolution block runs after init.
    try
        status = calllib(LIB_NAME, 'pupil_io_init');
        if status ~= SUCCESS_CODE
            detail = getLastError(LIB_NAME);
            error('initializeTracker:initFailed', ...
                  'pupil_io_init failed with code %d (%s)%s', ...
                  status, interpretStatus(status), formatDetail(detail));
        end
        trackerHandler.isInitialized = true;

        % ---- Read current camera mode (now meaningful) ----
        [s_c, camera_mode, ~, ~] = getCameraMode(LIB_NAME);
        if ~s_c
            fprintf(['[%s] Warning: could not determine camera mode. ' ...
                     'Keeping config.sampling_rate = %d Hz.\n'], ...
                    LIB_NAME, config.sampling_rate);
            success = true;
            fprintf('[%s] System initialized (camera mode unknown)\n', LIB_NAME);
            return;
        end
        fprintf('[%s] Current camera mode: %d\n', LIB_NAME, camera_mode);

        % ---- Validate / auto-select sampling rate vs HARDWARE ----
        if config.sampling_rate == 0
            config.sampling_rate = HARDWARE_RATES(end);
            fprintf('[%s] Auto-selected sampling rate: %d Hz\n', ...
                    LIB_NAME, config.sampling_rate);
        elseif ~ismember(config.sampling_rate, HARDWARE_RATES)
            fallback_rate = HARDWARE_RATES(end);
            fprintf(['[%s] Warning: requested sampling rate %d Hz is ' ...
                     'not supported by this hardware. Falling back to %d Hz.\n'], ...
                    LIB_NAME, config.sampling_rate, fallback_rate);
            config.sampling_rate = fallback_rate;
        end
        trackerHandler.config.sampling_rate = config.sampling_rate;

        % ---- Apply rate; if 400 Hz fails, fall back to 200 Hz ----
        while true
            try
                if config.sampling_rate == 400
                    target_mode = CAMERA_MODE_SYNC_400;
                elseif config.sampling_rate == 200
                    target_mode = CAMERA_MODE_SYNC_200;
                else
                    error('initializeTracker:unsupportedRate', ...
                          'Unsupported sampling_rate: %d', config.sampling_rate);
                end

                if trackerHandler.isInitialized && camera_mode == target_mode
                    fprintf(['[%s] Camera already in requested mode ' ...
                             '(%d Hz) - no switch needed\n'], LIB_NAME, config.sampling_rate);
                    break;
                end

                fprintf(['[%s] Switching camera from mode %d to mode %d ' ...
                         '(%d Hz)...\n'], ...
                        LIB_NAME, camera_mode, target_mode, config.sampling_rate);

                if trackerHandler.isInitialized
                    status = calllib(LIB_NAME, 'pupil_io_release');
                    if status ~= SUCCESS_CODE
                        error('initializeTracker:releaseFailed', ...
                              'Pupilio release failed with code: %d', status);
                    end
                    trackerHandler.isInitialized = false;
                end

                if ~setCameraMode(LIB_NAME, target_mode)
                    error('initializeTracker:setCameraModeFailed', ...
                          'Failed to set camera mode to %d Hz (mode %d)', ...
                          config.sampling_rate, target_mode);
                end

                % Re-apply tracker configuration after release before re-init
                trackerHandler.caliPoints = applyTrackerConfig(LIB_NAME, config, caliPointCount);

                status = calllib(LIB_NAME, 'pupil_io_init');
                if status ~= SUCCESS_CODE
                    detail = getLastError(LIB_NAME);
                    error('initializeTracker:reinitFailed', ...
                          'Pupilio re-init failed with code %d%s', status, formatDetail(detail));
                end
                trackerHandler.isInitialized = true;

                [~, camera_mode, ~, ~] = getCameraMode(LIB_NAME);
                fprintf(['[%s] Changed sample rate to %d Hz ' ...
                         '(mode %d) and re-inited the tracker\n'], ...
                        LIB_NAME, config.sampling_rate, camera_mode);
                break;

            catch ME
                try
                    if trackerHandler.isInitialized
                        calllib(LIB_NAME, 'pupil_io_release');
                        trackerHandler.isInitialized = false;
                    end
                catch
                end

                if config.sampling_rate == 400
                    fprintf(['[%s] 400 Hz initialization failed: %s. ' ...
                             'Falling back to 200 Hz.\n'], LIB_NAME, ME.message);
                    config.sampling_rate = 200;
                    trackerHandler.config.sampling_rate = 200;

                    try
                        trackerHandler.caliPoints = applyTrackerConfig(LIB_NAME, config, caliPointCount);
                        status = calllib(LIB_NAME, 'pupil_io_init');
                        if status == SUCCESS_CODE
                            trackerHandler.isInitialized = true;
                            [~, camera_mode, ~, ~] = getCameraMode(LIB_NAME);
                            fprintf(['[%s] Recovered device after 400 Hz ' ...
                                     'failure; current camera mode: %d\n'], ...
                                    LIB_NAME, camera_mode);

                            if camera_mode == CAMERA_MODE_SYNC_200
                                fprintf(['[%s] Device is already in native ' ...
                                         '200 Hz mode; accepting without ' ...
                                         'setCameraMode()\n'], LIB_NAME);
                                break;
                            end
                        end
                    catch recoverME
                        fprintf('[%s] Recovery re-init failed: %s\n', ...
                                LIB_NAME, recoverME.message);
                    end

                    continue;
                end

                rethrow(ME);
            end
        end

        success = true;
        fprintf('[%s] System initialized successfully at %d Hz\n', ...
                LIB_NAME, config.sampling_rate);

    catch ME
        % Avoid leaking a half-initialized native session on failure
        if trackerHandler.isInitialized
            try
                calllib(LIB_NAME, 'pupil_io_release');
            catch
            end
            trackerHandler.isInitialized = false;
        end
        fprintf('[%s] Initialization error: %s\n', ...
                LIB_NAME, getReport(ME, 'basic'));
    end
end

% ------------------------------------------------------------------------
function caliPoints = applyTrackerConfig(LIB_NAME, config, caliPointCount)
    SUCCESS_CODE = 0;

    rc = calllib(LIB_NAME, 'pupil_io_set_look_ahead', int32(config.look_ahead));
    if rc ~= SUCCESS_CODE
        warning('initializeTracker:setLookAheadFailed', ...
            '[%s] pupil_io_set_look_ahead(%d) returned %d (%s)', ...
            LIB_NAME, config.look_ahead, rc, interpretStatus(rc));
    end

    rc = calllib(LIB_NAME, 'pupil_io_set_eye_mode', int32(config.active_eye));
    if rc ~= SUCCESS_CODE
        warning('initializeTracker:setEyeModeFailed', ...
            '[%s] pupil_io_set_eye_mode(%d) returned %d (%s)', ...
            LIB_NAME, config.active_eye, rc, interpretStatus(rc));
    end

    rc = calllib(LIB_NAME, 'pupil_io_set_kappa_filter', int32(config.enable_kappa_verification));
    if rc ~= SUCCESS_CODE
        warning('initializeTracker:setKappaFilterFailed', ...
            '[%s] pupil_io_set_kappa_filter(%d) returned %d (%s)', ...
            LIB_NAME, int32(config.enable_kappa_verification), rc, interpretStatus(rc));
    end

    caliBuf = zeros(caliPointCount * 2, 1, 'single');
    caliPtr = libpointer('singlePtr', caliBuf);
    rc = calllib(LIB_NAME, 'pupil_io_set_cali_mode', int32(config.cali_mode), caliPtr);
    if rc ~= SUCCESS_CODE
        clear caliPtr;
        error('initializeTracker:setCaliModeFailed', ...
            'pupil_io_set_cali_mode(%d) failed with code %d (%s)', ...
            config.cali_mode, rc, interpretStatus(rc));
    end
    caliPoints = reshape(caliPtr.Value, [2, caliPointCount])';
    clear caliPtr;

    if config.enable_debug_logging
        logDir = ensureLogDirectoryExists(config.log_directory);
        rc = calllib(LIB_NAME, 'pupil_io_set_log', int32(1), logDir);
        if rc == SUCCESS_CODE
            fprintf('[%s] Debug logging enabled at: %s\n', LIB_NAME, logDir);
        else
            warning('initializeTracker:setLogFailed', ...
                '[%s] pupil_io_set_log(1, "%s") returned %d (%s)', ...
                LIB_NAME, logDir, rc, interpretStatus(rc));
        end
    end

    if isprop(config, 'cali_param_path') && ~isempty(config.cali_param_path)
        paramPath = char(config.cali_param_path);
        if exist(paramPath, 'file')
            if any(strcmp(libfunctions(LIB_NAME), 'pupil_io_load_cali_param'))
                rc = calllib(LIB_NAME, 'pupil_io_load_cali_param', paramPath);
                if rc == SUCCESS_CODE
                    fprintf('[%s] Loaded calibration parameters from: %s\n', LIB_NAME, paramPath);
                else
                    warning('initializeTracker:loadCaliParamFailed', ...
                        '[%s] pupil_io_load_cali_param("%s") returned %d%s', ...
                        LIB_NAME, paramPath, rc, formatDetail(getLastError(LIB_NAME)));
                end
            else
                warning('initializeTracker:loadCaliParamUnsupported', ...
                    '[%s] Loaded DLL does not export pupil_io_load_cali_param.', LIB_NAME);
            end
        else
            warning('initializeTracker:caliParamNotFound', ...
                '[%s] cali_param_path not found: %s', LIB_NAME, paramPath);
        end
    end
end

function suffix = formatDetail(detail)
    if isempty(detail)
        suffix = '';
    else
        suffix = [' - ' detail];
    end
end
