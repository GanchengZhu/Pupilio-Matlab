% Copyright (c) 2025 Hangzhou DeepGaze Science & Technology Ltd.
% All rights reserved.
%
% PROPRIETARY SOFTWARE LICENSE
% 
% This software and documentation are the proprietary property of Hangzhou 
% DeepGaze Science & Technology Ltd ("DeepGaze"). Unauthorized reproduction,
% distribution, or use is strictly prohibited without express written 
% permission from DeepGaze.
%
% LICENSE RESTRICTIONS:
% 1. This software is licensed for use only by authorized licensees of DeepGaze.
% 2. No redistribution or derivative works are permitted in any form.
% 3. No reverse engineering, decompilation, or disassembly is permitted.
% 4. No commercial use outside of DeepGaze-authorized applications is permitted.
%
% DISCLAIMER:
% THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND, EITHER 
% EXPRESSED OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE IMPLIED WARRANTIES 
% OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE. IN NO EVENT SHALL 
% DEEPGAZE OR ITS CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
% SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
% PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
% OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
% WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT ARISING IN ANY WAY OUT OF
% THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
%
% --------------------------------------------------------------------------
% CALIBRATION DEMONSTRATION
% 
% This file demonstrates the configuration and execution of the eye tracking
% calibration process using DeepGaze technology.
%
% Authors: 
%   Zhiguo Wang, Gancheng Zhu
%   Hangzhou DeepGaze Science & Technology Ltd.
%   Contact: mianwangming@gmail.com
% --------------------------------------------------------------------------


function [status, trackerHandler] = createSession(trackerHandler, session_name)
% CREATESESSION Creates a new eye tracking sampling session.
%
% Inputs:
%   trackerHandler - Structure returned by initializeTracker
%   session_name   - Non-empty string/char session identifier
%
% Outputs:
%   status         - PupilioReturn code (0 = PUPILIO_ET_SUCCESS, non-zero = error;
%                    negative values indicate wrapper-level validation/load failures:
%                    -1 library not loaded, -2 invalid input, -3 calllib failure, -4 unexpected)
%   trackerHandler - Updated tracker handle (config.session_name updated)
%
% Example:
%   status = createSession(tracker, 'test_session_1');

    status = -4;
    LIB_NAME = '';
    sessionNameDisplay = '<unspecified>';
    
    try
        %% Input Validation
        if nargin < 2
            status = -2;
            error('createSession:invalidInput', 'Not enough input arguments');
        end
        
        if ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
            status = -2;
            error('createSession:invalidInput', 'trackerHandler must be a struct containing libName');
        end

        if isfield(trackerHandler, 'isInitialized') && ~trackerHandler.isInitialized
            status = -2;
            error('createSession:notInitialized', 'Tracker is not initialized');
        end

        if isstring(session_name)
            if ~isscalar(session_name)
                status = -2;
                error('createSession:invalidInput', 'session_name must be a scalar string or char vector');
            end
            session_name = char(session_name);
        end
        
        if ~ischar(session_name) || isempty(strtrim(session_name))
            status = -2;
            error('createSession:invalidInput', 'session_name must be a non-empty string');
        end
        sessionNameDisplay = session_name;
        LIB_NAME = char(trackerHandler.libName);
        
        %% Library State Check
        if ~libisloaded(LIB_NAME)
            status = -1;
            error('createSession:libraryNotLoaded', 'Library %s is not loaded', LIB_NAME);
        end
        
        %% Attempt Session Creation
        try
            rc = calllib(LIB_NAME, 'pupil_io_create_session', session_name);
        catch libErr
            status = -3;
            error('createSession:callFailed', 'Library call failed: %s', libErr.message);
        end

        if ~isnumeric(rc)
            status = -3;
            error('createSession:invalidReturn', 'Invalid status code returned from library');
        end

        status = double(rc);
        if status == 0
            % Update Configuration only when session creation succeeded
            if isfield(trackerHandler, 'config') && ~isempty(trackerHandler.config)
                trackerHandler.config.session_name = session_name;
            else
                trackerHandler.config = struct('session_name', session_name);
            end
            fprintf('[%s] Created session "%s" successfully\n', LIB_NAME, session_name);
        else
            detail = getLastError(LIB_NAME);
            if ~isempty(detail)
                warning('createSession:failed', ...
                    '[%s] Failed to create session "%s" (code %d): %s', ...
                    LIB_NAME, session_name, status, detail);
            else
                warning('createSession:failed', ...
                    '[%s] Failed to create session "%s": %s', ...
                    LIB_NAME, session_name, interpretStatus(status));
            end
        end
        
    catch finalErr
        switch status
            case -1
                errMsg = sprintf('Library %s not loaded', LIB_NAME);
            case -2
                errMsg = 'Invalid input parameters';
            case -3
                errMsg = 'Library function failed';
            otherwise
                errMsg = 'Unexpected error occurred';
        end
        
        fprintf('[ERROR] Failed to create session "%s": %s\n', sessionNameDisplay, errMsg);
        fprintf('Error details: %s\n', finalErr.message);
    end
end