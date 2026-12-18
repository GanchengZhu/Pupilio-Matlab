function success = saveDataTo(trackerHandler, filePath)
%SAVEDATATO Save recorded eye tracking data to file
%   success = saveDataTo(trackerHandler, filePath)
%
%   Input:
%       trackerHandler - Struct returned by initializeTracker
%       filePath       - Full path for output data file (string/char)
%   Output:
%       success        - True if data was successfully saved (logical)

    success = false;
    
    if nargin < 2 || isempty(filePath)
        error('saveDataTo:invalidInput', 'Both trackerHandler and filePath must be provided.');
    end
    
    if ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName') || ...
       ~isfield(trackerHandler, 'isInitialized') || ~trackerHandler.isInitialized
        error('saveDataTo:notInitialized', 'Invalid or uninitialized tracker handle.');
    end

    if isstring(filePath)
        if ~isscalar(filePath)
            error('saveDataTo:invalidInput', 'filePath must be a scalar string or char vector.');
        end
        filePath = char(filePath);
    end
    if ~ischar(filePath) || isempty(strtrim(filePath))
        error('saveDataTo:invalidInput', 'filePath must be a non-empty character vector or string.');
    end
    
    LIB_NAME = char(trackerHandler.libName);
    SUCCESS_CODE = 0;
    fileDir = '';
    fileName = '';
    
    try
        % Verify directory exists or create it
        [fileDir, fileName, fileExt] = fileparts(filePath);
        if ~isempty(fileDir) && ~exist(fileDir, 'dir')
            fprintf('Creating output directory: %s\n', fileDir);
            mkdir(fileDir);
            if ~exist(fileDir, 'dir')
                error('saveDataTo:dirError', 'Failed to create directory: %s', fileDir);
            end
        end
        
        % Default to .csv extension if omitted
        if isempty(fileExt)
            filePath = fullfile(fileDir, [fileName, '.csv']);
            fprintf('No extension provided, defaulting to .csv: %s\n', filePath);
        end
        
        if ~libisloaded(LIB_NAME)
            error('saveDataTo:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
        end
        
        status = calllib(LIB_NAME, 'pupil_io_save_data_to', filePath);
        
        if status == SUCCESS_CODE
            if exist(filePath, 'file')
                success = true;
                fprintf('[%s] Data successfully saved to: %s\n', LIB_NAME, filePath);
            else
                warning('saveDataTo:fileNotFound', ...
                    '[%s] Command succeeded (status %d) but output file not found at: %s', ...
                    LIB_NAME, status, filePath);
                if ~isempty(fileDir) && exist(fileDir, 'dir')
                    files = dir(fileDir);
                    fprintf('Files in directory:\n');
                    for i = 1:length(files)
                        if ~files(i).isdir
                            fprintf('  - %s (modified: %s)\n', files(i).name, files(i).date);
                        end
                    end
                end
            end
        else
            detail = getLastError(LIB_NAME);
            if ~isempty(detail)
                fprintf('[%s] Data save failed (status %d): %s\n', LIB_NAME, status, detail);
            else
                fprintf('[%s] Data save failed (status %d): %s\n', LIB_NAME, status, interpretStatus(status));
            end
        end
        
    catch ME
        fprintf('Error saving eye tracking data: %s\n', ME.message);
        fprintf('Error details:\n');
        fprintf('  - File path: %s\n', filePath);
        fprintf('  - Library: %s\n', LIB_NAME);
        
        if contains(ME.message, 'permission', 'IgnoreCase', true)
            fprintf('> Check write permissions for target directory: %s\n', fileDir);
        elseif contains(ME.message, 'invalid', 'IgnoreCase', true)
            fprintf('> Ensure path uses valid filesystem characters: %s\n', fullfile(fileDir, fileName));
        elseif contains(ME.message, 'loaded', 'IgnoreCase', true)
            fprintf('> Library %s is not loaded. Please initialize tracker first.\n', LIB_NAME);
        end
    end
end
