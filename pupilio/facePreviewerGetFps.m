function fps = facePreviewerGetFps(trackerHandler)
%FACEPREVIEWERGETFPS Query current target frame rate of the UDP face previewer.
%   fps = facePreviewerGetFps(trackerHandler)
%   Returns -1 if previewer is not initialized or API is unavailable.

    fps = int32(-1);

    if nargin < 1 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('facePreviewerGetFps:invalidInput', 'Valid trackerHandler is required.');
    end

    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('facePreviewerGetFps:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end
    if ~any(strcmp(libfunctions(LIB_NAME), 'pupil_io_previewer_get_fps'))
        warning('facePreviewerGetFps:unsupported', ...
            'Loaded library %s does not export pupil_io_previewer_get_fps.', LIB_NAME);
        return;
    end

    fps = int32(calllib(LIB_NAME, 'pupil_io_previewer_get_fps'));
end
