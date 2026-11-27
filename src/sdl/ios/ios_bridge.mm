// DR. ROBOTNIK'S RING RACERS - iOS Platform Bridge
//-----------------------------------------------------------------------------
// This program is free software distributed under the
// terms of the GNU General Public License, version 2.
// See the 'LICENSE' file for more details.
//-----------------------------------------------------------------------------

#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>
#import <GameController/GameController.h>
#import <UIKit/UIKit.h>

#include <SDL3/SDL.h>
#include <string.h>

#include "ios_bridge.h"
#include "TouchControlsOverlay.h"

static char g_ios_documents_path[1024] = {0};
static bool g_audio_session_configured = false;
static id g_audio_interruption_observer = nil;
static id g_audio_route_observer = nil;
static id g_controller_connect_observer = nil;
static id g_controller_disconnect_observer = nil;
static RRTouchControlsOverlay *g_touch_overlay = nil;

static UIWindow *IOS_GetUIWindow(SDL_Window *sdlWindow)
{
	if (sdlWindow != NULL)
	{
		SDL_PropertiesID props = SDL_GetWindowProperties(sdlWindow);
		void *ptr = SDL_GetPointerProperty(props, SDL_PROP_WINDOW_UIKIT_WINDOW_POINTER, NULL);
		if (ptr != NULL)
		{
			return (__bridge UIWindow *)ptr;
		}
	}

	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
	{
		if ([scene isKindOfClass:[UIWindowScene class]])
		{
			UIWindowScene *windowScene = (UIWindowScene *)scene;
			for (UIWindow *win in windowScene.windows)
			{
				if (win.isKeyWindow)
					return win;
			}
			if (windowScene.windows.count > 0)
				return windowScene.windows.firstObject;
		}
	}
	return nil;
}

extern "C" void IOS_ConfigureAudioSession(void)
{
	if (g_audio_session_configured)
		return;

	AVAudioSession *session = [AVAudioSession sharedInstance];
	NSError *error = nil;

	// Use Playback category so game audio plays even with the ringer switch muted,
	// while allowing mixing with background music if desired.
	AVAudioSessionCategoryOptions options = AVAudioSessionCategoryOptionMixWithOthers;
	if (![session setCategory:AVAudioSessionCategoryPlayback
	                     mode:AVAudioSessionModeDefault
	                  options:options
	                    error:&error])
	{
		NSLog(@"[RingRacers iOS] AVAudioSession setCategory failed: %@", error);
	}

	// Request a 44.1 kHz preferred sample rate matching new_sound.cpp
	[session setPreferredSampleRate:44100.0 error:nil];
	[session setPreferredIOBufferDuration:0.0116 error:nil]; // ~512 frames @ 44.1kHz

	if (![session setActive:YES error:&error])
	{
		NSLog(@"[RingRacers iOS] AVAudioSession setActive failed: %@", error);
	}

	NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];

	g_audio_interruption_observer = [nc
	    addObserverForName:AVAudioSessionInterruptionNotification
	                object:session
	                 queue:[NSOperationQueue mainQueue]
	            usingBlock:^(NSNotification *note) {
		            NSNumber *typeVal = note.userInfo[AVAudioSessionInterruptionTypeKey];
		            AVAudioSessionInterruptionType type = (AVAudioSessionInterruptionType)typeVal.unsignedIntegerValue;
		            if (type == AVAudioSessionInterruptionTypeBegan)
		            {
			            I_IOS_SetAudioStreamPaused(true);
		            }
		            else if (type == AVAudioSessionInterruptionTypeEnded)
		            {
			            NSError *reactivateErr = nil;
			            [[AVAudioSession sharedInstance] setActive:YES error:&reactivateErr];
			            I_IOS_SetAudioStreamPaused(false);
		            }
	            }];

	g_audio_route_observer = [nc
	    addObserverForName:AVAudioSessionRouteChangeNotification
	                object:session
	                 queue:[NSOperationQueue mainQueue]
	            usingBlock:^(NSNotification *note) {
		            NSNumber *reasonVal = note.userInfo[AVAudioSessionRouteChangeReasonKey];
		            AVAudioSessionRouteChangeReason reason = (AVAudioSessionRouteChangeReason)reasonVal.unsignedIntegerValue;
		            if (reason == AVAudioSessionRouteChangeReasonOldDeviceUnavailable)
		            {
			            // Keep playback active cleanly after headphone disconnect
			            [[AVAudioSession sharedInstance] setActive:YES error:nil];
		            }
	            }];

	g_audio_session_configured = true;
}

extern "C" void IOS_SetAudioSessionActive(bool active)
{
	AVAudioSession *session = [AVAudioSession sharedInstance];
	NSError *error = nil;
	if (active)
	{
		[session setActive:YES error:&error];
		I_IOS_SetAudioStreamPaused(false);
	}
	else
	{
		I_IOS_SetAudioStreamPaused(true);
		[session setActive:NO
		       withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
		             error:&error];
	}
}

extern "C" const char *IOS_GetDocumentsPath(void)
{
	if (g_ios_documents_path[0] == '\0')
	{
		@autoreleasepool
		{
			NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(
			    NSDocumentDirectory, NSUserDomainMask, YES);
			NSString *docsDir = paths.firstObject;
			if (docsDir != nil)
			{
				NSFileManager *fm = [NSFileManager defaultManager];
				NSString *addonsDir = [docsDir stringByAppendingPathComponent:@"addons"];
				[fm createDirectoryAtPath:addonsDir
				    withIntermediateDirectories:YES
				                     attributes:nil
				                          error:nil];

				strlcpy(g_ios_documents_path, docsDir.fileSystemRepresentation, sizeof(g_ios_documents_path));
			}
		}
	}
	return g_ios_documents_path;
}

extern "C" void IOS_ShowMissingAssetsAlert(const char *expected_path)
{
	NSString *pathStr = expected_path ? [NSString stringWithUTF8String:expected_path] : @"Documents/";
	NSString *message = [NSString stringWithFormat:
	    @"Dr. Robotnik's Ring Racers could not find 'bios.pk3' and the 'data/' folder.\n\n"
	     "How to install game assets:\n"
	     "1. Open the iOS Files app.\n"
	     "2. Navigate to On My iPhone (or iPad) → Ring Racers.\n"
	     "3. Copy the official Ring Racers asset files (bios.pk3, patch.pk3, and the data/ folder) into that directory.\n"
	     "4. Relaunch Ring Racers.\n\n"
	     "Expected path:\n%@",
	    pathStr];

	dispatch_semaphore_t sem = dispatch_semaphore_create(0);
	dispatch_async(dispatch_get_main_queue(), ^{
		UIWindow *win = IOS_GetUIWindow(NULL);
		UIViewController *rootVC = win.rootViewController;
		if (rootVC == nil)
		{
			dispatch_semaphore_signal(sem);
			return;
		}
		while (rootVC.presentedViewController != nil)
		{
			rootVC = rootVC.presentedViewController;
		}

		UIAlertController *alert = [UIAlertController
		    alertControllerWithTitle:@"Missing Ring Racers Assets"
		                     message:message
		              preferredStyle:UIAlertControllerStyleAlert];

		[alert addAction:[UIAlertAction actionWithTitle:@"OK"
		                                          style:UIAlertActionStyleDefault
		                                        handler:^(UIAlertAction * _Nonnull action) {
			                                        dispatch_semaphore_signal(sem);
		                                        }]];

		[rootVC presentViewController:alert animated:YES completion:nil];
	});

	// Wait briefly if called off-main-thread; if on main thread, pump runloop
	if ([NSThread isMainThread])
	{
		while (dispatch_semaphore_wait(sem, DISPATCH_TIME_NOW) != 0)
		{
			[[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
			                         beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
		}
	}
	else
	{
		dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
	}
}

extern "C" void IOS_GetSafeAreaInsets(float *top, float *bottom, float *left, float *right)
{
	__block UIEdgeInsets insets = UIEdgeInsetsZero;
	void (^queryBlock)(void) = ^{
		UIWindow *win = IOS_GetUIWindow(NULL);
		if (win != nil)
		{
			insets = win.safeAreaInsets;
		}
	};

	if ([NSThread isMainThread])
		queryBlock();
	else
		dispatch_sync(dispatch_get_main_queue(), queryBlock);

	if (top) *top = (float)insets.top;
	if (bottom) *bottom = (float)insets.bottom;
	if (left) *left = (float)insets.left;
	if (right) *right = (float)insets.right;
}

extern "C" bool IOS_IsPhysicalControllerConnected(void)
{
	return [GCController controllers].count > 0;
}

extern "C" void IOS_UpdateTouchOverlayVisibility(void)
{
	dispatch_async(dispatch_get_main_queue(), ^{
		if (g_touch_overlay != nil)
		{
			g_touch_overlay.hidden = IOS_IsPhysicalControllerConnected();
		}
	});
}

extern "C" void IOS_AttachTouchOverlay(SDL_Window *window)
{
	dispatch_async(dispatch_get_main_queue(), ^{
		UIWindow *uiWin = IOS_GetUIWindow(window);
		if (uiWin == nil || uiWin.rootViewController == nil)
			return;

		if (g_touch_overlay != nil)
		{
			[g_touch_overlay removeFromSuperview];
			g_touch_overlay = nil;
		}

		UIView *hostView = uiWin.rootViewController.view;
		RRTouchControlsOverlay *overlay = [[RRTouchControlsOverlay alloc] initWithFrame:hostView.bounds
		                                                                      sdlWindow:window];
		overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		overlay.hidden = IOS_IsPhysicalControllerConnected();
		[hostView addSubview:overlay];
		g_touch_overlay = overlay;

		NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
		if (g_controller_connect_observer == nil)
		{
			g_controller_connect_observer = [nc
			    addObserverForName:GCControllerDidConnectNotification
			                object:nil
			                 queue:[NSOperationQueue mainQueue]
			            usingBlock:^(NSNotification * _Nonnull note) {
				            IOS_UpdateTouchOverlayVisibility();
			            }];
		}
		if (g_controller_disconnect_observer == nil)
		{
			g_controller_disconnect_observer = [nc
			    addObserverForName:GCControllerDidDisconnectNotification
			                object:nil
			                 queue:[NSOperationQueue mainQueue]
			            usingBlock:^(NSNotification * _Nonnull note) {
				            IOS_UpdateTouchOverlayVisibility();
			            }];
		}
	});
}

extern "C" void IOS_DetachTouchOverlay(void)
{
	dispatch_async(dispatch_get_main_queue(), ^{
		if (g_touch_overlay != nil)
		{
			[g_touch_overlay removeFromSuperview];
			g_touch_overlay = nil;
		}
	});
}

extern "C" void IOS_ToggleSoftKeyboard(SDL_Window *window)
{
	if (window == NULL)
		return;

	if (SDL_TextInputActive(window))
	{
		SDL_StopTextInput(window);
	}
	else
	{
		SDL_StartTextInput(window);
	}
}
