// PupilioET.h - Simplified C header for MATLAB loadlibrary
// All exported functions use extern "C" linkage.
//
// NOTE on boolean ABI:
// In PupilioET.dll / DummyPupilioET.dll (MSVC x64 C++), `bool` is 1 byte (0 or 1).
// MATLAB loadlibrary does not provide a portable `boolPtr` libpointer type across
// releases/compilers, so 1-byte boolean parameters and out-pointers are declared
// as `uint8_t` / `uint8_t*`, which is binary-identical to C++ `bool` / `bool*`
// and maps cleanly to MATLAB `uint8` / `uint8Ptr`.

#ifndef PUPILIOET_H
#define PUPILIOET_H

#ifdef __cplusplus
#include <cstdint>
#else
#include <stdint.h>
#endif

#ifdef PUPILIO_DLL_EXPORTS
#define PUPILIO_DLL_API __declspec(dllexport)
#else
#define PUPILIO_DLL_API __declspec(dllimport)
#endif

// Return codes - defined as macros to avoid MATLAB enum parsing quirks
#define PUPILIO_ET_SUCCESS 0
#define PUPILIO_ET_CALI_CONTINUE 1
#define PUPILIO_ET_CALI_NEXT_POINT 2
#define PUPILIO_ET_INVALID_PATH 3
#define PUPILIO_ET_INVALID_PARAM 4
#define PUPILIO_ET_NOT_CALIBRATED 5
#define PUPILIO_ET_BAD_CALI_DATA 6
#define PUPILIO_ET_ALREADY_SET 8
#define PUPILIO_ET_FAILED 9
#define PUPILIO_ET_EXCEPTION 10

#ifdef __cplusplus
extern "C" {
#endif

// ---- Version & Diagnostics ----
PUPILIO_DLL_API const char* pupil_io_get_version(void);
PUPILIO_DLL_API const char* get_version(void);
PUPILIO_DLL_API const char* pupil_io_get_last_error(void);

// ---- Configuration ----
PUPILIO_DLL_API int pupil_io_set_eye_mode(int mode);
PUPILIO_DLL_API int pupil_io_set_log(int valid, const char* log_Path);
PUPILIO_DLL_API int pupil_io_set_cali_mode(int mode, float* cali_points);
PUPILIO_DLL_API int pupil_io_set_kappa_filter(int kappa_filter);
PUPILIO_DLL_API int pupil_io_set_look_ahead(int look_ahead);
PUPILIO_DLL_API int pupil_io_set_filter_enable(uint8_t status);

// ---- Init / Release ----
PUPILIO_DLL_API int pupil_io_init(void);
PUPILIO_DLL_API int pupil_io_release(void);
PUPILIO_DLL_API int pupil_io_recalibrate(void);

// ---- Camera Mode ----
PUPILIO_DLL_API int pupil_io_get_camera_mode(int* mode, int* left_roi, int* right_roi);
PUPILIO_DLL_API int pupil_io_set_camera_mode(int* mode);

// ---- Face Position ----
PUPILIO_DLL_API int pupil_io_face_pos(float* eyepos);

// ---- Calibration ----
PUPILIO_DLL_API int pupil_io_cali(int cali_point_id);
PUPILIO_DLL_API int pupil_io_get_cali_param_size(void);
PUPILIO_DLL_API int pupil_io_get_cali_param(unsigned char* buf, int* buf_size);
PUPILIO_DLL_API int pupil_io_set_cali_param(const unsigned char* buf, int buf_size);
PUPILIO_DLL_API int pupil_io_save_cali_param(const char* file_path);
PUPILIO_DLL_API int pupil_io_load_cali_param(const char* file_path);

// ---- Gaze Estimation ----
PUPILIO_DLL_API int pupil_io_est(float* pt, long long* timeStamp);
PUPILIO_DLL_API int pupil_io_est_lr(float* pt_l, float* pt_r, long long* timeStamp);
PUPILIO_DLL_API int pupil_io_estimate_gaze(float* pt_l, float* pt_r, float* bino, long long* timeStamp);
PUPILIO_DLL_API int pupil_io_est_full(float* pt, long long* timestamp);
PUPILIO_DLL_API int pupil_io_get_current_gaze(float* left, float* right, float* bino);

// ---- Previewer ----
PUPILIO_DLL_API int pupil_io_get_previewer(unsigned char** img_1, unsigned char** img_2,
                                           float* eye_rects, float* pupil_centers, float* glint_centers);
PUPILIO_DLL_API int pupil_io_previewer_init(const char* udp_address, int port, uint8_t draw_preview_annotation);
PUPILIO_DLL_API int pupil_io_previewer_init_ex(const char* udp_address, int port, uint8_t draw_preview_annotation, int target_fps);
PUPILIO_DLL_API int pupil_io_previewer_set_fps(int fps);
PUPILIO_DLL_API int pupil_io_previewer_get_fps(void);
PUPILIO_DLL_API int pupil_io_previewer_start(void);
PUPILIO_DLL_API int pupil_io_previewer_stop(void);

// ---- Sampling ----
PUPILIO_DLL_API int pupil_io_start_sampling(void);
PUPILIO_DLL_API int pupil_io_stop_sampling(void);
PUPILIO_DLL_API int pupil_io_sampling_status(uint8_t* status);

// ---- Session & Data ----
PUPILIO_DLL_API int pupil_io_create_session(const char* session_name);
PUPILIO_DLL_API int pupil_io_send_trigger(unsigned long long trigger_code);
PUPILIO_DLL_API int pupil_io_save_data_to(const char* path);
PUPILIO_DLL_API int pupil_io_clear_cache(void);

// ---- Event Detection ----
PUPILIO_DLL_API int pupil_io_event_detection(const char* data_path,
                                             const char* output_dir,
                                             const char* which_eye,
                                             int minimum_duration,
                                             float dispersion_threshold);

#ifdef __cplusplus
}
#endif

#endif // PUPILIOET_H
