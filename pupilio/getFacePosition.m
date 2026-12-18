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


function [status, eyePos] = getFacePosition(tracker)
% GETFACEPOSITION Wrapper for pupil_io_face_pos
% Input:
%   tracker - Struct returned by initializeTracker
% Outputs:
%   status  - Return code (0 = PUPILIO_ET_SUCCESS)
%   eyePos  - 3x1 single array of eye position [x; y; z] in mm

    if nargin < 1
        error('getFacePosition:invalidInput', 'getFacePosition requires one input argument.');
    end
    
    if ~isstruct(tracker) || ~isfield(tracker, 'libName')
        error('getFacePosition:invalidInput', 'tracker must be a struct with libName field.');
    end
    
    LIB_NAME = char(tracker.libName);
    eyePos = nan(3, 1, 'single');

    if ~libisloaded(LIB_NAME)
        status = int32(9);
        warning('getFacePosition:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
        return;
    end

    posBuf = zeros(3, 1, 'single');
    [status, posOut] = calllib(LIB_NAME, 'pupil_io_face_pos', posBuf);
    if status == 0
        eyePos = posOut;
    end
end