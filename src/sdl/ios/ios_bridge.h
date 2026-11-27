// DR. ROBOTNIK'S RING RACERS - iOS Platform Bridge
//-----------------------------------------------------------------------------
// This program is free software distributed under the
// terms of the GNU General Public License, version 2.
// See the 'LICENSE' file for more details.
//-----------------------------------------------------------------------------
/// \file
/// \brief C/C++ bridge to iOS UIKit, AVAudioSession, Sandbox Storage, and GameController.

#ifndef SRB2_SDL_IOS_BRIDGE_H
#define SRB2_SDL_IOS_BRIDGE_H

#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

struct SDL_Window;

/// Configure AVAudioSession (Playback category + interruption/route observers)
/// Must be called before SDL3 opens the audio device to prevent -50 / session errors.
void IOS_ConfigureAudioSession(void);

/// Pause or resume audio session activation during background/foreground transitions.
void IOS_SetAudioSessionActive(bool active);

/// Callback implemented in new_sound.cpp to pause/resume SDL3 output stream.
void I_IOS_SetAudioStreamPaused(bool paused);

/// Returns the app's Documents/ directory path (static UTF-8 buffer).
/// Also creates Documents/addons/ if it does not exist.
const char *IOS_GetDocumentsPath(void);

/// Present a blocking/modal UIKit alert explaining how to copy bios.pk3 and data/
/// into the app's Documents/ folder via the iOS Files app.
void IOS_ShowMissingAssetsAlert(const char *expected_path);

/// Query current UIWindow safe area insets in points (notch / Dynamic Island / home indicator).
void IOS_GetSafeAreaInsets(float *top, float *bottom, float *left, float *right);

/// Attach the native UIKit touch controls overlay to the active SDL3 window.
void IOS_AttachTouchOverlay(struct SDL_Window *window);

/// Detach and release the touch controls overlay.
void IOS_DetachTouchOverlay(void);

/// Manually show or hide the touch controls overlay (automatically hidden if a physical controller is active).
void IOS_UpdateTouchOverlayVisibility(void);

/// Returns true if at least one MFi / Bluetooth GCController is currently connected.
bool IOS_IsPhysicalControllerConnected(void);

/// Toggle the native iOS on-screen keyboard via SDL3 text input APIs.
void IOS_ToggleSoftKeyboard(struct SDL_Window *window);

#ifdef __cplusplus
}
#endif

#endif // SRB2_SDL_IOS_BRIDGE_H
