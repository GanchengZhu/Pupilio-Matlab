function [left_preview, right_preview] = getPreviewImages(trackerHandler)
%GETPREVIEWIMAGES Fetch raw camera preview images and render composite eye-patch previews.
%   [left_preview, right_preview] = getPreviewImages(trackerHandler)
%   Returns empty arrays if preview image capture fails.

    left_preview = [];
    right_preview = [];

    [status, preview_left_img, preview_right_img, eye_rects, pupil_centers, glint_centers] = ...
        facePreviewerGetImages(trackerHandler);

    if status ~= 0 || isempty(preview_left_img) || isempty(preview_right_img)
        return;
    end

    [left_preview, right_preview] = processPreviewImages(trackerHandler, ...
        preview_left_img, preview_right_img, eye_rects, pupil_centers, glint_centers);
end
