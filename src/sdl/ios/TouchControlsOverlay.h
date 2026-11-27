// DR. ROBOTNIK'S RING RACERS - iOS Touch Controls Overlay
//-----------------------------------------------------------------------------
// This program is free software distributed under the
// terms of the GNU General Public License, version 2.
// See the 'LICENSE' file for more details.
//-----------------------------------------------------------------------------

#ifndef SRB2_SDL_IOS_TOUCH_CONTROLS_OVERLAY_H
#define SRB2_SDL_IOS_TOUCH_CONTROLS_OVERLAY_H

#import <UIKit/UIKit.h>

struct SDL_Window;

@interface RRTouchControlsOverlay : UIView

- (instancetype)initWithFrame:(CGRect)frame sdlWindow:(struct SDL_Window *)window;

@end

#endif // SRB2_SDL_IOS_TOUCH_CONTROLS_OVERLAY_H
