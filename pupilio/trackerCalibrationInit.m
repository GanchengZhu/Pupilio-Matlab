function [success, status] = trackerCalibrationInit(trackerHandler)
% TRACKERCALIBRATIONINIT - Initiates (re)calibration of the eye tracker
%
% Input:
%   trackerHandler - Structure containing tracker interface information
%                    (must have libName and isInitialized fields)
%
% Outputs:
%   success - Logical true if recalibration was initiated successfully (status == 0)
%   status  - Raw PupilioReturn status code from pupil_io_recalibrate
%
% Example:
%   [success, status] = trackerCalibrationInit(tracker);

    success = false;
    status = int32(-1);

    % Validate input
    if nargin < 1 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName') || ...
       ~isfield(trackerHandler, 'isInitialized') || ~trackerHandler.isInitialized
        error('trackerCalibrationInit:invalidInput', 'Valid initialized trackerHandler is required.');
    end
    
    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        error('trackerCalibrationInit:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
    end

    % Call the recalibration function (0 = PUPILIO_ET_SUCCESS)
    status = int32(calllib(LIB_NAME, 'pupil_io_recalibrate'));
    success = (status == 0);

    if ~success
        detail = getLastError(LIB_NAME);
        if ~isempty(detail)
            warning('trackerCalibrationInit:failed', ...
                '[%s] pupil_io_recalibrate failed with code %d: %s', LIB_NAME, status, detail);
        else
            warning('trackerCalibrationInit:failed', ...
                '[%s] pupil_io_recalibrate failed: %s', LIB_NAME, interpretStatus(status));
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