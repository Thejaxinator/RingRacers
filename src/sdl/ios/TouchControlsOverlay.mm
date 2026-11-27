// DR. ROBOTNIK'S RING RACERS - iOS Touch Controls Overlay
//-----------------------------------------------------------------------------
// This program is free software distributed under the
// terms of the GNU General Public License, version 2.
// See the 'LICENSE' file for more details.
//-----------------------------------------------------------------------------

#import "TouchControlsOverlay.h"
#include "ios_bridge.h"

#include <SDL3/SDL.h>
#include <math.h>

static void RRPushSDLKey(SDL_Scancode scancode, SDL_Keycode keycode, bool down)
{
	SDL_Event ev;
	SDL_zero(ev);
	ev.type = down ? SDL_EVENT_KEY_DOWN : SDL_EVENT_KEY_UP;
	ev.key.scancode = scancode;
	ev.key.key = keycode;
	ev.key.down = down;
	ev.key.repeat = false;
	SDL_PushEvent(&ev);
}

// -----------------------------------------------------------------------------
// Touch Action Button
// -----------------------------------------------------------------------------
@interface RRTouchButton : UIView
@property (nonatomic, copy) NSString *labelText;
@property (nonatomic, assign) SDL_Scancode scancode;
@property (nonatomic, assign) SDL_Keycode keycode;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, assign) BOOL pressed;
@property (nonatomic, copy) void (^customTapHandler)(void);
@end

@implementation RRTouchButton
{
	UILabel *_label;
}

- (instancetype)initWithLabel:(NSString *)label
                     scancode:(SDL_Scancode)scancode
                      keycode:(SDL_Keycode)keycode
                        color:(UIColor *)color
{
	self = [super initWithFrame:CGRectZero];
	if (self)
	{
		_labelText = [label copy];
		_scancode = scancode;
		_keycode = keycode;
		_accentColor = color;
		_pressed = NO;

		self.backgroundColor = [color colorWithAlphaComponent:0.32];
		self.layer.borderColor = [color colorWithAlphaComponent:0.78].CGColor;
		self.layer.borderWidth = 2.0;
		self.userInteractionEnabled = YES;

		_label = [[UILabel alloc] initWithFrame:CGRectZero];
		_label.text = label;
		_label.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
		_label.font = [UIFont boldSystemFontOfSize:13.0];
		_label.textAlignment = NSTextAlignmentCenter;
		_label.adjustsFontSizeToFitWidth = YES;
		_label.minimumScaleFactor = 0.65;
		[self addSubview:_label];
	}
	return self;
}

- (void)layoutSubviews
{
	[super layoutSubviews];
	self.layer.cornerRadius = MIN(self.bounds.size.width, self.bounds.size.height) * 0.5;
	_label.frame = CGRectInset(self.bounds, 4.0, 4.0);
}

- (void)setPressed:(BOOL)pressed
{
	if (_pressed == pressed)
		return;
	_pressed = pressed;
	self.backgroundColor = [self.accentColor colorWithAlphaComponent:pressed ? 0.68 : 0.32];
	self.transform = pressed ? CGAffineTransformMakeScale(0.93, 0.93) : CGAffineTransformIdentity;

	if (self.customTapHandler != nil)
	{
		if (pressed)
			self.customTapHandler();
	}
	else if (self.scancode != SDL_SCANCODE_UNKNOWN)
	{
		RRPushSDLKey(self.scancode, self.keycode, pressed ? true : false);
	}
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	[self setPressed:YES];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	[self setPressed:NO];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	[self setPressed:NO];
}

@end

// -----------------------------------------------------------------------------
// Steering Analog / D-Pad Control
// -----------------------------------------------------------------------------
@interface RRSteeringPad : UIView
@end

@implementation RRSteeringPad
{
	UIView *_knob;
	BOOL _leftDown;
	BOOL _rightDown;
	BOOL _upDown;
	BOOL _downDown;
	UITouch *_activeTouch;
}

- (instancetype)initWithFrame:(CGRect)frame
{
	self = [super initWithFrame:frame];
	if (self)
	{
		self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
		self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.45].CGColor;
		self.layer.borderWidth = 2.0;
		self.userInteractionEnabled = YES;

		_knob = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 54, 54)];
		_knob.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.48];
		_knob.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.85].CGColor;
		_knob.layer.borderWidth = 2.0;
		_knob.layer.cornerRadius = 27.0;
		_knob.userInteractionEnabled = NO;
		[self addSubview:_knob];
	}
	return self;
}

- (void)layoutSubviews
{
	[super layoutSubviews];
	self.layer.cornerRadius = MIN(self.bounds.size.width, self.bounds.size.height) * 0.5;
	if (_activeTouch == nil)
	{
		_knob.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
	}
}

- (void)updateDirectionForPoint:(CGPoint)pt
{
	CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
	CGFloat maxRadius = (MIN(self.bounds.size.width, self.bounds.size.height) * 0.5) - 24.0;
	if (maxRadius < 16.0) maxRadius = 16.0;

	CGFloat dx = pt.x - center.x;
	CGFloat dy = pt.y - center.y;
	CGFloat dist = hypot(dx, dy);

	CGFloat clampedX = dx;
	CGFloat clampedY = dy;
	if (dist > maxRadius)
	{
		clampedX = (dx / dist) * maxRadius;
		clampedY = (dy / dist) * maxRadius;
	}
	_knob.center = CGPointMake(center.x + clampedX, center.y + clampedY);

	CGFloat normX = clampedX / maxRadius;
	CGFloat normY = clampedY / maxRadius;
	const CGFloat deadzone = 0.26;

	BOOL newLeft = (normX < -deadzone);
	BOOL newRight = (normX > deadzone);
	BOOL newUp = (normY < -deadzone);
	BOOL newDown = (normY > deadzone);

	[self syncKey:&(_leftDown) to:newLeft scancode:SDL_SCANCODE_LEFT keycode:SDLK_LEFT];
	[self syncKey:&(_rightDown) to:newRight scancode:SDL_SCANCODE_RIGHT keycode:SDLK_RIGHT];
	[self syncKey:&(_upDown) to:newUp scancode:SDL_SCANCODE_UP keycode:SDLK_UP];
	[self syncKey:&(_downDown) to:newDown scancode:SDL_SCANCODE_DOWN keycode:SDLK_DOWN];
}

- (void)syncKey:(BOOL *)state to:(BOOL)target scancode:(SDL_Scancode)sc keycode:(SDL_Keycode)kc
{
	if (*state == target)
		return;
	*state = target;
	RRPushSDLKey(sc, kc, target ? true : false);
}

- (void)resetPad
{
	_activeTouch = nil;
	_knob.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
	[self syncKey:&(_leftDown) to:NO scancode:SDL_SCANCODE_LEFT keycode:SDLK_LEFT];
	[self syncKey:&(_rightDown) to:NO scancode:SDL_SCANCODE_RIGHT keycode:SDLK_RIGHT];
	[self syncKey:&(_upDown) to:NO scancode:SDL_SCANCODE_UP keycode:SDLK_UP];
	[self syncKey:&(_downDown) to:NO scancode:SDL_SCANCODE_DOWN keycode:SDLK_DOWN];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	if (_activeTouch == nil)
	{
		_activeTouch = touches.anyObject;
		[self updateDirectionForPoint:[_activeTouch locationInView:self]];
	}
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	if (_activeTouch != nil && [touches containsObject:_activeTouch])
	{
		[self updateDirectionForPoint:[_activeTouch locationInView:self]];
	}
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	if (_activeTouch != nil && [touches containsObject:_activeTouch])
		[self resetPad];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
	if (_activeTouch != nil && [touches containsObject:_activeTouch])
		[self resetPad];
}

@end

// -----------------------------------------------------------------------------
// Root Pass-Through Touch Overlay
// -----------------------------------------------------------------------------
@implementation RRTouchControlsOverlay
{
	SDL_Window *_sdlWindow;
	RRSteeringPad *_steerPad;
	RRTouchButton *_btnAccel;
	RRTouchButton *_btnBrake;
	RRTouchButton *_btnDrift;
	RRTouchButton *_btnItem;
	RRTouchButton *_btnRing;
	RRTouchButton *_btnLookBack;
	RRTouchButton *_btnPause;
	RRTouchButton *_btnChat;
	RRTouchButton *_btnKeyboard;
}

- (instancetype)initWithFrame:(CGRect)frame sdlWindow:(SDL_Window *)window
{
	self = [super initWithFrame:frame];
	if (self)
	{
		_sdlWindow = window;
		self.backgroundColor = [UIColor clearColor];
		self.multipleTouchEnabled = YES;

		_steerPad = [[RRSteeringPad alloc] initWithFrame:CGRectZero];
		[self addSubview:_steerPad];

		// Ring Racers default keyboard bindings:
		// Accelerate (A), Drift (S), Item (Space), Brake (D), Ring/Spindash (Q), Look Back (LShift)
		_btnAccel = [[RRTouchButton alloc] initWithLabel:@"GO"
		                                        scancode:SDL_SCANCODE_A
		                                         keycode:SDLK_A
		                                           color:[UIColor systemGreenColor]];
		_btnDrift = [[RRTouchButton alloc] initWithLabel:@"DRIFT"
		                                        scancode:SDL_SCANCODE_S
		                                         keycode:SDLK_S
		                                           color:[UIColor systemBlueColor]];
		_btnItem = [[RRTouchButton alloc] initWithLabel:@"ITEM"
		                                       scancode:SDL_SCANCODE_SPACE
		                                        keycode:SDLK_SPACE
		                                          color:[UIColor systemOrangeColor]];
		_btnBrake = [[RRTouchButton alloc] initWithLabel:@"BRAKE"
		                                        scancode:SDL_SCANCODE_D
		                                         keycode:SDLK_D
		                                           color:[UIColor systemRedColor]];
		_btnRing = [[RRTouchButton alloc] initWithLabel:@"RING"
		                                       scancode:SDL_SCANCODE_Q
		                                        keycode:SDLK_Q
		                                          color:[UIColor systemYellowColor]];
		_btnLookBack = [[RRTouchButton alloc] initWithLabel:@"LOOK"
		                                           scancode:SDL_SCANCODE_LSHIFT
		                                            keycode:SDLK_LSHIFT
		                                              color:[UIColor systemPurpleColor]];

		_btnPause = [[RRTouchButton alloc] initWithLabel:@"MENU"
		                                        scancode:SDL_SCANCODE_ESCAPE
		                                         keycode:SDLK_ESCAPE
		                                           color:[UIColor systemGrayColor]];
		_btnChat = [[RRTouchButton alloc] initWithLabel:@"CHAT"
		                                       scancode:SDL_SCANCODE_T
		                                        keycode:SDLK_T
		                                          color:[UIColor systemTealColor]];
		_btnKeyboard = [[RRTouchButton alloc] initWithLabel:@"KB"
		                                           scancode:SDL_SCANCODE_UNKNOWN
		                                            keycode:SDLK_UNKNOWN
		                                              color:[UIColor systemIndigoColor]];
		__weak typeof(self) weakSelf = self;
		_btnKeyboard.customTapHandler = ^{
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (strongSelf != nil)
			{
				IOS_ToggleSoftKeyboard(strongSelf->_sdlWindow);
			}
		};

		for (UIView *v in @[_btnAccel, _btnDrift, _btnItem, _btnBrake, _btnRing, _btnLookBack, _btnPause, _btnChat, _btnKeyboard])
		{
			[self addSubview:v];
		}
	}
	return self;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event
{
	// Pass touches outside control buttons directly through to SDL3
	UIView *hit = [super hitTest:point withEvent:event];
	return (hit == self) ? nil : hit;
}

- (void)layoutSubviews
{
	[super layoutSubviews];

	UIEdgeInsets safe = self.safeAreaInsets;
	CGFloat w = self.bounds.size.width;
	CGFloat h = self.bounds.size.height;

	CGFloat leftX = safe.left + 20.0;
	CGFloat rightX = w - safe.right - 20.0;
	CGFloat topY = safe.top + 14.0;
	CGFloat bottomY = h - safe.bottom - 18.0;

	// Steering pad on bottom-left
	CGFloat padSize = MIN(152.0, h * 0.40);
	_steerPad.frame = CGRectMake(leftX, bottomY - padSize, padSize, padSize);

	// Primary action cluster on bottom-right
	CGFloat mainBtn = 68.0;
	CGFloat subBtn = 56.0;

	_btnAccel.frame = CGRectMake(rightX - mainBtn, bottomY - mainBtn, mainBtn, mainBtn);
	_btnDrift.frame = CGRectMake(rightX - mainBtn - subBtn - 18.0, bottomY - subBtn - 6.0, subBtn, subBtn);
	_btnBrake.frame = CGRectMake(rightX - subBtn - 4.0, bottomY - mainBtn - subBtn - 14.0, subBtn, subBtn);
	_btnItem.frame = CGRectMake(rightX - mainBtn - subBtn - 16.0, bottomY - mainBtn - subBtn - 10.0, subBtn, subBtn);
	_btnRing.frame = CGRectMake(rightX - mainBtn - (subBtn * 2) - 32.0, bottomY - subBtn - 48.0, subBtn, subBtn);
	_btnLookBack.frame = CGRectMake(rightX - mainBtn - (subBtn * 2) - 30.0, bottomY - subBtn + 2.0, 50.0, 50.0);

	// Compact top-center utility bar (Pause, Chat, Keyboard)
	CGFloat utilSize = 42.0;
	CGFloat centerX = w * 0.5;
	_btnPause.frame = CGRectMake(centerX - utilSize - 28.0, topY, utilSize, utilSize);
	_btnChat.frame = CGRectMake(centerX - (utilSize * 0.5), topY, utilSize, utilSize);
	_btnKeyboard.frame = CGRectMake(centerX + 28.0, topY, utilSize, utilSize);
}

@end
