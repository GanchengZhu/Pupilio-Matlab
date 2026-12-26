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


function msg = interpretStatus(code)
    % INTERPRETSTATUS Provide human-readable explanations for PupilioReturn codes
    codeInt = int32(code);
    switch codeInt
        case 0
            msg = 'Success (PUPILIO_ET_SUCCESS)';
        case 1
            msg = 'Calibration in progress: continue fixating current point (PUPILIO_ET_CALI_CONTINUE)';
        case 2
            msg = 'Calibration point complete: advance to next point (PUPILIO_ET_CALI_NEXT_POINT)';
        case 3
            msg = 'Error: Invalid file or directory path (PUPILIO_ET_INVALID_PATH)';
        case 4
            msg = 'Error: Invalid parameter (PUPILIO_ET_INVALID_PARAM)';
        case 5
            msg = 'Error: No completed calibration model available (PUPILIO_ET_NOT_CALIBRATED)';
        case 6
            msg = 'Error: Calibration data failed validation (PUPILIO_ET_BAD_CALI_DATA)';
        case 8
            msg = 'Notice: State or mode already set (PUPILIO_ET_ALREADY_SET)';
        case 9
            msg = 'Error: Operation failed (PUPILIO_ET_FAILED)';
        case 10
            msg = 'Error: Unhandled exception in native library (PUPILIO_ET_EXCEPTION)';
        otherwise
            msg = sprintf('Unknown status code: %d', codeInt);
    end

    if nargout == 0 && codeInt ~= 0
        disp(msg);
    end
end