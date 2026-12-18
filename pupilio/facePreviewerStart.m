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


function status = facePreviewerStart(tracker)
% FACEPREVIEWERSTART Starts the eye previewer system
%   status = facePreviewerStart(tracker) starts the initialized eye previewer
%
%   Input:
%     tracker - Struct containing DLL handler information with libName field
%
%   Returns:
%     status - 0 if successful, error code otherwise
%
%   Example:
%     tracker = struct('libName', 'PUPILIO_DLL');
%     status = facePreviewerStart(tracker);

    % Input validation
    if nargin < 1
        error('facePreviewerStart:invalidInput', 'facePreviewerStart requires one input argument.');
    end
    
    if ~isstruct(tracker) || ~isfield(tracker, 'libName')
        error('facePreviewerStart:invalidInput', 'tracker must be a struct with libName field.');
    end
    
    LIB_NAME = char(tracker.libName);
    if ~libisloaded(LIB_NAME)
        error('facePreviewerStart:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end

    % Call the DLL function
    try
        status = calllib(LIB_NAME, 'pupil_io_previewer_start');
    catch ME
        error('facePreviewerStart:callFailed', 'Failed to start previewer: %s', ME.message);
    end
    
    % Provide feedback
    if status == 0
        fprintf('[%s] Previewer started successfully\n', LIB_NAME);
    else
        detail = getLastError(LIB_NAME);
        if ~isempty(detail)
            warning('facePreviewerStart:failed', ...
                '[%s] Previewer start failed (code %d): %s', LIB_NAME, status, detail);
        else
            warning('facePreviewerStart:failed', ...
                '[%s] Previewer start failed: %s', LIB_NAME, interpretStatus(status));
        end
    end
end