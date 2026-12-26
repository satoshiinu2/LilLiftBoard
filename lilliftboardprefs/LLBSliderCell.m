#import "LLBSliderCell.h"
#import <Preferences/PSSpecifier.h>

@interface LLBSliderCell ()
@property (nonatomic, strong) UILabel *llbTitleLabel;
@property (nonatomic, strong) UILabel *llbValueLabel;
@end

@implementation LLBSliderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        _llbTitleLabel = [[UILabel alloc] init];
        _llbTitleLabel.font = [UIFont systemFontOfSize:16.0];
        _llbTitleLabel.textColor = [UIColor labelColor];
        [self.contentView addSubview:_llbTitleLabel];

        _llbValueLabel = [[UILabel alloc] init];
        _llbValueLabel.font = [UIFont systemFontOfSize:16.0];
        _llbValueLabel.textColor = [UIColor secondaryLabelColor];
        _llbValueLabel.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_llbValueLabel];
    }
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    self.llbTitleLabel.text = specifier.name;
    [self updateValueLabel];
}

- (void)controlChanged:(UIControl *)control {
    [super controlChanged:control];
    [self updateValueLabel];
}

- (void)updateValueLabel {
    UISlider *slider = (UISlider *)self.control;
    self.llbValueLabel.text = slider ? [NSString stringWithFormat:@"%.0f", slider.value] : nil;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    CGFloat margin = 16.0;
    CGFloat valueWidth = 56.0;
    self.llbTitleLabel.frame = CGRectMake(margin, 5.0, width - 2.0 * margin - valueWidth, 20.0);
    self.llbValueLabel.frame = CGRectMake(width - margin - valueWidth, 5.0, valueWidth, 20.0);
    self.control.frame = CGRectMake(margin, 32.0, width - 2.0 * margin, 30.0);
    // The stock title label is unused by this layout; keep it out of
    // the way in case a future iOS starts drawing it again.
    self.titleLabel.frame = CGRectZero;
}

@end
