function errMsg = getLastError(trackerOrLibName)
%GETLASTERROR Retrieve the most recent detailed error message from the native DLL.
%   errMsg = getLastError(trackerHandler)
%   errMsg = getLastError(libName)

    errMsg = '';
    if nargin < 1 || isempty(trackerOrLibName)
        return;
    end

    if isstruct(trackerOrLibName) && isfield(trackerOrLibName, 'libName')
        libName = char(trackerOrLibName.libName);
    elseif ischar(trackerOrLibName) || isstring(trackerOrLibName)
        libName = char(trackerOrLibName);
    else
        return;
    end

    if ~libisloaded(libName)
        return;
    end

    try
        if any(strcmp(libfunctions(libName), 'pupil_io_get_last_error'))
            raw = calllib(libName, 'pupil_io_get_last_error');
            if ~isempty(raw)
                errMsg = char(raw);
            end
        end
    catch
        errMsg = '';
    end
end
