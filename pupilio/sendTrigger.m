function success = sendTrigger(trackerHandler, triggerCode)
%SENDTRIGGER Send a trigger code to the eye tracking system
%   success = sendTrigger(trackerHandler, triggerCode)
%
%   Input:
%       trackerHandler - Struct returned by initializeTracker
%       triggerCode    - Non-negative integer trigger code (uint64)
%   Output:
%       success        - True if trigger was successfully sent (logical)
%
%   Example:
%       % Send event marker for trial start (code 10)
%       success = sendTrigger(tracker, 10);
%       if ~success
%           warning('Trigger failed to send');
%       end

    success = false;
    
    if nargin < 2
        error('sendTrigger:invalidInput', 'Both trackerHandler and triggerCode must be provided.');
    end
    
    if ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName') || ...
       ~isfield(trackerHandler, 'isInitialized') || ~trackerHandler.isInitialized
        error('sendTrigger:notInitialized', 'Invalid or uninitialized tracker handle.');
    end

    if ~isnumeric(triggerCode) || ~isscalar(triggerCode) || ~isfinite(triggerCode) || ...
       triggerCode < 0 || triggerCode ~= floor(triggerCode)
        error('sendTrigger:invalidCode', 'triggerCode must be a finite non-negative integer scalar.');
    end
    triggerCode = uint64(triggerCode);
    
    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('sendTrigger:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end

    SUCCESS_CODE = 0;
    
    try
        status = calllib(LIB_NAME, 'pupil_io_send_trigger', triggerCode);
        
        if status == SUCCESS_CODE
            success = true;
        else
            detail = getLastError(LIB_NAME);
            if ~isempty(detail)
                warning('sendTrigger:failed', 'Trigger sending failed (status %d): %s', status, detail);
            else
                warning('sendTrigger:failed', 'Trigger sending failed: %s', interpretStatus(status));
            end
        end
        
    catch ME
        fprintf('Error sending trigger: %s\n', ME.message);
        
        if contains(ME.message, 'could not find the function')
            disp('> Check if the DLL exports pupil_io_send_trigger');
            disp('> Verify function name spelling matches header file');
        end
    end
end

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

