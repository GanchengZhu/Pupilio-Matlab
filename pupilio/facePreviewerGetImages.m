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


function [status, img_left, img_right, eye_rects, pupil_centers, glint_centers] = facePreviewerGetImages(tracker)
% FACEPREVIEWERGETIMAGES Get eye preview images and tracking feature coordinates.
%
%   The image dimensions are determined dynamically from the camera mode
%   and sampling rate via getCameraMode().
%
%   Input:
%     tracker - Struct containing the library name (field 'libName'),
%               and optionally 'config.sampling_rate' for 200 Hz sync mode.
%
%   Outputs:
%     status         - 0 on success, non-zero error code
%     img_left/right - Eye images as uint8 matrices (height x width)
%     eye_rects      - 16x1 single vector of 4 eye bounding boxes [x,y,w,h]
%     pupil_centers  - 8x1 single vector of 4 pupil centers [x,y]
%     glint_centers  - 8x1 single vector of 4 glint centers [x,y]

    if nargin < 1
        error('facePreviewerGetImages:invalidInput', 'facePreviewerGetImages requires one input argument.');
    end
    if ~isstruct(tracker) || ~isfield(tracker, 'libName')
        error('facePreviewerGetImages:invalidInput', 'tracker must be a struct with libName field.');
    end

    LIB_NAME = char(tracker.libName);

    % --- Initialise outputs (empty on failure) ---
    status        = int32(9);
    img_left      = [];
    img_right     = [];
    eye_rects     = [];
    pupil_centers = [];
    glint_centers = [];

    if ~libisloaded(LIB_NAME)
        warning('facePreviewerGetImages:libraryNotLoaded', 'Library %s is not loaded.', LIB_NAME);
        return;
    end

    % --- Dynamically determine image dimensions ---
    [s_c, camera_mode, leftRoi, rightRoi] = getCameraMode(tracker);
    
    is_sync_200 = false;
    if s_c
        hasConfigRate = isfield(tracker, 'config') && ~isempty(tracker.config) && ...
                        (isprop(tracker.config, 'sampling_rate') || isfield(tracker.config, 'sampling_rate'));
        if camera_mode == 3 || (camera_mode == 0 && hasConfigRate && tracker.config.sampling_rate == 200)
            is_sync_200 = true;
        end
    end
    
    if is_sync_200
        img_left_height  = 1024;
        img_left_width   = 1280;
        img_right_height = 1024;
        img_right_width  = 1280;
    else
        if s_c
            img_left_height  = double(leftRoi(4));
            img_left_width   = double(leftRoi(3));
            img_right_height = double(rightRoi(4));
            img_right_width  = double(rightRoi(3));
        else
            img_left_height  = 1024;
            img_left_width   = 1280;
            img_right_height = 1024;
            img_right_width  = 1280;
        end
    end

    % --- Validate dimensions ---
    if any([img_left_height, img_left_width, img_right_height, img_right_width] <= 0)
        warning('facePreviewerGetImages:invalidDimensions', ...
            'Invalid image dimensions from getCameraMode() ([%d x %d], [%d x %d]).', ...
            img_left_height, img_left_width, img_right_height, img_right_width);
        return;
    end

    % --- Allocate pointer wrappers sized to expected camera frames ---
    img_left_ptr  = libpointer('uint8PtrPtr', zeros(img_left_height,  img_left_width,  'uint8'));
    img_right_ptr = libpointer('uint8PtrPtr', zeros(img_right_height, img_right_width, 'uint8'));

    eye_rects_ptr     = libpointer('singlePtr', zeros(16, 1, 'single'));
    pupil_centers_ptr = libpointer('singlePtr', zeros(8, 1, 'single'));
    glint_centers_ptr = libpointer('singlePtr', zeros(8, 1, 'single'));

    try
        [status, ~, ~, eye_rects_out, pupil_centers_out, glint_centers_out] = ...
            calllib(LIB_NAME, 'pupil_io_get_previewer', ...
                    img_left_ptr, img_right_ptr, ...
                    eye_rects_ptr, pupil_centers_ptr, glint_centers_ptr);

        if status == 0
            if isNull(img_left_ptr) || isNull(img_right_ptr)
                status = int32(-2);
                warning('facePreviewerGetImages:nullPointer', ...
                    '[%s] Previewer returned NULL image pointer(s).', LIB_NAME);
            else
                left_raw  = img_left_ptr.Value;
                right_raw = img_right_ptr.Value;
                img_left  = reshape(left_raw,  [img_left_width,  img_left_height])';
                img_right = reshape(right_raw, [img_right_width, img_right_height])';

                if all(img_left(:) == 0) && all(img_right(:) == 0)
                    status = int32(-3);
                    warning('facePreviewerGetImages:emptyImages', ...
                        '[%s] Previewer returned blank (all-zero) images.', LIB_NAME);
                    img_left = []; img_right = [];
                else
                    eye_rects     = single(eye_rects_out(:));
                    pupil_centers = single(pupil_centers_out(:));
                    glint_centers = single(glint_centers_out(:));
                end
            end
        else
            warning('facePreviewerGetImages:failed', ...
                '[%s] Previewer image capture failed (code %d: %s).', ...
                LIB_NAME, status, interpretStatus(status));
        end
    catch ME
        status = int32(10);
        warning('facePreviewerGetImages:exception', ...
            '[%s] Previewer image capture exception: %s', LIB_NAME, ME.message);
    end

    clear img_left_ptr img_right_ptr eye_rects_ptr pupil_centers_ptr glint_centers_ptr;
end
