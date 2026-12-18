function [success] = setCameraParam(trackerHandler, cameraParam)
%SETCAMERAPARAM Deprecated wrapper for pupil_io_set_camera_param.
%   Note: pupil_io_set_camera_param is no longer exported by PupilioET.dll.
%   This function checks symbol availability and returns false cleanly if unavailable.

    success = false;
    if nargin < 2 || ~isstruct(trackerHandler) || ~isfield(trackerHandler, 'libName')
        error('setCameraParam:invalidInput', 'Valid tracker handle and cameraParam are required.');
    end
    
    LIB_NAME = char(trackerHandler.libName);
    if ~libisloaded(LIB_NAME)
        warning('setCameraParam:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
        return;
    end

    if ~any(strcmp(libfunctions(LIB_NAME), 'pupil_io_set_camera_param'))
        warning('setCameraParam:unsupported', ...
            'pupil_io_set_camera_param is deprecated and not exported by %s.', LIB_NAME);
        return;
    end

    SUCCESS_CODE = 0;
    try
        paramPtr = libpointer('singlePtr', single(cameraParam));
        status = calllib(LIB_NAME, 'pupil_io_set_camera_param', paramPtr);
        clear paramPtr;
        if status == SUCCESS_CODE
            success = true;
        end
    catch ME
        fprintf('Set camera param error: %s\n', ME.message);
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