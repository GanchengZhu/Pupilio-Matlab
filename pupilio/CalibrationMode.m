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

classdef CalibrationMode < int32
    % CalibrationMode Enumeration representing calibration modes
    %
    % Values:
    %   NO_CALI     - 0 (skip calibration)
    %   TWO_POINTS  - 2 (two-point calibration)
    %   FOUR_POINTS - 4 (deprecated; prefer FIVE_POINTS)
    %   FIVE_POINTS - 5 (five-point calibration)
    %   NINE_POINTS - 9 (nine-point calibration)
    
    enumeration
        NO_CALI       (0)  % Skip calibration
        TWO_POINTS    (2)  % Two-point calibration
        FOUR_POINTS   (4)  % Deprecated four-point calibration
        FIVE_POINTS   (5)  % Five-point calibration
        NINE_POINTS   (9)  % Nine-point calibration
    end
    
    methods
        function numPoints = getNumberOfPoints(obj)
            % Get the number of calibration points.
            % Returns 0 for NO_CALI.
            numPoints = int32(obj);
        end
        
        function isStandard = isStandardMode(obj)
            % Check if this is a standard calibration mode.
            % NO_CALI returns false -- it skips calibration rather than
            % performing one. Active point-count modes return true.
            isStandard = (obj == CalibrationMode.TWO_POINTS) || ...
                         (obj == CalibrationMode.FIVE_POINTS) || ...
                         (obj == CalibrationMode.NINE_POINTS);
        end
    end
    
    methods (Static)
        function mode = fromInteger(value)
            % Convert integer to CalibrationMode enum.
            % Valid inputs: 0, 2, 5, or 9 (4 is deprecated and accepted for compatibility).
            val = int32(value);
            if val == 0
                mode = CalibrationMode.NO_CALI;
            elseif val == 2
                mode = CalibrationMode.TWO_POINTS;
            elseif val == 4
                warning('CalibrationMode:deprecated', ...
                    'FOUR_POINTS (4) is deprecated in DeepGaze native SDK; consider FIVE_POINTS (5).');
                mode = CalibrationMode.FOUR_POINTS;
            elseif val == 5
                mode = CalibrationMode.FIVE_POINTS;
            elseif val == 9
                mode = CalibrationMode.NINE_POINTS;
            else
                error('CalibrationMode:invalidValue', ...
                    'Invalid calibration mode: %d (must be 0, 2, 5, or 9)', val);
            end
        end
        
        function allModes = getAllModes()
            % Get all supported calibration modes.
            allModes = [CalibrationMode.NO_CALI, ...
                        CalibrationMode.TWO_POINTS, ...
                        CalibrationMode.FIVE_POINTS, ...
                        CalibrationMode.NINE_POINTS];
        end
    end
end
