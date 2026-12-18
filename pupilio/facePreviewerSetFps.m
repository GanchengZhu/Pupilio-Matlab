function [success, status] = facePreviewerSetFps(trackerHandler, fps)
%FACEPREVIEWERSETFPS Set target frame rate for the UDP face previewer stream.
%   [success, status] = facePreviewerSetFps(trackerHandler, fps)
%   fps <= 0 disables rate limiting (pushes every camera frame).

    success = false;
    status = int32(-1);

    if nargin < 2 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('facePreviewerSetFps:invalidInput', 'Valid trackerHandler and numeric fps are required.');
    end
    if ~isnumeric(fps) || ~isscalar(fps) || ~isfinite(fps)
        error('facePreviewerSetFps:invalidFps', 'fps must be a finite numeric scalar.');
    end

    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('facePreviewerSetFps:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end
    if ~any(strcmp(libfunctions(LIB_NAME), 'pupil_io_previewer_set_fps'))
        warning('facePreviewerSetFps:unsupported', ...
            'Loaded library %s does not export pupil_io_previewer_set_fps.', LIB_NAME);
        return;
    end

    status = int32(calllib(LIB_NAME, 'pupil_io_previewer_set_fps', int32(round(fps))));
    success = (status == 0);
    if ~success
        detail = getLastError(LIB_NAME);
        if ~isempty(detail)
            warning('facePreviewerSetFps:failed', 'Failed to set previewer FPS (status %d): %s', status, detail);
        else
            warning('facePreviewerSetFps:failed', 'Failed to set previewer FPS: %s', interpretStatus(status));
        end
    end
end
