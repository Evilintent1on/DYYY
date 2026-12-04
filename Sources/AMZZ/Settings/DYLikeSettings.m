#import "DYLikeSettings.h"
#import "../Core/DYLikeCore.h"
#import "../Hooks/DYProfileTabs.h"
#import "../Hooks/DYShareMenu.h"
#import <objc/runtime.h>

static void DYStylePanelNavigationBar(UIViewController *controller) {
    // 抖音全局导航栏外观是白字，盖到弹窗上会看不清：给弹窗导航栏单独指定浅底黑字
    UINavigationBarAppearance *barAppearance = [UINavigationBarAppearance new];
    [barAppearance configureWithOpaqueBackground];
    barAppearance.backgroundColor = UIColor.systemBackgroundColor;
    barAppearance.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.blackColor};
    controller.navigationController.navigationBar.standardAppearance = barAppearance;
    controller.navigationController.navigationBar.scrollEdgeAppearance = barAppearance;
    controller.navigationController.navigationBar.tintColor = UIColor.blackColor;
}

@interface DYSharePanelViewController : UITableViewController
@property (nonatomic) BOOL dyEmbeddedStyle;
@end

@implementation DYSharePanelViewController {
    NSMutableArray<NSDictionary *> *_entries;
    UIBarButtonItem *_dySortButton;
}

- (instancetype)init {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    if (self) {
        NSArray<NSDictionary *> *catalog = DYShareMenuCatalog();
        NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
        NSMutableSet<NSString *> *used = [NSMutableSet set];
        for (NSString *itemID in DYShareMenuOrder()) {
            for (NSDictionary *entry in catalog) {
                if ([entry[@"id"] isEqualToString:itemID]) {
                    [entries addObject:entry];
                    [used addObject:itemID];
                    break;
                }
            }
        }
        for (NSDictionary *entry in catalog) {
            if (![used containsObject:entry[@"id"]]) [entries addObject:entry];
        }
        _entries = entries;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"分享面板精简";
    if (self.dyEmbeddedStyle) {
        // 并入 DYYY 设置页：移除开关在设置页里已有原生开关，这个页面只管排序——
        // 顶部只放标题，进页面直接显示拖动手柄
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 48)];
        UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 0, 200, 48)];
        titleLabel.text = @"分享面板精简";
        titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
        titleLabel.textColor = UIColor.labelColor;
        [header addSubview:titleLabel];
        self.tableView.tableHeaderView = header;
        if (_entries.count) {
            [self.tableView setEditing:YES animated:NO];
        }
    } else {
        DYStylePanelNavigationBar(self);
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                               target:self
                                                                                               action:@selector(dyDone)];
        if (_entries.count) {
            // 默认不是编辑模式：编辑模式下系统会藏掉开关、只剩拖动手柄，所以排序要手动进模式
            _dySortButton = [[UIBarButtonItem alloc] initWithTitle:@"排序"
                                                             style:UIBarButtonItemStylePlain
                                                            target:self
                                                            action:@selector(dyToggleSortMode)];
            self.navigationItem.leftBarButtonItem = _dySortButton;
        }
    }
    self.tableView.backgroundColor = self.dyEmbeddedStyle ? [UIColor clearColor] : UIColor.systemGroupedBackgroundColor;
    if (self.dyEmbeddedStyle) {
        self.view.backgroundColor = [UIColor clearColor];
    }
}

- (void)dyDone {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)dyToggleSortMode {
    BOOL sorting = !self.tableView.editing;
    [self.tableView setEditing:sorting animated:YES];
    _dySortButton.title = sorting ? @"完成排序" : @"排序";
}

- (void)dyShareToggle:(UISwitch *)toggle {
    UIView *view = toggle;
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    NSIndexPath *ip = view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
    if (!ip || ip.row < 0 || (NSUInteger)ip.row >= _entries.count) return;
    NSString *itemID = _entries[(NSUInteger)ip.row][@"id"];
    if (itemID) [NSUserDefaults.standardUserDefaults setBool:toggle.isOn forKey:DYShareMenuHideKey(itemID)];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return _entries.count ? (NSInteger)_entries.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.backgroundColor = self.dyEmbeddedStyle ? [UIColor clearColor] : UIColor.secondarySystemGroupedBackgroundColor;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    if (!_entries.count) {
        cell.textLabel.text = @"尚未收录按钮，先打开一次分享面板";
        cell.textLabel.textColor = UIColor.secondaryLabelColor;
        return cell;
    }
    NSDictionary *entry = _entries[(NSUInteger)indexPath.row];
    NSString *title = entry[@"title"] ?: entry[@"id"];
    if (self.dyEmbeddedStyle) {
        cell.textLabel.text = title;
    } else {
        cell.textLabel.text = [NSString stringWithFormat:@"移除「%@」", title];
        UISwitch *toggle = [UISwitch new];
        toggle.on = [NSUserDefaults.standardUserDefaults boolForKey:DYShareMenuHideKey(entry[@"id"])];
        toggle.accessibilityLabel = cell.textLabel.text;
        [toggle addTarget:self action:@selector(dyShareToggle:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
    }
    cell.textLabel.textColor = UIColor.labelColor;
    return cell;
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath { return _entries.count > 0; }
- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath { return UITableViewCellEditingStyleNone; }
- (BOOL)tableView:(UITableView *)tableView shouldIndentWhileEditingRowAtIndexPath:(NSIndexPath *)indexPath { return NO; }
- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)indexPath { return _entries.count > 0; }

- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)sourceIndexPath toIndexPath:(NSIndexPath *)destinationIndexPath {
    NSDictionary *entry = _entries[(NSUInteger)sourceIndexPath.row];
    [_entries removeObjectAtIndex:(NSUInteger)sourceIndexPath.row];
    [_entries insertObject:entry atIndex:(NSUInteger)destinationIndexPath.row];
    NSMutableArray<NSString *> *order = [NSMutableArray arrayWithCapacity:_entries.count];
    for (NSDictionary *e in _entries) [order addObject:e[@"id"]];
    DYShareMenuSetOrder(order);
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return self.dyEmbeddedStyle ? @"拖动右侧手柄调整顺序（只在同一行内有效），下次打开分享面板生效。" : @"开关打开的按钮会从分享面板移除；点左上角「排序」可拖动调整顺序（只在同一行内有效）。下次打开分享面板生效。";
}

@end

@interface DYConfirmPanelViewController : UITableViewController
@end

@implementation DYConfirmPanelViewController

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"二次确认";
    DYStylePanelNavigationBar(self);
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(dyDone)];
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
}

- (void)dyDone {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return DYLikeActionCount;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSArray<NSString *> *confirmTitles = @[@"启用点赞二次确认", @"启用收藏二次确认", @"启用关注二次确认", @"启用评论点赞二次确认", @"启用评论点踩二次确认"];
    NSUInteger index = (NSUInteger)indexPath.row;
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.textLabel.text = confirmTitles[index];
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.textLabel.textColor = UIColor.labelColor;
    cell.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    UISwitch *toggle = [UISwitch new];
    toggle.on = DYLikeEnabled((DYLikeActionType)index);
    toggle.tag = (NSInteger)index;
    toggle.accessibilityLabel = confirmTitles[index];
    [toggle addTarget:self action:@selector(dyToggleChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    return cell;
}

- (void)dyToggleChanged:(UISwitch *)toggle {
    if (toggle.tag < 0 || (NSUInteger)toggle.tag >= DYLikeActionCount) return;
    NSArray<NSString *> *keys = @[DYLikeLikeEnabledKey, DYLikeFavoriteEnabledKey, DYLikeFollowEnabledKey,
        DYLikeCommentLikeEnabledKey, DYLikeCommentDislikeEnabledKey];
    [NSUserDefaults.standardUserDefaults setBool:toggle.isOn forKey:keys[(NSUInteger)toggle.tag]];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return @"开启后，抖音对应操作会先显示确认弹窗；设置修改后立即生效。";
}

@end

@interface DYProfileTabsPanelViewController : UITableViewController
@end

@implementation DYProfileTabsPanelViewController

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"我的页分页";
    DYStylePanelNavigationBar(self);
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(dyDone)];
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
}

- (void)dyDone {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return 5;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSArray<NSString *> *tabTitles = @[@"移除作品", @"移除日常", @"移除喜欢", @"移除收藏", @"移除足迹"];
    NSUInteger row = (NSUInteger)indexPath.row;
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.textLabel.text = tabTitles[row];
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.textLabel.textColor = UIColor.labelColor;
    cell.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    UISwitch *toggle = [UISwitch new];
    NSArray<NSString *> *tabKeys = @[DYProfileRemovePostTabKey, DYProfileRemoveDailyTabKey, DYProfileRemoveLikeTabKey, DYProfileRemoveFavoriteTabKey, DYProfileRemoveFootprintTabKey];
    toggle.on = [NSUserDefaults.standardUserDefaults boolForKey:tabKeys[row]];
    toggle.tag = (NSInteger)row;
    toggle.accessibilityLabel = tabTitles[row];
    [toggle addTarget:self action:@selector(dyTabToggleChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    return cell;
}

- (void)dyTabToggleChanged:(UISwitch *)toggle {
    NSArray<NSString *> *tabKeys = @[DYProfileRemovePostTabKey, DYProfileRemoveDailyTabKey, DYProfileRemoveLikeTabKey, DYProfileRemoveFavoriteTabKey, DYProfileRemoveFootprintTabKey];
    if (toggle.tag < 0 || (NSUInteger)toggle.tag >= tabKeys.count) return;
    NSString *key = tabKeys[(NSUInteger)toggle.tag];
    [NSUserDefaults.standardUserDefaults setBool:toggle.isOn forKey:key];
    dispatch_async(dispatch_get_main_queue(), ^{
        DYProfileTabsRefresh();
    });
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return @"开启后，我的页不显示对应分页；关闭后恢复显示。五项全开时不会真的移光，会保留全部分页。喜欢/收藏也可以双击分页标题切换：作品→收藏、日常→喜欢。";
}

@end

@implementation DYLikeSettingsViewController {
    UIView *_amzzHeader;
    UIImageView *_amzzBackArrow;
    UILabel *_amzzTitleLabel;
}

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // 隐藏系统导航栏，用插件自己的头部（完全控制，无玻璃）
    self.navigationController.navigationBarHidden = YES;
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
    self.tableView.separatorColor = UIColor.separatorColor;
    // 关掉系统自动安全区适配，避免和手动 contentInset 叠加导致大空隙
    if (@available(iOS 11.0, *)) {
        self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    }
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 58;
    self.tableView.sectionHeaderHeight = UITableViewAutomaticDimension;
    self.tableView.sectionFooterHeight = UITableViewAutomaticDimension;
    self.tableView.showsVerticalScrollIndicator = NO;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateTheme)
        name:DYLikeThemeDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(updateTheme)
        name:UIApplicationDidBecomeActiveNotification object:nil];
    [self updateTheme];
    [self setupAmzzHeader];
}

// 插件自己的头部：返回箭头 + AMZZ 标题，无玻璃
- (void)setupAmzzHeader {
    if (_amzzHeader) return;
    UIView *header = [[UIView alloc] init];
    header.backgroundColor = UIColor.systemGroupedBackgroundColor;
    // 初始 frame，y 会在 layout 和滚动时修正
    header.frame = CGRectMake(0, -100, 100, 100);
    [self.tableView addSubview:header];
    _amzzHeader = header;

    UIImageView *arrow = [[UIImageView alloc] initWithImage:
        [[UIImage systemImageNamed:@"chevron.left"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    arrow.tintColor = UIColor.labelColor;
    arrow.contentMode = UIViewContentModeScaleAspectFit;
    arrow.userInteractionEnabled = YES;
    [arrow addGestureRecognizer:[[UITapGestureRecognizer alloc]
        initWithTarget:self action:@selector(amzzGoBackTap:)]];
    [header addSubview:arrow];
    _amzzBackArrow = arrow;

    UILabel *title = [[UILabel alloc] init];
    title.text = @"AMZZ";
    title.font = [UIFont boldSystemFontOfSize:17];
    title.textColor = UIColor.labelColor;
    title.textAlignment = NSTextAlignmentCenter;
    [header addSubview:title];
    _amzzTitleLabel = title;

    [self layoutAmzzHeader];
}

// 头部布局：只更新宽高和内部位置，y 由 scrollViewDidScroll 管理
- (void)layoutAmzzHeader {
    if (!_amzzHeader) return;
    CGFloat statusH = self.view.safeAreaInsets.top;
    if (statusH < 20) {
        UIWindow *win = self.view.window;
        if (win) statusH = win.safeAreaInsets.top;
        if (statusH < 20) statusH = 59;
    }
    CGFloat headerH = statusH + 44;
    CGFloat w = self.view.bounds.size.width;
    // 只调宽高，不动 y（避免和 scrollViewDidScroll 打架）
    CGRect f = _amzzHeader.frame;
    f.size.width = w;
    f.size.height = headerH;
    _amzzHeader.frame = f;
    _amzzHeader.backgroundColor = UIColor.systemGroupedBackgroundColor;
    _amzzBackArrow.frame = CGRectMake(14, statusH + 11, 22, 22);
    _amzzTitleLabel.frame = CGRectMake(0, statusH, w, 44);
    // contentInset 只设一次，避免重复设置导致跳动
    UIEdgeInsets current = self.tableView.contentInset;
    if (fabs(current.top - headerH) > 0.5) {
        self.tableView.contentInset = UIEdgeInsetsMake(headerH, 0, 0, 0);
        self.tableView.scrollIndicatorInsets = self.tableView.contentInset;
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutAmzzHeader];
}

// 头部跟随滚动固定在顶部
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (_amzzHeader) {
        CGRect f = _amzzHeader.frame;
        f.origin.x = scrollView.contentOffset.x;
        f.origin.y = scrollView.contentOffset.y;
        _amzzHeader.frame = f;
        [self.tableView bringSubviewToFront:_amzzHeader];
    }
}

- (void)amzzGoBackTap:(UITapGestureRecognizer *)gesture {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // 隐藏系统导航栏，用插件自己的头部
    self.navigationController.navigationBarHidden = YES;
    [self updateTheme];
    [self.tableView reloadData];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    // 初始定位头部 y
    if (_amzzHeader) {
        CGRect f = _amzzHeader.frame;
        f.origin.x = self.tableView.contentOffset.x;
        f.origin.y = self.tableView.contentOffset.y;
        _amzzHeader.frame = f;
        [self.tableView bringSubviewToFront:_amzzHeader];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    // 恢复系统导航栏，避免影响抖音其他页面
    self.navigationController.navigationBarHidden = NO;
}

- (void)updateTheme {
    UIUserInterfaceStyle style = DYLikeUserInterfaceStyle();
    if (self.overrideUserInterfaceStyle != style) self.overrideUserInterfaceStyle = style;
    // 刷新自定义头部颜色
    if (_amzzHeader) {
        _amzzHeader.backgroundColor = UIColor.systemGroupedBackgroundColor;
        _amzzBackArrow.tintColor = UIColor.labelColor;
        _amzzTitleLabel.textColor = UIColor.labelColor;
    }
    [self setNeedsStatusBarAppearanceUpdate];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self updateTheme];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return DYLikeUserInterfaceStyle() == UIUserInterfaceStyleDark ? UIStatusBarStyleLightContent : UIStatusBarStyleDarkContent;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return 1; // 每个分区一行入口，点开是独立弹窗页
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *header = [[UIView alloc] init];
    UILabel *label = [[UILabel alloc] init];
    label.text = section == 0 ? @"二次确认" : (section == 1 ? @"我的页分页" : @"分享面板精简");
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor secondaryLabelColor];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:20],
        [label.topAnchor constraintEqualToAnchor:header.topAnchor constant:2],
        [label.bottomAnchor constraintEqualToAnchor:header.bottomAnchor constant:-2]
    ]];
    return header;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return UITableViewAutomaticDimension;
}

- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForHeaderInSection:(NSInteger)section {
    return 22;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 1) return @"点开设置要移除的分页。";
    if (section == 2) return @"点开可逐个移除分享面板的按钮并拖动排序；先打开一次分享面板，按钮会自动收录。";
    return @"点开设置各项二次确认。";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 2) {
        NSArray<NSDictionary *> *catalog = DYShareMenuCatalog();
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                                        reuseIdentifier:nil];
        cell.textLabel.text = @"按钮移除与排序";
        cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
        cell.textLabel.adjustsFontForContentSizeCategory = YES;
        cell.textLabel.textColor = UIColor.labelColor;
        cell.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        NSUInteger removed = 0;
        for (NSDictionary *entry in catalog) {
            if ([NSUserDefaults.standardUserDefaults boolForKey:DYShareMenuHideKey(entry[@"id"])]) removed++;
        }
        cell.detailTextLabel.text = !catalog.count ? @"未收录" : (removed ? [NSString stringWithFormat:@"已移除 %lu 项", (unsigned long)removed] : @"未移除");
        return cell;
    }

    if (indexPath.section == 1) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                                        reuseIdentifier:nil];
        cell.textLabel.text = @"分页移除";
        cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
        cell.textLabel.adjustsFontForContentSizeCategory = YES;
        cell.textLabel.textColor = UIColor.labelColor;
        cell.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        NSUInteger removedTabs = 0;
        for (NSString *tabKey in @[DYProfileRemovePostTabKey, DYProfileRemoveDailyTabKey, DYProfileRemoveLikeTabKey, DYProfileRemoveFavoriteTabKey, DYProfileRemoveFootprintTabKey]) {
            if ([NSUserDefaults.standardUserDefaults boolForKey:tabKey]) removedTabs++;
        }
        cell.detailTextLabel.text = removedTabs ? [NSString stringWithFormat:@"已移除 %lu 项", (unsigned long)removedTabs] : @"未移除";
        return cell;
    }

    // section 0 入口行
    NSUInteger enabledCount = 0;
    for (NSUInteger i = 0; i < DYLikeActionCount; i++) {
        if (DYLikeEnabled((DYLikeActionType)i)) enabledCount++;
    }
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                                    reuseIdentifier:nil];
    cell.textLabel.text = @"二次确认项";
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.textLabel.textColor = UIColor.labelColor;
    cell.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.detailTextLabel.text = enabledCount ? [NSString stringWithFormat:@"已启用 %lu 项", (unsigned long)enabledCount] : @"未启用";
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) {
        DYConfirmPanelViewController *confirm = [DYConfirmPanelViewController new];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:confirm];
        [self presentViewController:nav animated:YES completion:nil];
        return;
    }
    if (indexPath.section == 1) {
        DYProfileTabsPanelViewController *tabs = [DYProfileTabsPanelViewController new];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:tabs];
        [self presentViewController:nav animated:YES completion:nil];
        return;
    }
    if (indexPath.section == 2) {
        DYSharePanelViewController *panel = [DYSharePanelViewController new];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:panel];
        [self presentViewController:nav animated:YES completion:nil];
    }
}

- (void)closeSettings {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

static UIViewController *DYLikeTop(UIViewController *controller) {
    if (controller.presentedViewController && !controller.presentedViewController.isBeingDismissed) {
        return DYLikeTop(controller.presentedViewController);
    }
    if ([controller isKindOfClass:UINavigationController.class]) {
        return DYLikeTop(((UINavigationController *)controller).visibleViewController);
    }
    if ([controller isKindOfClass:UITabBarController.class]) {
        return DYLikeTop(((UITabBarController *)controller).selectedViewController);
    }
    return controller;
}

void DYLikeOpenSettings(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = DYLikeActiveWindow();
        UIViewController *top = DYLikeTop(window.rootViewController);
        if (!top || [top isKindOfClass:DYLikeSettingsViewController.class]) return;

        DYLikeSettingsViewController *settings = [DYLikeSettingsViewController new];
        settings.overrideUserInterfaceStyle = DYLikeUserInterfaceStyle();
        if (top.navigationController) {
            [top.navigationController pushViewController:settings animated:YES];
        } else {
            UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:settings];
            // 无返回按钮，顶部只保留 AMZZ
            [top presentViewController:navigation animated:YES completion:nil];
        }
    });
}

UIViewController *DYLikeMakeSharePanelController(void) {
    DYSharePanelViewController *panel = [DYSharePanelViewController new];
    panel.dyEmbeddedStyle = YES;
    return panel;
}

static BOOL DYLikeSet(id object, NSString *key, id value) {
    @try {
        [object setValue:value forKey:key];
        return YES;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

// 仅在抖音设置主页显示插件入口。
static BOOL DYLikeIsMainSettingsPage(id owner, NSArray *sections) {
    id controller = DYLikeRead(owner, @"controllerDelegate");
    Class settingsClass = NSClassFromString(@"AWESettingsTableViewController");
    if (controller && settingsClass && ![controller isKindOfClass:settingsClass]) return NO;
    for (id section in sections) {
        if ([DYLikeRead(section, @"sectionHeaderTitle") isEqual:@"账号"]) return YES;
    }
    return NO;
}

void DYLikeInstallSettingsHook(void) {
    static BOOL installed;
    if (installed) return;
    Class cls = NSClassFromString(@"AWESettingsViewModel");
    Class itemClass = NSClassFromString(@"AWESettingItemModel");
    Class sectionClass = NSClassFromString(@"AWESettingSectionModel");
    SEL selector = NSSelectorFromString(@"sectionDataArray");
    Method method = class_getInstanceMethod(cls, selector);
    if (!method || !itemClass || !sectionClass) return;
    NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    if (signature.numberOfArguments != 2 || signature.methodReturnType[0] != '@') return;

    IMP original = method_getImplementation(method);
    IMP replacement = imp_implementationWithBlock(^id(id owner) {
        id value = ((id (*)(id, SEL))original)(owner, selector);
        if (![value isKindOfClass:NSArray.class]) return value;
        if (!DYLikeIsMainSettingsPage(owner, value)) return value;
        for (id section in value) {
            id items = DYLikeRead(section, @"itemArray");
            if (![items isKindOfClass:NSArray.class]) continue;
            for (id item in items) {
                if ([DYLikeRead(item, @"identifier") isEqual:@"DYSecondaryConfirmation.Settings"]) return value;
            }
        }

        id item = [itemClass new];
        BOOL valid = DYLikeSet(item, @"identifier", @"DYSecondaryConfirmation.Settings");
        valid &= DYLikeSet(item, @"title", @"AMZZ");
        valid &= DYLikeSet(item, @"cellType", @26);
        valid &= DYLikeSet(item, @"cellTappedBlock", ^{ DYLikeOpenSettings(); });
        DYLikeSet(item, @"detail", DYLikeVersion);
        DYLikeSet(item, @"isEnable", @YES);
        DYLikeSet(item, @"colorStyle", @2);
        DYLikeSet(item, @"svgIconImageName", @"ic_gearsimplify_outlined_20");
        DYLikeSet(item, @"specificIconImage", [UIImage systemImageNamed:@"checkmark.circle.fill"]);

        id section = [sectionClass new];
        valid &= DYLikeSet(section, @"itemArray", @[item]);
        DYLikeSet(section, @"sectionHeaderTitle", @"AMZZ");
        DYLikeSet(section, @"sectionHeaderHeight", @40);
        if (!valid) return value;
        NSMutableArray *sections = [value mutableCopy];
        // 有插件（"账号"不在第一位）就放第二位，没插件就置顶
        NSUInteger insertIndex = 0;
        for (NSUInteger i = 0; i < sections.count; i++) {
            if ([DYLikeRead(sections[i], @"sectionHeaderTitle") isEqual:@"账号"]) {
                insertIndex = (i > 0) ? 1 : 0;
                break;
            }
        }
        if (insertIndex > sections.count) insertIndex = sections.count;
        [sections insertObject:section atIndex:insertIndex];
        return sections;
    });
    class_replaceMethod(cls, selector, replacement, method_getTypeEncoding(method));
    installed = YES;
}
