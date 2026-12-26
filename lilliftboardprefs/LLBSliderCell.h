#import <Preferences/PSSliderTableCell.h>

// Slider cell that always shows what it adjusts. The stock
// PSSliderTableCell on iOS 16 draws no title at all (and clips its
// value label), which leaves a pane with several sliders
// indistinguishable. This subclass keeps the stock slider and its
// preference binding, but lays the cell out in two rows: the
// specifier's title with the current value on top, the slider below.
// Specifiers using it should not set showValue (the value is drawn
// here, as an integer) and should give the cell a height of 68.
@interface LLBSliderCell : PSSliderTableCell
@end
