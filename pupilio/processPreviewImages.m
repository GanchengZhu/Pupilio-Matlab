function [left_preview, right_preview] = processPreviewImages(tracker, ...
    left_img, right_img, eye_rects, pupil_centers, glint_centers)
%PROCESSPREVIEWIMAGES Compose grayscale camera previews with magnified eye-patch strips.

    left_preview = [];
    right_preview = [];

    if isempty(left_img) || isempty(right_img) || ...
       numel(eye_rects) < 16 || numel(pupil_centers) < 8 || numel(glint_centers) < 8
        return;
    end

    % Constants (all double to avoid MATLAB int32 floor/arithmetic errors)
    IMG_HEIGHT    = 1024;
    IMG_WIDTH     = 1280;
    FRAME_WARNING = 255;  % White for warning
    FRAME_SUCCESS = 150;  % Gray for success
    FRAME_WIDTH   = 8;

    imgs = {left_img, right_img};

    % Create grayscale canvases for magnified eye patches below each camera view
    canvas_size = [IMG_WIDTH - IMG_HEIGHT, IMG_WIDTH / 2];
    eyes_canvas = {
        {128 * ones(canvas_size, 'uint8'), 128 * ones(canvas_size, 'uint8')}, ...
        {128 * ones(canvas_size, 'uint8'), 128 * ones(canvas_size, 'uint8')}
    };

    preview_imgs = zeros(2, IMG_WIDTH, IMG_WIDTH, 'uint8');

    % Organize rects and feature centers (4 eyes: 2 per camera)
    rects = {
        {eye_rects(1:4),  eye_rects(5:8)}, ...
        {eye_rects(9:12), eye_rects(13:16)}
    };

    pupil_center_list = {
        {pupil_centers(1:2), pupil_centers(3:4)}, ...
        {pupil_centers(5:6), pupil_centers(7:8)}
    };

    glint_center_list = {
        {glint_centers(1:2), glint_centers(3:4)}, ...
        {glint_centers(5:6), glint_centers(7:8)}
    };

    % Determine which eye slot is masked in monocular mode
    activeEye = 0;
    if isstruct(tracker) && isfield(tracker, 'config') && ~isempty(tracker.config) && ...
       (isprop(tracker.config, 'active_eye') || isfield(tracker.config, 'active_eye'))
        activeEye = double(tracker.config.active_eye);
    end

    if activeEye == -1
        patch_mask_index = 2;
    elseif activeEye == 1
        patch_mask_index = 1;
    else
        patch_mask_index = -1;
    end

    % Process each camera image and extract eye patches
    eye_patches = cell(1, 2);
    img_frame_colors = [FRAME_SUCCESS, FRAME_SUCCESS];

    for img_idx = 1:2
        img = imgs{img_idx};
        [img_h, img_w] = size(img);
        patches = cell(1, 2);

        for patch_idx = 1:2
            is_masked = (patch_idx == patch_mask_index);
            patch_color = FRAME_SUCCESS;

            rect = double(rects{img_idx}{patch_idx});
            x1 = round(rect(1)) + 1;
            y1 = round(rect(2)) + 1;
            w  = round(rect(3));
            h  = round(rect(4));
            x2 = x1 + w - 1;
            y2 = y1 + h - 1;

            if w <= 0 || h <= 0
                patch = zeros(96, 96, 'uint8');
                if ~is_masked
                    patch_color = FRAME_WARNING;
                end
            elseif x1 < 1 || y1 < 1 || x2 > img_w || y2 > img_h || x1 > x2 || y1 > y2
                patch = zeros(96, 96, 'uint8');
                if ~is_masked
                    patch_color = FRAME_WARNING;
                end
            else
                patch = img(y1:y2, x1:x2);
            end

            pupil_xy = double(pupil_center_list{img_idx}{patch_idx});
            glint_xy = double(glint_center_list{img_idx}{patch_idx});

            [patch_h, patch_w] = size(patch);
            px_raw = pupil_xy(1) + 1;
            py_raw = pupil_xy(2) + 1;
            if w > 0 && h > 0 && x1 <= px_raw && px_raw <= x2 && y1 <= py_raw && py_raw <= y2
                pupil_x = px_raw - x1 + 1;
                pupil_y = py_raw - y1 + 1;
                patch = drawCircle(patch, pupil_x, pupil_y, 5, 255);
            elseif ~is_masked
                patch_color = FRAME_WARNING;
            end

            gx_raw = glint_xy(1) + 1;
            gy_raw = glint_xy(2) + 1;
            if w > 0 && h > 0 && x1 <= gx_raw && gx_raw <= x2 && y1 <= gy_raw && gy_raw <= y2
                glint_x = gx_raw - x1 + 1;
                glint_y = gy_raw - y1 + 1;
                patch = drawCircle(patch, glint_x, glint_y, 3, 200);
            elseif ~is_masked
                patch_color = FRAME_WARNING;
            end

            if patch_color == FRAME_WARNING && ~is_masked
                img_frame_colors(img_idx) = FRAME_WARNING;
            end

            if w > 0 && h > 0
                patch = drawRectangle(patch, [1, 1, patch_w, patch_h], patch_color, 6);
            end

            patches{patch_idx} = patch;
        end
        eye_patches{img_idx} = patches;
    end

    % Arrange eye patches on canvases (all arithmetic in double)
    margin = 10;
    for canvas_idx = 1:2
        for rect_idx = 1:2
            if rect_idx == patch_mask_index
                continue;
            end

            patch = eye_patches{canvas_idx}{rect_idx};
            [patch_h, patch_w] = size(patch);
            if patch_h <= 0 || patch_w <= 0
                continue;
            end

            [canvas_h, canvas_w] = size(eyes_canvas{canvas_idx}{rect_idx});
            scale = min([(double(canvas_w) - 2 * margin) / double(patch_w), ...
                         (double(canvas_h) - 2 * margin) / double(patch_h)]);
            new_w = max(1, min(double(canvas_w), round(double(patch_w) * scale)));
            new_h = max(1, min(double(canvas_h), round(double(patch_h) * scale)));

            resized_patch = imresize(patch, [new_h, new_w]);

            start_x = floor((double(canvas_w) - new_w) / 2);
            start_y = floor((double(canvas_h) - new_h) / 2);

            eyes_canvas{canvas_idx}{rect_idx}(start_y + 1:start_y + new_h, start_x + 1:start_x + new_w) = resized_patch;
        end
    end

    % Create final composite preview images
    for idx = 1:2
        original_img = imgs{idx};
        frame_color  = img_frame_colors(idx);
        eye1_canvas  = eyes_canvas{idx}{1};
        eye2_canvas  = eyes_canvas{idx}{2};

        [orig_h, orig_w] = size(original_img);
        if orig_h > IMG_HEIGHT || orig_w > IMG_WIDTH
            scale = min(IMG_HEIGHT / double(orig_h), IMG_WIDTH / double(orig_w));
            original_img = imresize(original_img, [max(1, round(orig_h * scale)), max(1, round(orig_w * scale))]);
            [orig_h, orig_w] = size(original_img);
        end

        eye1_canvas  = drawRectangle(eye1_canvas,  [1, 1, size(eye1_canvas, 2), size(eye1_canvas, 1)],   frame_color, 2);
        eye2_canvas  = drawRectangle(eye2_canvas,  [1, 1, size(eye2_canvas, 2), size(eye2_canvas, 1)],   frame_color, 2);
        original_img = drawRectangle(original_img, [1, 1, orig_w, orig_h],                               frame_color, FRAME_WIDTH);

        start_y = max(0, floor((IMG_HEIGHT - double(orig_h)) / 2));
        start_x = max(0, floor((IMG_WIDTH  - double(orig_w)) / 2));
        preview_imgs(idx, start_y + 1:start_y + orig_h, start_x + 1:start_x + orig_w) = original_img;

        [canvas_h, canvas_w] = size(eye1_canvas);
        combined_canvas = zeros(canvas_h, 2 * canvas_w, 'uint8');
        combined_canvas(:, 1:canvas_w) = eye1_canvas;
        combined_canvas(:, canvas_w + 1:2 * canvas_w) = eye2_canvas;

        preview_imgs(idx, IMG_HEIGHT + 1:IMG_HEIGHT + canvas_h, 1:2 * canvas_w) = combined_canvas;
    end

    left_preview  = squeeze(preview_imgs(1, :, :));
    right_preview = squeeze(preview_imgs(2, :, :));
end

% Helper function to draw a filled circle
function img = drawCircle(img, cx, cy, radius, color)
    [h, w] = size(img);
    [x, y] = meshgrid(1:w, 1:h);
    cx = double(cx);
    cy = double(cy);
    radius = double(radius);
    mask = (x - cx).^2 + (y - cy).^2 <= radius^2;
    img(mask) = color;
end

% Helper function to draw a rectangle outline
function img = drawRectangle(img, rect, color, lineWidth)
    x1 = double(rect(1));
    y1 = double(rect(2));
    x2 = double(rect(3));
    y2 = double(rect(4));
    lineWidth = double(lineWidth);
    color = uint8(color);
    [h, w] = size(img);

    if h <= 0 || w <= 0
        return;
    end

    for i = 0:lineWidth-1
        x_left  = min(max(round(x1 + i), 1), w);
        x_right = min(max(round(x2 - i), 1), w);
        y_range = min(max(round(y1), 1), h):min(max(round(y2), 1), h);
        img(y_range, x_left)  = color;
        img(y_range, x_right) = color;
    end

    for i = 0:lineWidth-1
        y_top    = min(max(round(y1 + i), 1), h);
        y_bottom = min(max(round(y2 - i), 1), h);
        x_range  = min(max(round(x1), 1), w):min(max(round(x2), 1), w);
        img(y_top, x_range)    = color;
        img(y_bottom, x_range) = color;
    end
end
