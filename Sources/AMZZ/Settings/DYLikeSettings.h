#import <UIKit/UIKit.h>

@interface DYLikeSettingsViewController : UITableViewController
@end

FOUNDATION_EXPORT void DYLikeOpenSettings(void);
FOUNDATION_EXPORT void DYLikeInstallSettingsHook(void);
FOUNDATION_EXPORT UIViewController *DYLikeMakeSharePanelController(void);
