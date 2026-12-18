function status = facePreviewerInit(tracker, udp_address, port, draw_preview_annotation, target_fps)
%FACEPREVIEWERINIT Initialize the UDP face previewer stream.
%   status = facePreviewerInit(tracker, udp_address, port)
%   status = facePreviewerInit(tracker, udp_address, port, draw_preview_annotation)
%   status = facePreviewerInit(tracker, udp_address, port, draw_preview_annotation, target_fps)

    if nargin < 4 || isempty(draw_preview_annotation)
        draw_preview_annotation = true;
    end
    if nargin < 3
        error('facePreviewerInit:invalidInput', ...
            'facePreviewerInit requires at least three input arguments (tracker, udp_address, port).');
    end
    
    if ~isstruct(tracker) || ~isfield(tracker, 'libName')
        error('facePreviewerInit:invalidInput', 'tracker must be a struct with libName field.');
    end
    
    LIB_NAME = char(tracker.libName);
    if ~libisloaded(LIB_NAME)
        error('facePreviewerInit:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end

    if isstring(udp_address)
        if ~isscalar(udp_address)
            error('facePreviewerInit:invalidAddress', 'udp_address must be a scalar string or char vector.');
        end
        udp_address = char(udp_address);
    end
    if ~ischar(udp_address) || isempty(udp_address)
        error('facePreviewerInit:invalidAddress', 'udp_address must be a non-empty string.');
    end
    
    if ~isnumeric(port) || ~isscalar(port) || ~isfinite(port) || port < 1 || port > 65535 || mod(port, 1) ~= 0
        error('facePreviewerInit:invalidPort', 'port must be an integer between 1 and 65535.');
    end

    drawFlag = uint8(logical(draw_preview_annotation));
    useExtended = (nargin >= 5) && ~isempty(target_fps) && ...
                  any(strcmp(libfunctions(LIB_NAME), 'pupil_io_previewer_init_ex'));

    try
        if useExtended
            if ~isnumeric(target_fps) || ~isscalar(target_fps) || ~isfinite(target_fps)
                error('facePreviewerInit:invalidFps', 'target_fps must be a finite numeric scalar.');
            end
            status = calllib(LIB_NAME, 'pupil_io_previewer_init_ex', ...
                udp_address, int32(port), drawFlag, int32(round(target_fps)));
        else
            status = calllib(LIB_NAME, 'pupil_io_previewer_init', ...
                udp_address, int32(port), drawFlag);
        end
    catch ME
        error('facePreviewerInit:callFailed', ...
            'Failed to initialize previewer: %s\nEnsure the UDP address and port are correct.', ME.message);
    end
    
    if status == 0
        fprintf('[%s] Previewer initialized successfully on %s:%d\n', LIB_NAME, udp_address, int32(port));
    else
        detail = getLastError(LIB_NAME);
        if ~isempty(detail)
            warning('facePreviewerInit:failed', ...
                '[%s] Previewer initialization failed (code %d): %s', LIB_NAME, status, detail);
        else
            warning('facePreviewerInit:failed', ...
                '[%s] Previewer initialization failed: %s', LIB_NAME, interpretStatus(status));
        end
    end
end
