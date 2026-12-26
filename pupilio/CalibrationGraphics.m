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


classdef CalibrationGraphics < handle
    properties
        % Constants - screen-space layout (updated dynamically from PTB window)
        SCREEN_CENTER_X = 960.0;
        SCREEN_CENTER_Y = 540.0;
        SCALE_X = 7.0;
        SCALE_Y = 10.0;
        BEST_RANGE_R = 80.0;
        BOUNDARY_R = 320.0;
        K_Z_RADIUS = 0.5;
        MIN_FACE_R = 10.0;
        Z_OPTIMAL_BASE = -600.0;
        Z_SAFE_MIN = -700.0;
        Z_SAFE_MAX = -500.0;
        DIST_BAR_MIN_CM = 30.0;
        DIST_BAR_MAX_CM = 90.0;
        DIST_OPTIMAL_MIN_CM = 50.0;
        DIST_OPTIMAL_MAX_CM = 70.0;
        DIST_CAUTION_MARGIN_CM = 8.0;
        DIST_SMOOTH_ALPHA = 0.25;
        LINE_THICK_BOUND = 6;
        LINE_THICK_BEST = 3;

        % Colors
        BLACK = [0, 0, 0];
        RED = [255, 0, 0];
        GREEN = [0, 255, 0];
        BLUE = [0, 0, 255];
        WHITE = [255, 255, 255];
        CRIMSON = [220, 20, 60];
        CORAL = [240, 128, 128];
        GRAY = [128, 128, 128];
        YELLOW = [255, 255, 0];

        % Psychtoolbox handles
        window
        windowRect
        screenNumber
        ifi
        vbl

        % Configuration
        config
        tracker

        % Folder
        currentFolder

        % Fonts
        font_size = 32;
        error_font_size = 20;
        instruction_font_size = 24;

        % Timing
        refreshRate = 60;
        animation_frequency

        % Calculator for visual-angle and coordinate conversions
        calculator

        % Cached resources (loaded once, closed on cleanup/delete)
        clock_textures = struct();
        clock_height = 100;
        animation_textures = {};
        animation_sizes = {};
        smiling_face_tex = [];
        frowning_face_tex = [];
        beep_y = [];
        beep_fs = 8000;

        % Calibration points
        calibration_points
        validation_points
        calibration_bounds
        face_in_rect

        % Previewer settings
        previewer_size = [512, 512];
        previewer_positions = struct();
        previewer_textures = struct();
        previewer_started = false;

        % Active background color
        bg_color = [255, 255, 255];

        % State variables
        phase_adjust_position = true;
        calibration_preparing = false;
        validation_preparing = false;
        phase_calibration = false;
        phase_validation = false;
        need_validation = false;
        graphics_finished = false;
        exit = false;
        calibration_drawing_list = 1:5;
        calibration_timer = 0;
        validation_timer = 0;
        validation_left_sample_store = {};
        validation_right_sample_store = {};
        validation_left_eye_distance_store = {};
        validation_right_eye_distance_store = {};
        n_validation = 0;
        error_threshold = 2;
        calibration_point_index = 0;
        drawing_validation_result = false;
        validation_result_saved = false;
        hands_free = false;
        hands_free_adjust_head_wait_time = 10;
        hands_free_adjust_head_start_timestamp = 0;
        validation_finished_timer = 0;
        just_pos_sound_once = false;
        preparing_hands_free_start = 0;
        waitframes = 0;

        % True when config.cali_mode == NO_CALI (0). Under no-cali mode the
        % routine still runs the head-position phase so the participant can
        % verify the tracker sees their face, then exits without targets or
        % validation.
        no_cali_mode = false;

        % When true, the position-adjustment phase is skipped on entry.
        % Set by the ESC fallback path so re-entry doesn't re-show the
        % position screen after the participant already went through it.
        skip_pos_adjust = false;

        % Set when ESC is pressed during the routine so the post-loop handler
        % can switch the tracker to no-calibration mode and re-enter.
        abort_with_fallback = false;

        % Manual calibration (EyeLink-style) runtime state
        manual = false;
        manual_collecting = false;
        calibration_completed_points = [];

        % Smoothed face-to-screen distance (cm) for the bottom distance gauge
        smoothed_distance_cm = NaN;
    end

    methods
        function obj = CalibrationGraphics(tracker, screen)
            % Constructor with Psychtoolbox initialization
            obj.tracker = tracker;
            obj.window = screen;

            try
                KbName('UnifyKeyNames');
            catch
            end

            % Hide mouse cursor during calibration
            try
                HideCursor(obj.window);
            catch
            end

            % Enable alpha blending for RGBA PNG assets
            try
                Screen('BlendFunction', obj.window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
            catch
            end

            % Get full path of the current script
            currentScriptPath = mfilename('fullpath');
            [currentFolder, ~, ~] = fileparts(currentScriptPath);
            obj.currentFolder = currentFolder;

            % Initialize configuration and synchronize actual PTB window size
            obj.config = tracker.config;
            obj.calibration_points = tracker.caliPoints;

            obj.windowRect = Screen('Rect', obj.window);
            [winW, winH] = Screen('WindowSize', obj.window);
            winW = double(winW);
            winH = double(winH);

            obj.config.screen_width_pix = int32(winW);
            obj.config.screen_height_pix = int32(winH);
            obj.SCREEN_CENTER_X = winW / 2.0;
            obj.SCREEN_CENTER_Y = winH / 2.0;

            % Set up text parameters
            Screen('TextFont', obj.window, 'Arial');
            Screen('TextSize', obj.window, obj.font_size);

            % Initialize calculator with actual window pixel dimensions
            obj.calculator = Calculator(...
                winW, winH, ...
                obj.config.screen_width_cm, ...
                obj.config.screen_height_cm);

            % Initialize calibration bounds
            rec_w = 600.0;
            rec_h = rec_w;
            rec_x = winW / 2.0 - rec_w / 2.0;
            rec_y = winH / 2.0 - rec_h / 2.0;
            obj.face_in_rect = [rec_x, rec_y, rec_x + rec_w, rec_y + rec_h];
            obj.calibration_bounds = [0, 0, winW, winH];

            % Initialize validation points (4 peripheral + center)
            periph = [...
                0.5, 0.08; ...
                0.08, 0.5; ...
                0.92, 0.5; ...
                0.5, 0.92];
            obj.validation_points = [periph(randperm(size(periph, 1)), :); 0.5, 0.5];

            % Target animation frequency
            obj.animation_frequency = double(obj.config.cali_target_animation_frequency);

            % Scale validation points to display pixels
            obj.validation_points(:, 1) = obj.validation_points(:, 1) * winW;
            obj.validation_points(:, 2) = obj.validation_points(:, 2) * winH;

            % Preload image & audio resources once (prevents per-frame disk I/O & GPU leaks)
            obj.load_resources();

            % Previewer layout positions
            obj.previewer_positions.left = [...
                79.0, ...
                winH / 2.0 - double(obj.previewer_size(2)) / 2.0];
            obj.previewer_positions.right = [...
                winW - double(obj.previewer_size(1)) - 79.0, ...
                winH / 2.0 - double(obj.previewer_size(2)) / 2.0];

            % Initialize state variables
            obj.initialize_variables();

            % Get frame duration
            obj.ifi = Screen('GetFlipInterval', obj.window);
            obj.refreshRate = 1 / obj.ifi;
        end

        function delete(obj)
            % Destructor: safely release GPU textures and stop previewer
            obj.cleanup_resources();
        end

        function cleanup_resources(obj)
            %CLEANUP_RESOURCES Close cached PTB textures and stop UDP previewer if active.
            obj.stop_previewer_if_running();

            texList = [];
            for i = 1:numel(obj.animation_textures)
                if ~isempty(obj.animation_textures{i})
                    texList(end + 1) = obj.animation_textures{i}; %#ok<AGROW>
                end
            end
            obj.animation_textures = {};

            if ~isempty(obj.smiling_face_tex)
                texList(end + 1) = obj.smiling_face_tex;
                obj.smiling_face_tex = [];
            end
            if ~isempty(obj.frowning_face_tex)
                texList(end + 1) = obj.frowning_face_tex;
                obj.frowning_face_tex = [];
            end

            if ~isempty(texList)
                try
                    Screen('Close', texList);
                catch
                    % Window may already be closed via sca
                end
            end
        end

        function load_resources(obj)
            % Preload animated target frames once with alpha preservation
            max_size = double(obj.config.cali_target_img_maximum_size);
            min_size = double(obj.config.cali_target_img_minimum_size);

            targetPath = obj.config.cali_target_img;
            if ~exist(targetPath, 'file')
                targetPath = fullfile(obj.currentFolder, 'asset', 'windmill.png');
            end

            [tar_img, ~, tar_alpha] = imread(targetPath);
            for i = 1:20
                size_val = max(1, round(min_size + (max_size - min_size) * (i - 1) / 19));
                obj.animation_sizes{i} = [size_val, size_val];
                resizedImage = imresize(tar_img, obj.animation_sizes{i});
                if size(resizedImage, 3) == 3 && ~isempty(tar_alpha)
                    resizedAlpha = imresize(tar_alpha, obj.animation_sizes{i});
                    resizedImage = cat(3, resizedImage, resizedAlpha);
                end
                obj.animation_textures{i} = Screen('MakeTexture', obj.window, resizedImage);
            end

            % Preload face feedback textures once (eliminates 60 FPS imread + texture leak)
            smilingPath = obj.config.cali_smiling_face_img;
            if ~exist(smilingPath, 'file')
                smilingPath = fullfile(obj.currentFolder, 'asset', 'smiling-face.png');
            end
            obj.smiling_face_tex = obj.make_rgba_texture(smilingPath);

            frowningPath = obj.config.cali_frowning_face_img;
            if ~exist(frowningPath, 'file')
                frowningPath = fullfile(obj.currentFolder, 'asset', 'frowning-face.png');
            end
            obj.frowning_face_tex = obj.make_rgba_texture(frowningPath);

            % Preload beep sound once
            wavFile = obj.config.cali_target_beep;
            if ~exist(wavFile, 'file')
                wavFile = fullfile(obj.currentFolder, 'asset', 'beep.wav');
            end
            try
                if exist(wavFile, 'file')
                    [obj.beep_y, obj.beep_fs] = audioread(wavFile);
                else
                    obj.beep_fs = 8000;
                    t = 0:1/obj.beep_fs:0.2;
                    obj.beep_y = 0.5 * sin(2 * pi * 1000 * t);
                end
            catch
                obj.beep_y = [];
            end
        end

        function initialize_variables(obj)
            obj.phase_adjust_position = true;
            obj.calibration_preparing = false;
            obj.validation_preparing = false;
            obj.phase_calibration = false;
            obj.phase_validation = false;
            obj.need_validation = false;
            obj.graphics_finished = false;
            obj.exit = false;
            n_points = size(obj.validation_points, 1);
            obj.calibration_drawing_list = 1:n_points;
            obj.calibration_timer = 0;
            obj.validation_timer = 0;

            obj.validation_left_sample_store = cell(1, n_points);
            obj.validation_right_sample_store = cell(1, n_points);
            obj.validation_left_eye_distance_store = cell(1, n_points);
            obj.validation_right_eye_distance_store = cell(1, n_points);

            obj.n_validation = 0;
            obj.error_threshold = 2;
            obj.calibration_point_index = 0;
            obj.drawing_validation_result = false;
            obj.validation_result_saved = false;
            obj.hands_free = false;
            obj.hands_free_adjust_head_wait_time = 10;
            obj.hands_free_adjust_head_start_timestamp = 0;
            obj.validation_finished_timer = 0;
            obj.just_pos_sound_once = false;
            obj.preparing_hands_free_start = 0;
            obj.no_cali_mode = false;
            obj.skip_pos_adjust = false;
            obj.abort_with_fallback = false;
            obj.manual = false;
            obj.manual_collecting = false;
            obj.calibration_completed_points = [];
            obj.smoothed_distance_cm = NaN;
        end

        function next_idx = select_next_calibration_point(obj, n_cali_pts)
            %SELECT_NEXT_CALIBRATION_POINT Return next 0-based calibration point index, or -1 if done.
            if ~obj.manual
                if obj.calibration_point_index + 1 < n_cali_pts
                    next_idx = obj.calibration_point_index + 1;
                else
                    next_idx = -1;
                end
                return;
            end
            for idx = (obj.calibration_point_index + 1):(n_cali_pts - 1)
                if ~ismember(idx, obj.calibration_completed_points)
                    next_idx = idx;
                    return;
                end
            end
            for idx = 0:(obj.calibration_point_index - 1)
                if ~ismember(idx, obj.calibration_completed_points)
                    next_idx = idx;
                    return;
                end
            end
            next_idx = -1;
        end

        function tf = isNoCaliMode(obj)
            tf = (double(obj.config.cali_mode) == 0);
        end

        function fallback_to_no_cali_and_restart(obj, bg_color, hands_free)
            if nargin < 2 || isempty(bg_color),   bg_color = obj.WHITE;   end
            if nargin < 3 || isempty(hands_free), hands_free = false;     end

            fprintf('[CalibrationGraphics] ESC pressed; switching to no-calibration mode.\n');

            try
                [obj.tracker, obj.calibration_points] = setCalibrationMode(obj.tracker, 0);
            catch ME
                warning('CalibrationGraphics:fallbackFailed', 'setCalibrationMode(0) failed: %s', ME.message);
                obj.stop_all_sounds();
                return;
            end

            obj.config.cali_mode         = int32(0);
            obj.tracker.config.cali_mode = int32(0);

            obj.abort_with_fallback = false;

            if hands_free
                obj.draw_hands_free(false, bg_color, true);
            else
                obj.draw(false, bg_color, true, false);
            end
        end

        function cleanup_after_calibration(obj)
            %CLEANUP_AFTER_CALIBRATION Stop previewer and any leftover native sampling thread.
            obj.stop_previewer_if_running();

            try
                [ok, isSampling] = getSamplingStatus(obj.tracker);
                if ok && isSampling
                    try
                        stopSampling(obj.tracker);
                    catch ME
                        if ~contains(ME.message, 'No sampling thread')
                            warning('[CalibrationGraphics] stopSampling failed: %s', ME.message);
                        end
                    end
                end
            catch ME
                warning('[CalibrationGraphics] getSamplingStatus failed: %s', ME.message);
            end
        end

        function stop_all_sounds(~)
            try
                clear sound;  %#ok<CLSOUND>
            catch
            end
        end

        function draw_error_line(obj, ground_truth_point, estimated_point, error_color)
            ground_truth_point = double(ground_truth_point);
            estimated_point = double(estimated_point);

            Screen('TextSize', obj.window, obj.font_size);
            DrawFormattedText(obj.window, '+', ...
                ground_truth_point(1), ground_truth_point(2), obj.GREEN);

            if isempty(estimated_point) || any(~isfinite(estimated_point))
                return;
            end

            DrawFormattedText(obj.window, '+', ...
                estimated_point(1), estimated_point(2), error_color);

            Screen('DrawLine', obj.window, obj.BLACK, ...
                ground_truth_point(1), ground_truth_point(2), ...
                estimated_point(1), estimated_point(2), 1);
        end

        function draw_error_text(obj, min_error, ground_truth_point, is_left)
            if isempty(min_error) || ~isfinite(double(min_error))
                return;
            end

            Screen('TextSize', obj.window, obj.error_font_size);

            if is_left
                error_text = sprintf('L: %.2f°', double(min_error));
                height_position = 1;
            else
                error_text = sprintf('R: %.2f°', double(min_error));
                height_position = 2;
            end

            DrawFormattedText(obj.window, error_text, ...
                double(ground_truth_point(1)), ...
                double(ground_truth_point(2)) + 20 * height_position, ...
                obj.BLACK);

            Screen('TextSize', obj.window, obj.font_size);
        end

        function draw_recali_and_continue_tips(obj)
            legend_texts = {...
                obj.config.instruction_calibration_over, ...
                obj.config.instruction_recalibration};

            winW = double(obj.config.screen_width_pix);
            winH = double(obj.config.screen_height_pix);
            lang = char(obj.config.lang);

            if startsWith(lang, 'en')
                x = winW - 600;
                y = winH - 96;
            elseif startsWith(lang, 'zh')
                x = winW - 464;
                y = winH - 96;
            elseif startsWith(lang, 'jp')
                x = winW - 712;
                y = winH - 96;
            elseif startsWith(lang, 'ko')
                x = winW - 464;
                y = winH - 96;
            elseif startsWith(lang, 'fr')
                x = winW - 715;
                y = winH - 96;
            elseif startsWith(lang, 'es')
                x = winW - 512;
                y = winH - 144;
            else
                x = winW - 600;
                y = winH - 96;
            end

            x = max(20, x);
            y = max(20, y);

            Screen('TextSize', obj.window, obj.error_font_size);
            for n = 1:length(legend_texts)
                lines = strsplit(char(legend_texts{n}), '\n');
                for m = 1:length(lines)
                    DrawFormattedText(obj.window, lines{m}, double(x), double(y), obj.BLACK);
                    y = y + 25;
                end
            end

            Screen('TextSize', obj.window, obj.font_size);
        end

        function draw_legend(obj)
            legend_texts = {...
                obj.config.legend_target, ...
                obj.config.legend_left_eye, ...
                obj.config.legend_right_eye};
            color_list = {obj.GREEN, obj.CRIMSON, obj.CORAL};
            x = 128.0;
            y = double(obj.config.screen_height_pix) - 128.0;

            Screen('TextSize', obj.window, obj.error_font_size);
            for n = 1:length(legend_texts)
                DrawFormattedText(obj.window, '+', x, y, color_list{n});
                DrawFormattedText(obj.window, legend_texts{n}, x + 20.0, y, obj.BLACK);
                y = y + 25.0;
            end

            Screen('TextSize', obj.window, obj.font_size);
        end

        function draw_animation(obj, point, time_elapsed)
            index = mod(floor(time_elapsed * (obj.animation_frequency * 20)), 20) + 1;
            width = double(obj.animation_sizes{index}(1));
            height = double(obj.animation_sizes{index}(2));
            px = double(point(1));
            py = double(point(2));

            Screen('DrawTexture', obj.window, obj.animation_textures{index}, [], ...
                [px - width / 2.0, py - height / 2.0, ...
                 px + width / 2.0, py + height / 2.0]);
        end

        function draw(obj, validate, bg_color, skip_pos_adjust, manual)
            %DRAW Run the interactive calibration routine.
            %   cali.draw(validate, bg_color, skip_pos_adjust, manual)
            %   When `manual` is omitted or empty, falls back to
            %   `config.manual_calibration` without mutating config.
            %   When `manual` is provided, it overrides `config.manual_calibration`
            %   for this call only.
            if nargin < 2 || isempty(validate)
                validate = false;
            end
            if nargin < 3 || isempty(bg_color)
                bg_color = obj.WHITE;
            end
            if nargin < 4 || isempty(skip_pos_adjust)
                skip_pos_adjust = false;
            end
            if nargin < 5 || isempty(manual)
                effective_manual = logical(obj.config.manual_calibration);
            else
                effective_manual = logical(manual);
            end

            obj.bg_color = bg_color;
            obj.initialize_variables();
            obj.manual = effective_manual;
            obj.no_cali_mode = obj.isNoCaliMode();
            obj.skip_pos_adjust = skip_pos_adjust;
            obj.need_validation = validate && ~obj.no_cali_mode;

            if obj.skip_pos_adjust
                obj.phase_adjust_position = false;
                if obj.no_cali_mode
                    obj.phase_calibration = true;
                else
                    obj.calibration_preparing = true;
                end
            end

            obj.ensure_previewer_started();
            trackerCalibrationInit(obj.tracker);

            try
                backspaceKey = KbName('BackSpace');
            catch
                backspaceKey = [];
            end

            targetIFI = 1 / 60;
            obj.waitframes = max(1, round(targetIFI / obj.ifi));
            obj.vbl = Screen('Flip', obj.window);

            try
                while ~obj.exit
                    user_response_continue = false;
                    user_response_previous = false;
                    user_response_recali = false;

                    [keyIsDown, ~, keyCode] = KbCheck;
                    if keyIsDown
                        user_response_continue = keyCode(KbName('Return')) || keyCode(KbName('space'));
                        if ~isempty(backspaceKey)
                            user_response_previous = any(keyCode(backspaceKey));
                        end
                        user_response_recali = keyCode(KbName('r'));

                        if keyCode(KbName('ESCAPE'))
                            obj.exit = true;
                            obj.abort_with_fallback = true;
                        elseif keyCode(KbName('q'))
                            obj.exit = true;
                            obj.abort_with_fallback = false;
                        end

                        clearKeyboardEvents();
                    end

                    if user_response_continue
                        if obj.phase_adjust_position
                            obj.phase_adjust_position = false;
                            if obj.no_cali_mode
                                obj.phase_calibration = true;
                            else
                                obj.calibration_preparing = true;
                            end

                        elseif obj.calibration_preparing
                            obj.phase_adjust_position = false;
                            obj.calibration_preparing = false;
                            obj.phase_calibration = true;

                        elseif obj.phase_calibration && obj.manual && ~obj.no_cali_mode && ~obj.manual_collecting
                            obj.manual_collecting = true;

                        elseif obj.validation_preparing
                            obj.phase_validation = true;
                            obj.validation_preparing = false;

                        elseif obj.phase_validation && obj.drawing_validation_result
                            obj.phase_validation = false;
                        end
                    elseif user_response_previous && obj.phase_calibration && obj.manual && ~obj.no_cali_mode
                        if obj.manual_collecting
                            obj.manual_collecting = false;
                            obj.calibration_timer = 0;
                        elseif obj.calibration_point_index > 0
                            obj.calibration_point_index = obj.calibration_point_index - 1;
                            obj.calibration_timer = 0;
                        end
                    elseif user_response_recali && obj.drawing_validation_result
                        obj.phase_validation = false;
                        obj.drawing_validation_result = false;
                        obj.draw(obj.need_validation, bg_color, false, obj.manual);
                        return;
                    end

                    Screen('FillRect', obj.window, bg_color);

                    if obj.phase_calibration && ~obj.phase_adjust_position && ~obj.calibration_preparing
                        obj.draw_calibration_point();
                    elseif obj.calibration_preparing
                        obj.draw_calibration_preparing();
                    elseif obj.validation_preparing
                        obj.draw_validation_preparing();
                    elseif obj.phase_adjust_position
                        if obj.config.face_previewing
                            obj.draw_previewer();
                        end
                        obj.draw_adjust_position();
                    elseif obj.phase_validation
                        obj.draw_validation_point();
                    elseif ~obj.phase_validation && ~obj.calibration_preparing && ...
                            ~obj.phase_calibration && ~obj.phase_adjust_position && ...
                            ~obj.validation_preparing

                        obj.graphics_finished = true;
                        obj.exit = true;
                    end

                    obj.vbl = Screen('Flip', obj.window, obj.vbl + (obj.waitframes - 0.5) * obj.ifi);
                end
            catch ME
                obj.cleanup_after_calibration();
                rethrow(ME);
            end

            if obj.abort_with_fallback && ~obj.isNoCaliMode()
                obj.fallback_to_no_cali_and_restart(bg_color, false);
            end

            obj.cleanup_after_calibration();
        end

        function draw_hands_free(obj, validate, bg_color, skip_pos_adjust)
            if logical(obj.config.manual_calibration)
                error('CalibrationGraphics:invalidMode', ...
                    'Cannot enable both draw_hands_free and config.manual_calibration.');
            end
            if nargin < 2 || isempty(validate)
                validate = false;
            end
            if nargin < 3 || isempty(bg_color)
                bg_color = obj.WHITE;
            end
            if nargin < 4 || isempty(skip_pos_adjust)
                skip_pos_adjust = false;
            end

            obj.bg_color = bg_color;
            obj.initialize_variables();
            obj.no_cali_mode = obj.isNoCaliMode();
            obj.skip_pos_adjust = skip_pos_adjust;
            obj.need_validation = validate && ~obj.no_cali_mode;
            obj.preparing_hands_free_start = 0;
            obj.hands_free = true;

            if obj.skip_pos_adjust
                obj.phase_adjust_position = false;
                if obj.no_cali_mode
                    obj.phase_calibration = true;
                else
                    obj.calibration_preparing = true;
                end
            end

            obj.ensure_previewer_started();
            trackerCalibrationInit(obj.tracker);

            targetIFI = 1 / 60;
            obj.waitframes = max(1, round(targetIFI / obj.ifi));
            obj.vbl = Screen('Flip', obj.window);

            try
                while ~obj.exit
                    [keyIsDown, ~, keyCode] = KbCheck;
                    if keyIsDown
                        if keyCode(KbName('ESCAPE'))
                            obj.exit = true;
                            obj.abort_with_fallback = true;
                        elseif keyCode(KbName('q'))
                            obj.exit = true;
                            obj.abort_with_fallback = false;
                        end
                        clearKeyboardEvents();
                    end

                    Screen('FillRect', obj.window, bg_color);

                    if obj.phase_calibration
                        obj.draw_calibration_point();
                    elseif obj.calibration_preparing
                        obj.draw_calibration_preparing_hands_free();
                    elseif obj.phase_adjust_position
                        if obj.config.face_previewing
                            obj.draw_previewer();
                        end
                        obj.draw_adjust_position();
                    elseif obj.phase_validation
                        obj.draw_validation_point();
                    elseif ~obj.phase_validation && ~obj.calibration_preparing && ...
                            ~obj.phase_calibration && ~obj.phase_adjust_position && ...
                            ~obj.validation_preparing
                        obj.graphics_finished = true;
                        break;
                    end

                    obj.vbl = Screen('Flip', obj.window, obj.vbl + (obj.waitframes - 0.5) * obj.ifi);
                end
            catch ME
                obj.cleanup_after_calibration();
                rethrow(ME);
            end

            if obj.abort_with_fallback && ~obj.isNoCaliMode()
                obj.fallback_to_no_cali_and_restart(bg_color, true);
            end

            obj.cleanup_after_calibration();
        end

        function draw_calibration_point(obj)
            if obj.calibration_timer == 0
                obj.clearCalibrationSceen();
                obj.playBeepSound();
                obj.calibration_timer = GetSecs;
            end

            time_elapsed = GetSecs - obj.calibration_timer;
            n_cali_pts = size(obj.calibration_points, 1);

            if obj.manual && ~obj.no_cali_mode && ~obj.manual_collecting
                if obj.calibration_point_index < n_cali_pts
                    point = double(obj.calibration_points(obj.calibration_point_index + 1, :));
                    obj.draw_animation([point(1), point(2)], time_elapsed);
                end
                return;
            end

            status = getCalibrationStatus(obj.tracker, obj.calibration_point_index);

            if status == ET_ReturnCode.ET_CALI_CONTINUE
                % Continue fixating current point

            elseif status == ET_ReturnCode.ET_CALI_NEXT_POINT
                if ~ismember(obj.calibration_point_index, obj.calibration_completed_points)
                    obj.calibration_completed_points(end + 1) = obj.calibration_point_index;
                end
                obj.manual_collecting = false;
                next_idx = obj.select_next_calibration_point(n_cali_pts);
                if next_idx < 0
                    obj.phase_calibration = false;
                    obj.validation_preparing = false;
                    if obj.need_validation && ~obj.hands_free
                        obj.validation_preparing = true;
                        obj.phase_validation = false;
                    elseif obj.hands_free && obj.need_validation
                        obj.phase_validation = true;
                    else
                        Screen('FillRect', obj.window, obj.bg_color);
                        obj.exit = true;
                        obj.graphics_finished = true;
                    end
                    return;
                else
                    obj.calibration_point_index = next_idx;
                    obj.calibration_timer = 0;
                end

            elseif status == ET_ReturnCode.ET_SUCCESS
                obj.manual_collecting = false;
                obj.phase_calibration = false;
                obj.validation_preparing = false;
                if obj.need_validation && ~obj.hands_free
                    obj.validation_preparing = true;
                elseif obj.hands_free && obj.need_validation
                    obj.phase_validation = true;
                else
                    Screen('FillRect', obj.window, obj.bg_color);
                    obj.exit = true;
                    obj.graphics_finished = true;
                end
                return;

            elseif status == ET_ReturnCode.ET_FAILED
                obj.manual_collecting = false;
            end

            if obj.calibration_point_index < n_cali_pts
                point = double(obj.calibration_points(obj.calibration_point_index + 1, :));
                obj.draw_animation([point(1), point(2)], time_elapsed);
            end
        end

        function draw_calibration_preparing(obj)
            text = obj.config.instruction_enter_calibration;
            obj.draw_text_center(text);
        end

        function draw_validation_preparing(obj)
            text = obj.config.instruction_enter_validation;
            obj.draw_text_center(text);
        end

        function draw_adjust_position(obj)
            if ~obj.just_pos_sound_once
                obj.just_pos_sound_once = true;
            end

            [status, face_position] = getFacePosition(obj.tracker);

            has_face = (status == 0) && ~isempty(face_position) && ...
                       numel(face_position) >= 3 && ...
                       all(isfinite(face_position(1:3))) && ...
                       (face_position(3) ~= 0);

            if ~has_face
                obj.draw_boundary_rect(obj.RED);

                Screen('FrameOval', obj.window, double(obj.YELLOW), ...
                    double(obj.oval_rect(obj.SCREEN_CENTER_X, obj.SCREEN_CENTER_Y, obj.BEST_RANGE_R)), ...
                    double(obj.LINE_THICK_BEST));

                obj.draw_text_centered_at( ...
                    obj.config.instruction_head_center, ...
                    obj.SCREEN_CENTER_X, ...
                    obj.SCREEN_CENTER_Y + obj.BEST_RANGE_R + 20);

                obj.draw_distance_bar(NaN, false);

                if obj.hands_free
                    obj.hands_free_adjust_head_start_timestamp = 0;
                end
                return;
            end

            % Face-to-screen projection
            if double(obj.config.active_eye) == -1
                face_x_offset = 32.0;
            elseif double(obj.config.active_eye) == 1
                face_x_offset = -32.0;
            else
                face_x_offset = 0.0;
            end

            face_px_x = obj.SCREEN_CENTER_X + (double(face_position(1)) - 172.08 + face_x_offset) * obj.SCALE_X;

            if double(obj.config.sampling_rate) == 200
                y_offset = 110.0;
            else
                y_offset = 130.0;
            end
            face_px_y = obj.SCREEN_CENTER_Y + (double(face_position(2)) - y_offset) * obj.SCALE_Y;
            face_mm_z = double(face_position(3));

            instruction_text = '';
            if face_mm_z > obj.Z_SAFE_MAX || face_mm_z < obj.Z_SAFE_MIN
                if face_mm_z > obj.Z_SAFE_MAX
                    instruction_text = obj.config.instruction_face_far;
                else
                    instruction_text = obj.config.instruction_face_near;
                end
            end

            face_radius = max(obj.BEST_RANGE_R + ...
                              (face_mm_z - obj.Z_OPTIMAL_BASE) * obj.K_Z_RADIUS, ...
                              obj.MIN_FACE_R);

            dx = face_px_x - obj.SCREEN_CENTER_X;
            dy = face_px_y - obj.SCREEN_CENTER_Y;
            is_inside_bound = (sqrt(dx^2 + dy^2) + face_radius) <= obj.BOUNDARY_R;

            if ~is_inside_bound && isempty(instruction_text)
                instruction_text = obj.config.instruction_head_center;
            end

            if is_inside_bound
                bound_color = obj.GREEN;
            else
                bound_color = obj.RED;
            end

            obj.draw_boundary_rect(bound_color);

            r_size = round(face_radius * 3);
            if face_mm_z > obj.Z_SAFE_MAX || face_mm_z < obj.Z_SAFE_MIN || ~is_inside_bound
                obj.draw_face_texture(obj.frowning_face_tex, ...
                    face_px_x - r_size / 2.0, face_px_y - r_size / 2.0, r_size, r_size);
            else
                obj.draw_face_texture(obj.smiling_face_tex, ...
                    face_px_x - r_size / 2.0, face_px_y - r_size / 2.0, r_size, r_size);
            end

            Screen('FrameOval', obj.window, double(obj.YELLOW), ...
                obj.oval_rect(obj.SCREEN_CENTER_X, obj.SCREEN_CENTER_Y, obj.BEST_RANGE_R), ...
                double(obj.LINE_THICK_BEST));

            if ~isempty(instruction_text)
                text_y = face_px_y + face_radius + 20;
                obj.draw_text_centered_at(instruction_text, face_px_x, text_y);
            end

            obj.draw_distance_bar(face_mm_z, true);

            if obj.hands_free
                in_zone = (obj.Z_SAFE_MIN <= face_mm_z && face_mm_z <= obj.Z_SAFE_MAX && ...
                           is_inside_bound);

                if in_zone && obj.hands_free_adjust_head_wait_time <= 0
                    obj.phase_adjust_position = false;
                    if obj.no_cali_mode
                        obj.phase_calibration = true;
                    else
                        obj.calibration_preparing = true;
                    end
                elseif in_zone
                    if obj.hands_free_adjust_head_start_timestamp == 0
                        obj.hands_free_adjust_head_start_timestamp = GetSecs;
                    else
                        current_time = GetSecs;
                        obj.hands_free_adjust_head_wait_time = obj.hands_free_adjust_head_wait_time - ...
                            (current_time - obj.hands_free_adjust_head_start_timestamp);
                        obj.hands_free_adjust_head_start_timestamp = current_time;
                    end
                else
                    obj.hands_free_adjust_head_start_timestamp = 0;
                end
            end
        end

        function draw_text_center(obj, text)
            lines = strsplit(char(text), '\n');
            total_height = length(lines) * 40.0;
            winW = double(obj.config.screen_width_pix);
            winH = double(obj.config.screen_height_pix);
            start_y = winH / 2.0 - total_height / 2.0;

            for i = 1:length(lines)
                bounds = Screen('TextBounds', obj.window, lines{i});
                text_w = double(bounds(3) - bounds(1));
                start_x = winW / 2.0 - text_w / 2.0;
                DrawFormattedText(obj.window, lines{i}, ...
                    start_x, start_y + (i - 1) * 40.0, obj.BLACK);
            end
        end

        function draw_calibration_preparing_hands_free(obj)
            if obj.preparing_hands_free_start == 0
                obj.preparing_hands_free_start = GetSecs;
            end

            time_elapsed = GetSecs - obj.preparing_hands_free_start;
            if time_elapsed <= 9.0
                text = obj.config.instruction_hands_free_calibration;
                obj.draw_text_center(text);

                remaining = ceil(10 - time_elapsed);
                DrawFormattedText(obj.window, num2str(remaining), ...
                    'center', double(obj.config.screen_height_pix) / 2.0 - 150.0, obj.BLACK);
            else
                obj.calibration_preparing = false;
                obj.phase_calibration = true;
            end
        end

        function draw_validation_point(obj)
            if isempty(obj.calibration_drawing_list)
                if obj.n_validation == 1
                    obj.repeat_calibration_point();
                else
                    if obj.hands_free && obj.validation_finished_timer == 0
                        obj.validation_finished_timer = GetSecs;
                    elseif obj.hands_free && obj.validation_finished_timer > 0
                        if GetSecs - obj.validation_finished_timer > 3
                            obj.phase_validation = false;
                        end
                    end

                    activeEye = double(obj.config.active_eye);
                    show_left  = (activeEye ~= 1);
                    show_right = (activeEye ~= -1);

                    n_val = size(obj.validation_points, 1);
                    summary = repmat(struct('target', [], 'left_error_deg', NaN, 'right_error_deg', NaN), 1, n_val);

                    for idx = 1:n_val
                        left_samples    = obj.validation_left_sample_store{idx};
                        right_samples   = obj.validation_right_sample_store{idx};
                        left_distances  = obj.validation_left_eye_distance_store{idx};
                        right_distances = obj.validation_right_eye_distance_store{idx};
                        ground_truth    = obj.validation_points(idx, :);
                        summary(idx).target = ground_truth;

                        if show_left && ~isempty(left_samples)
                            res = obj.calculator.calculate_error_by_sliding_window(...
                                ground_truth, left_samples, left_distances);
                            if ~isempty(res.min_error) && isfinite(res.min_error)
                                summary(idx).left_error_deg = res.min_error;
                                obj.draw_error_line(res.gt_point, res.min_error_es_point, obj.CRIMSON);
                                obj.draw_error_text(res.min_error, ground_truth, true);
                            end
                        end

                        if show_right && ~isempty(right_samples)
                            res = obj.calculator.calculate_error_by_sliding_window(...
                                ground_truth, right_samples, right_distances);
                            if ~isempty(res.min_error) && isfinite(res.min_error)
                                summary(idx).right_error_deg = res.min_error;
                                obj.draw_error_line(ground_truth, res.min_error_es_point, obj.CORAL);
                                obj.draw_error_text(res.min_error, ground_truth, false);
                            end
                        end
                    end

                    if obj.config.enable_validation_result_saving && ~obj.validation_result_saved
                        obj.save_validation_summary(summary);
                        obj.validation_result_saved = true;
                    end

                    obj.draw_legend();
                    obj.draw_recali_and_continue_tips();
                    obj.drawing_validation_result = true;
                end
            else
                if obj.validation_timer == 0
                    obj.clearCalibrationSceen();
                    obj.playBeepSound();
                    obj.validation_timer = GetSecs;
                end

                time_elapsed = GetSecs - obj.validation_timer;
                if time_elapsed > 1.5
                    obj.calibration_drawing_list(end) = [];
                    obj.validation_timer = 0;
                    if isempty(obj.calibration_drawing_list)
                        obj.n_validation = obj.n_validation + 1;
                    end
                else
                    pt_idx = obj.calibration_drawing_list(end);
                    point = obj.validation_points(pt_idx, :);
                    obj.draw_animation(point, time_elapsed);

                    [~, left_sample, right_sample, ~, ~] = estimateGaze(obj.tracker);

                    if time_elapsed > 0 && time_elapsed <= 1.5
                        scale_x = double(obj.config.screen_width_pix) / 1920.0;
                        scale_y = double(obj.config.screen_height_pix) / 1080.0;

                        if numel(left_sample) >= 14 && left_sample(14) == 1 && ...
                           isfinite(left_sample(1)) && isfinite(left_sample(2)) && ...
                           isfinite(left_sample(6)) && abs(left_sample(6)) > 0
                            left_gaze = [double(left_sample(1)) * scale_x, ...
                                         double(left_sample(2)) * scale_y];
                            obj.validation_left_sample_store{pt_idx} = ...
                                [obj.validation_left_sample_store{pt_idx}; left_gaze];
                            obj.validation_left_eye_distance_store{pt_idx} = ...
                                [obj.validation_left_eye_distance_store{pt_idx}; abs(double(left_sample(6))) / 10.0];
                        end

                        if numel(right_sample) >= 14 && right_sample(14) == 1 && ...
                           isfinite(right_sample(1)) && isfinite(right_sample(2)) && ...
                           isfinite(right_sample(6)) && abs(right_sample(6)) > 0
                            right_gaze = [double(right_sample(1)) * scale_x, ...
                                          double(right_sample(2)) * scale_y];
                            obj.validation_right_sample_store{pt_idx} = ...
                                [obj.validation_right_sample_store{pt_idx}; right_gaze];
                            obj.validation_right_eye_distance_store{pt_idx} = ...
                                [obj.validation_right_eye_distance_store{pt_idx}; abs(double(right_sample(6))) / 10.0];
                        end
                    end
                end
            end
        end

        function repeat_calibration_point(obj)
            activeEye = double(obj.config.active_eye);
            check_left  = (activeEye ~= 1);
            check_right = (activeEye ~= -1);

            for idx = 1:size(obj.validation_points, 1)
                left_samples  = obj.validation_left_sample_store{idx};
                right_samples = obj.validation_right_sample_store{idx};

                need_repeat = false;

                if check_left
                    if size(left_samples, 1) < 5
                        need_repeat = true;
                    else
                        left_res = obj.calculator.calculate_error_by_sliding_window(...
                            obj.validation_points(idx, :), left_samples, ...
                            obj.validation_left_eye_distance_store{idx});
                        if isempty(left_res.min_error) || left_res.min_error > obj.error_threshold
                            need_repeat = true;
                        end
                    end
                end

                if ~need_repeat && check_right
                    if size(right_samples, 1) < 5
                        need_repeat = true;
                    else
                        right_res = obj.calculator.calculate_error_by_sliding_window(...
                            obj.validation_points(idx, :), right_samples, ...
                            obj.validation_right_eye_distance_store{idx});
                        if isempty(right_res.min_error) || right_res.min_error > obj.error_threshold
                            need_repeat = true;
                        end
                    end
                end

                if need_repeat
                    obj.validation_left_sample_store{idx} = [];
                    obj.validation_left_eye_distance_store{idx} = [];
                    obj.validation_right_sample_store{idx} = [];
                    obj.validation_right_eye_distance_store{idx} = [];
                    obj.calibration_drawing_list = [obj.calibration_drawing_list, idx];
                end
            end

            if isempty(obj.calibration_drawing_list)
                obj.n_validation = 2;
            end
        end

        function draw_previewer(obj)
            [left_img, right_img] = getPreviewImages(obj.tracker);

            if isempty(left_img) || isempty(right_img)
                return;
            end

            left_img = imresize(left_img, obj.previewer_size);
            right_img = imresize(right_img, obj.previewer_size);

            left_tex = Screen('MakeTexture', obj.window, left_img);
            right_tex = Screen('MakeTexture', obj.window, right_img);

            left_rect = [
                double(obj.previewer_positions.left(1)), ...
                double(obj.previewer_positions.left(2)), ...
                double(obj.previewer_positions.left(1)) + double(obj.previewer_size(1)), ...
                double(obj.previewer_positions.left(2)) + double(obj.previewer_size(2))];
            right_rect = [
                double(obj.previewer_positions.right(1)), ...
                double(obj.previewer_positions.right(2)), ...
                double(obj.previewer_positions.right(1)) + double(obj.previewer_size(1)), ...
                double(obj.previewer_positions.right(2)) + double(obj.previewer_size(2))];

            Screen('DrawTexture', obj.window, left_tex, [], left_rect);
            Screen('DrawTexture', obj.window, right_tex, [], right_rect);

            Screen('Close', [left_tex, right_tex]);
        end

        function playBeepSound(obj)
            try
                if ~isempty(obj.beep_y)
                    sound(obj.beep_y, obj.beep_fs);
                end
            catch ME
                warning('CalibrationGraphics:soundFailed', 'Sound playback failed: %s', ME.message);
            end
        end

        function r = oval_rect(~, cx, cy, radius)
            %OVAL_RECT  Bounding rect for a circle centred at (cx, cy).
            r = double([cx - radius, cy - radius, cx + radius, cy + radius]);
        end

        function draw_boundary_rect(obj, color)
            %DRAW_BOUNDARY_RECT  Square boundary around screen centre.
            rect = [ ...
                double(obj.SCREEN_CENTER_X - obj.BOUNDARY_R), ...
                double(obj.SCREEN_CENTER_Y - obj.BOUNDARY_R), ...
                double(obj.SCREEN_CENTER_X + obj.BOUNDARY_R), ...
                double(obj.SCREEN_CENTER_Y + obj.BOUNDARY_R)];
            Screen('FrameRect', obj.window, double(color), rect, double(obj.LINE_THICK_BOUND));
        end

        function draw_face_texture(obj, tex, x, y, w, h)
            %DRAW_FACE_TEXTURE  Draw a preloaded face feedback texture without allocating per frame.
            if isempty(tex)
                return;
            end
            try
                destRect = double([x, y, x + w, y + h]);
                Screen('DrawTexture', obj.window, tex, [], destRect);
            catch ME
                warning('CalibrationGraphics:drawFaceFailed', 'draw_face_texture failed: %s', ME.message);
            end
        end

        function draw_face_image(obj, img_path, x, y, w, h)
            %DRAW_FACE_IMAGE  Backward-compatible face drawing using cached textures where possible.
            if contains(img_path, 'smiling-face') && ~isempty(obj.smiling_face_tex)
                obj.draw_face_texture(obj.smiling_face_tex, x, y, w, h);
                return;
            elseif contains(img_path, 'frowning-face') && ~isempty(obj.frowning_face_tex)
                obj.draw_face_texture(obj.frowning_face_tex, x, y, w, h);
                return;
            end

            tex = obj.make_rgba_texture(img_path);
            if isempty(tex)
                return;
            end
            try
                destRect = double([x, y, x + w, y + h]);
                Screen('DrawTexture', obj.window, tex, [], destRect);
            catch ME
                warning('CalibrationGraphics:drawFaceFailed', 'draw_face_image failed: %s', ME.message);
            end
            try
                Screen('Close', tex);
            catch
            end
        end

        function [titleTxt, optimalTxt, closeTxt, farTxt, noFaceTxt] = get_distance_bar_labels(obj)
            lang = lower(char(obj.config.lang));
            if any(strcmp(lang, {'zh', 'zh-cn', 'zh-sg'}))
                titleTxt = '屏幕距离';
                optimalTxt = '距离合适';
                closeTxt = '距离过近 · 请后移';
                farTxt = '距离过远 · 请靠近';
                noFaceTxt = '未检测到人脸';
            elseif any(strcmp(lang, {'zh-tw', 'zh-hk', 'zh-mo'}))
                titleTxt = '螢幕距離';
                optimalTxt = '距離合適';
                closeTxt = '距離過近 · 請後移';
                farTxt = '距離過遠 · 請靠近';
                noFaceTxt = '未檢測到人臉';
            elseif startsWith(lang, 'jp') || startsWith(lang, 'ja')
                titleTxt = '画面距離';
                optimalTxt = '距離適切';
                closeTxt = '近すぎます';
                farTxt = '遠すぎます';
                noFaceTxt = '顔未検出';
            elseif startsWith(lang, 'ko')
                titleTxt = '화면 거리';
                optimalTxt = '적정 거리';
                closeTxt = '너무 가까움';
                farTxt = '너무 멂';
                noFaceTxt = '얼굴 미감지';
            elseif startsWith(lang, 'fr')
                titleTxt = 'Distance écran';
                optimalTxt = 'Optimale';
                closeTxt = 'Trop proche';
                farTxt = 'Trop loin';
                noFaceTxt = 'Aucun visage';
            elseif startsWith(lang, 'es')
                titleTxt = 'Distancia';
                optimalTxt = 'Óptima';
                closeTxt = 'Muy cerca';
                farTxt = 'Muy lejos';
                noFaceTxt = 'Sin rostro';
            else
                titleTxt = 'Screen Distance';
                optimalTxt = 'Optimal';
                closeTxt = 'Too Close';
                farTxt = 'Too Far';
                noFaceTxt = 'No Face';
            end
        end

        function draw_rounded_rect_filled(obj, x, y, w, h, radius, color)
            %DRAW_ROUNDED_RECT_FILLED Draw a smooth convex rounded rectangle via PTB FillPoly.
            w = double(w);
            h = double(h);
            if w <= 0 || h <= 0
                return;
            end
            x = double(x);
            y = double(y);
            r = max(0.0, min([double(radius), w / 2.0, h / 2.0]));
            if r < 0.5
                Screen('FillRect', obj.window, double(color), [x, y, x + w, y + h]);
                return;
            end
            steps = 8;
            a1 = linspace(-pi / 2.0, 0.0, steps + 1);
            a2 = linspace(0.0, pi / 2.0, steps + 1);
            a3 = linspace(pi / 2.0, pi, steps + 1);
            a4 = linspace(pi, 1.5 * pi, steps + 1);
            px = [ ...
                (x + w - r) + r * cos(a1), ...
                (x + w - r) + r * cos(a2), ...
                (x + r) + r * cos(a3), ...
                (x + r) + r * cos(a4)];
            py = [ ...
                (y + r) + r * sin(a1), ...
                (y + h - r) + r * sin(a2), ...
                (y + h - r) + r * sin(a3), ...
                (y + r) + r * sin(a4)];
            Screen('FillPoly', obj.window, double(color), [px(:), py(:)], 1);
        end

        function draw_distance_label(obj, txt, fontSize, color, rect, alignMode)
            Screen('TextSize', obj.window, double(fontSize));
            winBox = double([rect(1), rect(2), rect(1) + rect(3), rect(2) + rect(4)]);
            if strcmp(alignMode, 'left')
                DrawFormattedText(obj.window, char(txt), winBox(1), 'center', double(color), [], [], [], [], [], winBox);
            elseif strcmp(alignMode, 'right')
                DrawFormattedText(obj.window, char(txt), 'right', 'center', double(color), [], [], [], [], [], winBox);
            else
                DrawFormattedText(obj.window, char(txt), 'center', 'center', double(color), [], [], [], [], [], winBox);
            end
            Screen('TextSize', obj.window, obj.font_size);
        end

        function draw_distance_bar(obj, face_mm_z, has_face)
            %DRAW_DISTANCE_BAR Render a polished floating face-distance gauge (50-70 cm optimal).
            [titleTxt, optimalTxt, closeTxt, farTxt, noFaceTxt] = obj.get_distance_bar_labels();

            bg = double(obj.bg_color);
            if numel(bg) == 1
                bg = [bg, bg, bg];
            end
            lum = 0.299 * bg(1) + 0.587 * bg(2) + 0.114 * bg(3);
            isDark = lum < 120.0;

            if has_face && isfinite(face_mm_z) && face_mm_z ~= 0
                raw_cm = abs(double(face_mm_z)) / 10.0;
                if isnan(obj.smoothed_distance_cm)
                    obj.smoothed_distance_cm = raw_cm;
                else
                    obj.smoothed_distance_cm = obj.DIST_SMOOTH_ALPHA * raw_cm + ...
                        (1.0 - obj.DIST_SMOOTH_ALPHA) * obj.smoothed_distance_cm;
                end
                dist_cm = obj.smoothed_distance_cm;
                hasValid = true;
            else
                obj.smoothed_distance_cm = NaN;
                dist_cm = NaN;
                hasValid = false;
            end

            if isDark
                cardBg = [30, 41, 59];
                cardBorder = [51, 65, 85];
                shadowNear = [0, 0, 0, 75];
                shadowFar = [0, 0, 0, 40];
                trackBg = [51, 65, 85];
                safeZoneBg = [6, 95, 70];
                safeZoneCore = [16, 185, 129, 195];
                safeTickColor = [52, 211, 153];
                primaryText = [248, 250, 252];
                mutedText = [148, 163, 184];
                optimalTickText = [52, 211, 153];
            else
                if lum > 235.0
                    cardBg = [248, 250, 252];
                else
                    cardBg = [255, 255, 255];
                end
                cardBorder = [226, 232, 240];
                shadowNear = [15, 23, 42, 18];
                shadowFar = [15, 23, 42, 10];
                trackBg = [226, 232, 240];
                safeZoneBg = [167, 243, 208];
                safeZoneCore = [16, 185, 129, 170];
                safeTickColor = [16, 185, 129];
                primaryText = [15, 23, 42];
                mutedText = [100, 116, 139];
                optimalTickText = [5, 150, 105];
            end

            if ~hasValid
                accent = [148, 163, 184];
                if isDark
                    badgeBg = [51, 65, 85];
                    badgeFg = [203, 213, 225];
                else
                    badgeBg = [241, 245, 249];
                    badgeFg = [100, 116, 139];
                end
                valueColor = [148, 163, 184];
                statusTxt = noFaceTxt;
                valueTxt = '-- cm';
            elseif dist_cm >= obj.DIST_OPTIMAL_MIN_CM && dist_cm <= obj.DIST_OPTIMAL_MAX_CM
                accent = [16, 185, 129];
                if isDark
                    badgeBg = [6, 78, 59];
                    badgeFg = [110, 231, 183];
                else
                    badgeBg = [209, 250, 229];
                    badgeFg = [4, 120, 87];
                end
                valueColor = primaryText;
                statusTxt = optimalTxt;
                valueTxt = sprintf('%.1f cm', dist_cm);
            elseif (dist_cm >= obj.DIST_OPTIMAL_MIN_CM - obj.DIST_CAUTION_MARGIN_CM && dist_cm < obj.DIST_OPTIMAL_MIN_CM) || ...
                   (dist_cm > obj.DIST_OPTIMAL_MAX_CM && dist_cm <= obj.DIST_OPTIMAL_MAX_CM + obj.DIST_CAUTION_MARGIN_CM)
                accent = [245, 158, 11];
                if isDark
                    badgeBg = [120, 53, 15];
                    badgeFg = [253, 230, 138];
                    valueColor = [251, 191, 36];
                else
                    badgeBg = [254, 243, 199];
                    badgeFg = [180, 83, 9];
                    valueColor = [217, 119, 6];
                end
                if dist_cm < obj.DIST_OPTIMAL_MIN_CM
                    statusTxt = closeTxt;
                else
                    statusTxt = farTxt;
                end
                valueTxt = sprintf('%.1f cm', dist_cm);
            else
                accent = [239, 68, 68];
                if isDark
                    badgeBg = [127, 29, 29];
                    badgeFg = [252, 165, 165];
                    valueColor = [248, 113, 113];
                else
                    badgeBg = [254, 226, 226];
                    badgeFg = [185, 28, 28];
                    valueColor = [220, 38, 38];
                end
                if dist_cm < obj.DIST_OPTIMAL_MIN_CM
                    statusTxt = closeTxt;
                else
                    statusTxt = farTxt;
                end
                valueTxt = sprintf('%.1f cm', dist_cm);
            end

            winW = double(obj.config.screen_width_pix);
            winH = double(obj.config.screen_height_pix);
            cardW = min(640.0, max(440.0, round(winW * 0.40)));
            cardH = 116.0;
            cardX = round(winW / 2.0 - cardW / 2.0);
            cardY = min(round(winH / 2.0 + obj.BOUNDARY_R + 28.0), winH - cardH - 22.0);
            cardR = 18.0;

            % Layered soft shadow + razor-sharp 1 px border + elevated card body
            obj.draw_rounded_rect_filled(cardX - 1, cardY + 5, cardW + 2, cardH, cardR + 1, shadowFar);
            obj.draw_rounded_rect_filled(cardX, cardY + 2, cardW, cardH, cardR, shadowNear);
            obj.draw_rounded_rect_filled(cardX, cardY, cardW, cardH, cardR, cardBorder);
            obj.draw_rounded_rect_filled(cardX + 1, cardY + 1, cardW - 2, cardH - 2, cardR - 1, cardBg);

            padX = 26.0;
            % Header row
            dotX = cardX + padX + 6.0;
            dotY = cardY + 28.0;
            if hasValid
                Screen('FillOval', obj.window, double([accent, 48]), obj.oval_rect(dotX, dotY, 9.0));
            end
            Screen('FillOval', obj.window, double(accent), obj.oval_rect(dotX, dotY, 5.0));
            obj.draw_distance_label(titleTxt, 17, primaryText, [cardX + padX + 20.0, cardY + 14.0, 175.0, 28.0], 'left');

            badgeW = min(192.0, max(136.0, round(cardW * 0.29)));
            badgeH = 26.0;
            badgeX = cardX + round((cardW - badgeW) / 2.0);
            badgeY = cardY + 15.0;
            obj.draw_rounded_rect_filled(badgeX, badgeY, badgeW, badgeH, 13.0, badgeBg);
            obj.draw_distance_label(statusTxt, 14, badgeFg, [badgeX, badgeY, badgeW, badgeH], 'center');

            obj.draw_distance_label(valueTxt, 23, valueColor, [cardX + cardW - padX - 138.0, cardY + 12.0, 138.0, 32.0], 'right');

            % Track rail + centered 50-70 cm emerald target band
            trackX = cardX + padX;
            trackW = cardW - 2.0 * padX;
            trackY = cardY + 58.0;
            trackH = 14.0;
            trackCY = trackY + trackH / 2.0;
            spanCM = obj.DIST_BAR_MAX_CM - obj.DIST_BAR_MIN_CM;

            obj.draw_rounded_rect_filled(trackX, trackY, trackW, trackH, trackH / 2.0, trackBg);

            optX0 = trackX + round(trackW * (obj.DIST_OPTIMAL_MIN_CM - obj.DIST_BAR_MIN_CM) / spanCM);
            optX1 = trackX + round(trackW * (obj.DIST_OPTIMAL_MAX_CM - obj.DIST_BAR_MIN_CM) / spanCM);
            optW = max(8.0, optX1 - optX0);
            optMidX = round((optX0 + optX1) / 2.0);

            obj.draw_rounded_rect_filled(optX0, trackY, optW, trackH, 2.0, safeZoneBg);
            obj.draw_rounded_rect_filled(optX0 + 1, trackY + 2, max(4.0, optW - 2.0), trackH - 4.0, 2.0, safeZoneCore);

            % Precision 50 cm / 70 cm boundary ticks + subtle 60 cm centre notch
            Screen('DrawLine', obj.window, double(safeTickColor), optX0, trackY - 4, optX0, trackY + trackH + 4, 2);
            Screen('DrawLine', obj.window, double(safeTickColor), optX1, trackY - 4, optX1, trackY + trackH + 4, 2);
            Screen('DrawLine', obj.window, [255, 255, 255, 200], optMidX, trackY + 3, optMidX, trackY + trackH - 3, 1);

            % Active multi-layer glowing thumb knob
            if hasValid
                clamped = max(obj.DIST_BAR_MIN_CM, min(obj.DIST_BAR_MAX_CM, dist_cm));
                ratio = (clamped - obj.DIST_BAR_MIN_CM) / spanCM;
                thumbX = trackX + round(ratio * trackW);
                Screen('FillOval', obj.window, double([accent, 72]), obj.oval_rect(thumbX, trackCY, 15.0));
                Screen('FillOval', obj.window, [15, 23, 42, 46], obj.oval_rect(thumbX, trackCY + 1.0, 11.0));
                Screen('FillOval', obj.window, [255, 255, 255], obj.oval_rect(thumbX, trackCY, 11.0));
                Screen('FillOval', obj.window, double(accent), obj.oval_rect(thumbX, trackCY, 8.0));
                Screen('FillOval', obj.window, [255, 255, 255], obj.oval_rect(thumbX, trackCY, 3.0));
            end

            % Precision ruler ticks (30, 50, 60, 70, 90 cm)
            tickY = cardY + 84.0;
            tickH = 20.0;
            obj.draw_distance_label('30 cm', 13, mutedText, [trackX, tickY, 64.0, tickH], 'left');
            obj.draw_distance_label('50 cm', 13, optimalTickText, [optX0 - 32.0, tickY, 64.0, tickH], 'center');
            obj.draw_distance_label('60 cm', 13, mutedText, [optMidX - 32.0, tickY, 64.0, tickH], 'center');
            obj.draw_distance_label('70 cm', 13, optimalTickText, [optX1 - 32.0, tickY, 64.0, tickH], 'center');
            obj.draw_distance_label('90 cm', 13, mutedText, [trackX + trackW - 64.0, tickY, 64.0, tickH], 'right');
        end

        function draw_text_centered_at(obj, text, cx, cy)
            %DRAW_TEXT_CENTERED_AT  Draw a single line of text centred at (cx, cy).
            Screen('TextSize', obj.window, obj.font_size);
            text = char(text);
            bounds = Screen('TextBounds', obj.window, text);
            text_w = double(bounds(3) - bounds(1));
            text_h = double(bounds(4) - bounds(2));
            DrawFormattedText(obj.window, text, ...
                double(cx) - text_w / 2.0, double(cy) - text_h / 2.0, obj.BLACK);
        end

        function clearCalibrationSceen(obj)
            Screen('FillRect', obj.window, obj.bg_color);
            Screen('Flip', obj.window);
        end
    end

    methods (Access = private)
        function tex = make_rgba_texture(obj, img_path)
            tex = [];
            if isempty(img_path) || ~exist(img_path, 'file')
                return;
            end
            try
                [img, ~, alpha] = imread(img_path);
                if size(img, 3) == 3 && ~isempty(alpha)
                    img(:, :, 4) = alpha;
                end
                tex = Screen('MakeTexture', obj.window, img);
            catch ME
                warning('CalibrationGraphics:loadTextureFailed', ...
                    'Could not load texture "%s": %s', img_path, ME.message);
            end
        end

        function ensure_previewer_started(obj)
            if obj.config.face_previewing && ~obj.previewer_started
                try
                    statusInit = facePreviewerInit(obj.tracker, '127.0.0.1', 5000);
                    if statusInit == 0
                        statusStart = facePreviewerStart(obj.tracker);
                        obj.previewer_started = (statusStart == 0);
                    end
                catch ME
                    warning('CalibrationGraphics:previewerStartFailed', ...
                        'Failed to start face previewer: %s', ME.message);
                end
            end
        end

        function stop_previewer_if_running(obj)
            if obj.previewer_started
                try
                    facePreviewerStop(obj.tracker);
                catch
                end
                obj.previewer_started = false;
            end
        end

        function save_validation_summary(obj, summary)
            try
                sessName = char(obj.config.session_name);
                if isempty(strtrim(sessName))
                    sessName = 'default_session';
                end
                calibrationDir = fullfile(pwd, 'calibration', sessName);
                if ~exist(calibrationDir, 'dir')
                    mkdir(calibrationDir);
                end
                outFile = fullfile(calibrationDir, ...
                    sprintf('validation_%s.json', char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'))));
                payload = struct( ...
                    'session_name', sessName, ...
                    'cali_mode', double(obj.config.cali_mode), ...
                    'active_eye', double(obj.config.active_eye), ...
                    'screen_width_pix', double(obj.config.screen_width_pix), ...
                    'screen_height_pix', double(obj.config.screen_height_pix), ...
                    'points', summary);
                fid = fopen(outFile, 'w');
                if fid ~= -1
                    c = onCleanup(@() fclose(fid));
                    fprintf(fid, '%s', jsonencode(payload));
                    clear c;
                end
            catch ME
                warning('CalibrationGraphics:saveValidationFailed', ...
                    'Could not save validation result: %s', ME.message);
            end
        end
    end
end
