
<div align="left">

# Pupil.IO Matlab Integration 

</div>

**Pupilio-Matlab** is a lightweight Matlab package developed by Hangzhou Shenning Technology Co., Ltd., designed to drive and control the Pupil.IO Eye Tracker. It offers a user-friendly interface for ease of use, providing functionalities for eye-tracking data recording, calibration, and validation. Pupilio seamlessly integrates with platforms such as PsychToolBox.

## The Pupil.IO eye-tracker

<div align="left">
  <a href="https://raw.githubusercontent.com/GanchengZhu/Pupilio/refs/heads/master/docs/_static/images/intro/about/pupilio_c.PNG">
    <img width="390" height="351" src="https://raw.githubusercontent.com/GanchengZhu/Pupilio/refs/heads/master/docs/_static/images/intro/about/pupilio_c.PNG">
  </a>
</div>

[Pupil.IO](https://www.deep-gaze.com/) is a high-speed, high-precision eye-tracking system featuring an all-in-one (AIO) plug-and-play design that is ideal for both scientific research and clinical applications. With minimal setup (just power on and start tracking), it delivers lab-grade accuracy in a compact, user-friendly form factor.

- **Precision Tracking**: Capture high-frequency eye movement and pupil dynamics with lab-grade accuracy.
- **Seamless Psychtoolbox Compatibility**: Native MATLAB `loadlibrary` bindings with Psychtoolbox calibration, validation, and real-time gaze cursor utilities.
- **Offline Simulation & Persistence**: Built-in simulation mode (`DummyPupilioET.dll`) for hardware-free script development, plus DeepGaze 2.4.7+ calibration persistence (`saveCalibrationParam` / `loadCalibrationParam`).
- **Intuitive Workflow**: Simplified calibration, validation, recording, event triggering, and offline I-DT event detection with minimal setup.

### Specifications
| Specifications                 | AIO <br/>(Commercial Use) | PRO<br/>(Research)    | DVS-2K¹<br/>(Premier Research) |
|:-------------------------------|:--------------------------|:----------------------|:-------------------------------|
| Sampling Rate                  | 200 Hz                    | 200 Hz / 400 Hz       | 2000 Hz                        |
| Tracking Accuracy              | 0.5-1.0 deg               | 0.3-0.8 deg           | 0.3-0.8 deg                    |
| Spatial Precision²             | 0.01/0.07 deg             | 0.02/0.09 deg         | 0.02 deg                       |
| System Latency³                | 12.16 ms / SD = 1.22      | 4.91 ms / SD = 1.42   | 2.5 ms                         |
| Tracking Algorithm             | Neural Network            | Neural Network        | Neural Network                 |
| Development Support            | C++/Python/Matlab         | C++/Python/Matlab     | C++/Python/Matlab              |
| Operating System               | Windows 11                | Windows 11            | Windows 11                     |
| Head Support                   | No                        | No                    | Yes                            |
| Head Box⁴                      | 28 x 28 cm @ 70 cm        | 28 x 28 cm @ 70 cm    | -                              |
| Psychology Experiment Software | PsychoPy/PsychToolBox     | PsychoPy/PsychToolBox | PsychoPy/PsychToolBox          |
| Research Support               | No                        | Yes                   | Yes                            |

<sup>1</sup> DVS-2K edition available in Q4 2026. Final specifications subject to change.<br>
<sup>2</sup> S2S-RMS, measured using artificial eyes with the filter turned on/off.<br>
<sup>3</sup> Measured against an industry-standard eye-tracker operating at 2000 Hz.<br>
<sup>4</sup> When operating at 200 Hz and both eyes are reliably tracked at a camera-to-eye distance of 70 cm.

## Installation

Copy the "pupilio" folder to your computer and addpath to this folder.

# Quick Start

Here is a minimal example to get started with Pupilio in MATLAB. It initializes the tracker, runs calibration, records for a few seconds, and saves the data to a CSV file.

## Minimal Working Example

```matlab
% Initialize tracker with default configuration
config = DefaultConfig();
config.lang = "en-US";
config.cali_mode = 2;
config.face_previewing = 1;
config.look_ahead = 2;
config.sampling_rate = 400;

[success, tracker] = initializeTracker(config);
if ~success
    error('Tracker initialization failed');
end

% Create a session
createSession(tracker, 'quick_start');

% Open a Psychtoolbox window
PsychDefaultSetup(2);
Screen('Preference', 'SkipSyncTests', 1);
Screen('Preference', 'Verbosity', 0);
screenNum = max(Screen('Screens'));
[window, windowRect] = Screen('OpenWindow', screenNum, [128 128 128]);

% Calibrate (with validation)
cali = CalibrationGraphics(tracker, window);
cali.draw(true);

% Start recording
startSampling(tracker);
WaitSecs(0.1);   % 100 ms warm-up

% Display a message and record for 5 seconds
DrawFormattedText(window, 'Recording... will stop in 5 seconds', ...
    'center', 'center', [0 0 0]);
Screen('Flip', window);
WaitSecs(5);

% Stop recording
stopSampling(tracker);
WaitSecs(0.2);

% Save the recorded data
dataDir = fullfile(pwd, 'data');
if ~exist(dataDir, 'dir')
    mkdir(dataDir);
end
saveDataTo(tracker, fullfile(dataDir, 'quick_start.csv'));

% Release the tracker and close the window
releaseTracker(tracker);
sca;
```

## Step-by-Step Explanation

| Step | Purpose |
| --- | --- |
| `DefaultConfig()` | Creates a configuration object with sensible defaults. Override any field (`lang`, `cali_mode`, `look_ahead`, `sampling_rate`, ...) before passing it to `initializeTracker`. |
| `initializeTracker(config)` | Loads `PupilioET.dll`, applies the configuration, and brings the tracker to a ready state. Returns `success` and a `tracker` handle. |
| `createSession(tracker, name)` | Opens a named session. Data is buffered in a temporary folder and written out by `saveDataTo`. |
| `CalibrationGraphics(...); cali.draw(true)` | Runs the full calibration UI, with validation enabled (`true`). Pass `false` to skip validation. |
| `startSampling` / `stopSampling` | Begin and end recording. Call `WaitSecs(0.1)` after `startSampling` to let the buffer fill before the first sample is used. |
| `saveDataTo(tracker, path)` | Writes the buffered samples to a CSV file. The parent directory must exist. |
| `releaseTracker(tracker); sca;` | Frees tracker resources and closes the Psychtoolbox window. Always run both, even on error. |

## Common Configuration Options

```matlab
config.cali_mode       = 2;       % 0 = skip, 2 = two-point, 5 = five-point, 9 = nine-point
config.look_ahead      = 2;       % heuristic filter window (0-4)
config.active_eye      = 0;       % 0 = binocular, -1 = left only, 1 = right only
config.sampling_rate   = 400;     % 200 or 400 Hz; auto-falls back to 200 if unsupported
config.face_previewing = true;    % show live face preview during calibration
config.manual_calibration = false;% true = EyeLink-style manual calibration (Space/Enter accept, BackSpace cancel/prev)
config.simulation_mode = false;   % true = use DummyPupilioET.dll without hardware
config.cali_param_path = '';      % optional saved cali.bin path (DeepGaze 2.4.7+)
config.lang            = 'en-US'; % UI language (en-US, zh-CN, zh-HK, fr-FR, es-ES, jp-JP, ko-KR)
```

## Notes

- **Cleanup on error.** Wrap the body in `try` / `catch` and put `releaseTracker` + `sca` in the cleanup section, as shown in the longer demos (`picture_viewing_task.m`, `video_viewing_task.m`). This prevents the tracker from being left open if an exception occurs mid-run.

- **File encoding.** Set `config.lang` explicitly. Psychtoolbox's default text encoding can garble non-ASCII strings on some Windows installations.

- **Track a different stimulus.** Replace the 5-second wait with your own drawing loop — read gaze with `[ok, left, right, bino, ts] = estimateGaze(tracker)` or `[ok, left, right, bino] = getCurrentGaze(tracker)` on each frame. See [`picture_viewing_task.m`](./pupilio_example/picture_viewing/picture_viewing_task.m) for a complete example with gaze cursors.

- **Event markers.** Call `sendTrigger(tracker, code)` to stamp a non-negative integer marker into the recorded stream at any point (e.g. stimulus onset).

- **Calibration persistence (DeepGaze 2.4.7+).** After a successful calibration, call `saveCalibrationParam(tracker, 'cali.bin')` to export the 168-byte calibration blob. On subsequent runs, set `config.cali_param_path = 'cali.bin'` before `initializeTracker(config)` (or call `loadCalibrationParam(tracker, 'cali.bin')`) to skip recalibration.

- **Diagnostics.** Call `getLastError(tracker)` to retrieve detailed error text reported by the native DLL.

## Configuration Reference

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `cali_mode` | `int32` | `2` | Calibration target count: `0` (skip), `2` (two-point), `5` (five-point), or `9` (nine-point). |
| `look_ahead` | `int32` | `2` | Heuristic filter window size (`0`–`4`). |
| `sampling_rate` | `int32` | `0` | `0` = auto-select. `200` or `400` Hz. Auto-falls back to `200` if unsupported. |
| `active_eye` | `int32` | `0` | `0` = binocular, `-1` = left only, `1` = right only. |
| `enable_kappa_verification` | `logical` | `true` | Enable kappa-angle verification after calibration. |
| `face_previewing` | `logical` | `true` | Show live camera preview during calibration. |
| `manual_calibration` | `logical` | `false` | EyeLink-style manual calibration (`Space`/`Enter` accepts target, `BackSpace` cancels or steps back). Overridable per call via `cali.draw(validate, bg_color, skip_pos_adjust, manual)`. |
| `simulation_mode` | `logical` | `false` | Load `DummyPupilioET.dll` for hardware-free simulation and testing. |
| `cali_param_path` | `char` | `''` | Optional path to a saved calibration parameter file (`cali.bin`) loaded during `initializeTracker`. |
| `lang` | `char` | `'zh-CN'` | UI language. See list below. |
| `enable_debug_logging` | `logical` | `false` | Write native debug logs to `log_directory`. |
| `enable_validation_result_saving` | `logical` | `true` | Save validation accuracy summary JSON under `./calibration/<session_name>/`. |

### Supported Languages

| Code | Language |
| --- | --- |
| `en-US` | English |
| `zh-CN` | Simplified Chinese |
| `zh-HK` | Traditional Chinese (Hong Kong) |
| `zh-TW` | Traditional Chinese (Taiwan) |
| `fr-FR` | French |
| `es-ES` | Spanish |
| `jp-JP` | Japanese |
| `ko-KR` | Korean |

## Typical Workflow

```text
┌──────────────────┐
│  DefaultConfig   │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ initializeTracker│
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ createSession    │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ CalibrationGraphics ────► cali.draw(validate)
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│  startSampling   │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│  Experiment Loop │  ◄─── estimateGaze / sendTrigger
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│  stopSampling    │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│  saveDataTo      │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ releaseTracker   │
│      sca         │
└──────────────────┘
```

## Troubleshooting

> **Tracker initialization failed**
>
> - Verify `PupilioET.dll` exists at `lib/PupilioET.dll` relative to `initializeTracker.m`.
> - Confirm the tracker is connected and powered on.
> - Check that no other application is holding the device open.

> **Calibration window does not appear**
>
> - Ensure Psychtoolbox is installed: `PsychtoolboxVersion`.
> - Try `Screen('Preference', 'SkipSyncTests', 1)` as shown in the example.

> **Sampling returns zeros**
>
> - Call `startSampling` and wait at least one frame (`WaitSecs(0.1)`) before reading.
> - Verify `gazeSuccess` from `estimateGaze` is nonzero before using the returned values.

## See Also

- [`quick_start.m`](./pupilio_example/quick_start/quick_start.m) — minimal recording example.
- [`picture_viewing_task.m`](./pupilio_example/picture_viewing/picture_viewing_task.m) — full example with gaze cursors, triggers, and image stimuli.
- [`video_viewing_task.m`](./pupilio_example/video_playback/video_viewing_task.m) — video playback with real-time gaze tracking.
- [`fixation_stability.m`](./pupilio_example/fixation_stability/fixation_stability.m) — minimal gaze-cursor demo.
- [`unitestOfflineSimulation.m`](./pupilio_unitest/unitestOfflineSimulation.m) — headless simulation test suite using `DummyPupilioET.dll`.
- [`DefaultConfig.m`](./pupilio/DefaultConfig.m) — complete configuration reference.
- [`CalibrationMode.m`](./pupilio/CalibrationMode.m) — calibration mode enumeration.

---


## Support

If you encounter any issues or have questions, please open an issue on GitHub or contact [zhugc2016@gmail.com](mailto:zhugc2016@gmail.com).

## License

Pupilio is a proprietary software developed by Hangzhou Shenning Technology Co., Ltd. All rights reserved. Unauthorized use, distribution, or modification is prohibited without explicit permission. For licensing inquiries, please contact [zhugc2016@gmail.com](mailto:zhugc2016@gmail.com).

## Acknowledgments
Pupilio is developed and maintained by Hangzhou Shenning Technology Co., Ltd. Special thanks to the community for their valuable feedback and support.

*Last updated: 2026-12-19*

