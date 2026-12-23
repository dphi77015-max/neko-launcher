//
//  ZL2RendererRepoViewController.m
//  Amethyst
//
//  ★Task475 在线渲染器仓库页。双区表：0 = 远程目录（renderer-repo/index.json
//  三镜像拉取）/ 1 = 本地已装渲染器插件档（PLRendererPluginService 扫描）。
//  行尾动作：安装 / 更新 / 已安装（灰）；安装链 = 镜像下载（cache-busting
//  query，Task342 判例）→ 内存 sha256 → installRendererPluginFromZip 全量
//  校验（首装自动启用）。下载走后台队列 + 装入态防重入（ame333 同款）。
//

#import "ZL2RendererRepoViewController.h"
#import "ZL2Theme.h"
#import "ZL2M3Kit.h"
#import "PLRendererPluginService.h"
#import "utils.h" // localize

#import <CommonCrypto/CommonDigest.h>

// Downloads are checked against the catalog shipped in the app bundle.
static NSString * const ame475_repoBaseOfficial = @"https://raw.githubusercontent.com/dphi77015-max/neko-launcher/55b139cfa4f308c310a523af7f59e0b8d3fc26b4/renderer-repo/";
static NSString * const ame475_repoBaseJsdelivr = @"https://cdn.jsdelivr.net/gh/dphi77015-max/neko-launcher@55b139cfa4f308c310a523af7f59e0b8d3fc26b4/renderer-repo/";
static NSString * const ame475_repoMirrorPrefKey = @"ame475.renderer.repo.mirror";

// ═══ 动作卡 cell（插件仓库页 Ame431PluginRepoCardCell 同款接棒：自持实现
//   零跨文件符号依赖；右缘/宽/高/纵向中心显式钉死防复用漂移）═══
@interface Ame475RendererRepoCardCell : UITableViewCell
@property (nonatomic, copy) void (^ame475_actionHandler)(void);
- (void)ame475_setTitles:(NSString *)title sub:(NSString *)sub;
- (void)ame475_applyActionStyle:(NSInteger)style title:(NSString *)title handler:(void (^)(void))handler;
@end

@implementation Ame475RendererRepoCardCell {
    UILabel *_ame475_title;
    UILabel *_ame475_sub;
    UIButton *_ame475_button;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        UIView *card = [[UIView alloc] init];
        card.translatesAutoresizingMaskIntoConstraints = NO;
        card.backgroundColor = [ZL2Theme surfaceContainer];
        card.layer.cornerRadius = [ZL2Theme radiusL];
        card.layer.masksToBounds = YES;
        [self.contentView addSubview:card];

        _ame475_title = [[UILabel alloc] init];
        _ame475_title.font = [ZL2Theme fontTitleMedium];
        _ame475_title.textColor = [ZL2Theme onSurface];
        _ame475_title.numberOfLines = 1;
        _ame475_title.lineBreakMode = NSLineBreakByTruncatingTail;
        _ame475_title.translatesAutoresizingMaskIntoConstraints = NO;
        [card addSubview:_ame475_title];

        _ame475_sub = [[UILabel alloc] init];
        _ame475_sub.font = [ZL2Theme fontLabelMedium];
        _ame475_sub.textColor = [ZL2Theme onSurfaceVariant];
        _ame475_sub.numberOfLines = 3;
        _ame475_sub.lineBreakMode = NSLineBreakByTruncatingTail;
        _ame475_sub.translatesAutoresizingMaskIntoConstraints = NO;
        [card addSubview:_ame475_sub];

        _ame475_button = [UIButton buttonWithType:UIButtonTypeCustom];
        _ame475_button.translatesAutoresizingMaskIntoConstraints = NO;
        _ame475_button.layer.cornerRadius = [ZL2Theme radiusS];
        _ame475_button.layer.masksToBounds = YES;
        _ame475_button.titleLabel.font = [ZL2Theme fontLabelMedium];
        _ame475_button.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 12);
        [_ame475_button addTarget:self action:@selector(ame475_actionTapped)
               forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:_ame475_button];

        [NSLayoutConstraint activateConstraints:@[
            [card.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:6],
            [card.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-6],
            [card.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [card.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

            [_ame475_button.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
            [_ame475_button.widthAnchor constraintGreaterThanOrEqualToConstant:64],
            [_ame475_button.heightAnchor constraintEqualToConstant:30],
            [_ame475_button.centerYAnchor constraintEqualToAnchor:_ame475_title.centerYAnchor],

            [_ame475_title.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
            [_ame475_title.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
            [_ame475_title.trailingAnchor constraintLessThanOrEqualToAnchor:_ame475_button.leadingAnchor constant:-10],

            [_ame475_sub.topAnchor constraintEqualToAnchor:_ame475_title.bottomAnchor constant:4],
            [_ame475_sub.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
            [_ame475_sub.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
            [_ame475_sub.bottomAnchor constraintLessThanOrEqualToAnchor:card.bottomAnchor constant:-12],
        ]];
    }
    return self;
}

- (void)ame475_setTitles:(NSString *)title sub:(NSString *)sub {
    _ame475_title.text = title;
    _ame475_sub.text = sub;
}

- (void)ame475_applyActionStyle:(NSInteger)style title:(NSString *)title handler:(void (^)(void))handler {
    _ame475_button.hidden = (style == 3);
    self.ame475_actionHandler = (style == 3) ? nil : handler;
    if (style == 3) return;
    switch (style) {
        case 1:   // 已安装（灰）
            _ame475_button.backgroundColor = [ZL2Theme surfaceContainerHighest];
            [_ame475_button setTitleColor:[ZL2Theme onSurfaceVariant] forState:UIControlStateNormal];
            break;
        case 2:   // 可更新（warning）
            _ame475_button.backgroundColor = [ZL2Theme warning];
            [_ame475_button setTitleColor:[ZL2Theme onPrimary] forState:UIControlStateNormal];
            break;
        case 4:   // ★Task477 卸载（error destructive）
            _ame475_button.backgroundColor = [ZL2Theme error];
            [_ame475_button setTitleColor:[ZL2Theme onPrimary] forState:UIControlStateNormal];
            break;
        default:  // 安装/更新中（primary）
            _ame475_button.backgroundColor = [ZL2Theme primary];
            [_ame475_button setTitleColor:[ZL2Theme onPrimary] forState:UIControlStateNormal];
            break;
    }
    [_ame475_button setTitle:title forState:UIControlStateNormal];
}

- (void)ame475_actionTapped {
    void (^ame475_h)(void) = self.ame475_actionHandler;
    if (ame475_h) ame475_h();
}

@end

// ═══ 主页面 ═══
@interface ZL2RendererRepoViewController () <UITableViewDelegate, UITableViewDataSource>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *remoteItems;  // {id,name,version,summary,file,size,sha256,official}
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *installedItems; // {pluginId,rendererName,version,enabled}
@property (nonatomic, strong) NSMutableSet<NSString *> *installing;         // 插件 id 防重入
@property (nonatomic, copy, nullable) NSString *remoteStatus;               // 远程区状态行（nil=隐藏）
@property (nonatomic, assign) BOOL remoteFetched;
@end

@implementation ZL2RendererRepoViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [ZL2Theme surface];
    self.title = localize(@"ame475.repo.title", @"渲染器仓库");
    self.remoteItems = [NSMutableArray array];
    self.installedItems = [NSMutableArray array];
    self.installing = [NSMutableSet set];
    self.remoteStatus = localize(@"ame475.repo.fetching", @"正在拉取在线目录…");

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.translatesAutoresizingMaskIntoConstraints = NO;
    self.table.backgroundColor = [UIColor clearColor];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.delegate = self;
    self.table.dataSource = self;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 88.0;
    self.table.contentInset = UIEdgeInsetsMake(6, 0, 16, 0);
    [self.table registerClass:[Ame475RendererRepoCardCell class]
           forCellReuseIdentifier:@"Ame475RendererRepoCardCell"];
    [self.view addSubview:self.table];

    [NSLayoutConstraint activateConstraints:@[
        [self.table.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [self.table.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.table.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.table.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    [self ame475_reloadInstalled];
    [self ame475_fetchRemoteIndex];   // 异步非阻塞，回来 reload
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self ame475_reloadInstalled];
    [self.table reloadData];
}

// 已装档回查（按插件 id 对齐远程目录条目；未装 = nil）
- (nullable NSDictionary *)ame475_installedEntryForId:(NSString *)pid {
    for (NSDictionary *ame475_i in self.installedItems) {
        if ([ame475_i[@"pluginId"] isKindOfClass:[NSString class]]
            && [(NSString *)ame475_i[@"pluginId"] isEqualToString:pid]) {
            return ame475_i;
        }
    }
    return nil;
}

#pragma mark - 本地已装面

- (void)ame475_reloadInstalled {
    [self.installedItems removeAllObjects];
    NSArray<PLRendererPluginEntry *> *ame475_entries = [PLRendererPluginService availableRenderers];
    for (PLRendererPluginEntry *ame475_e in ame475_entries) {
        [self.installedItems addObject:@{
            @"pluginId": ame475_e.pluginId ?: @"",
            @"rendererName": ame475_e.rendererName ?: @"",
            @"version": ame475_e.version ?: @"",
            @"enabled": @(ame475_e.enabled),
        }];
    }
}

#pragma mark - Renderer catalog

+ (NSArray<NSString *> *)ame494_mirrorChainWithStickyBase:(NSString *)stickyBase {
    if ([stickyBase isEqualToString:ame475_repoBaseJsdelivr]) {
        return @[ame475_repoBaseJsdelivr, ame475_repoBaseOfficial];
    }
    return @[ame475_repoBaseOfficial, ame475_repoBaseJsdelivr];
}

- (void)ame475_fetchRemoteIndex {
    NSURL *url = [NSBundle.mainBundle URLForResource:@"renderer-catalog" withExtension:@"json"];
    NSData *data = url ? [NSData dataWithContentsOfURL:url] : nil;
    NSArray<NSDictionary *> *renderers = [self.class rendererCatalogFromData:data];
    [self.remoteItems setArray:renderers];
    self.remoteFetched = YES;
    self.remoteStatus = renderers.count == 0
        ? localize(@"neko.renderer.catalog_invalid", @"The bundled renderer catalog could not be read.")
        : nil;
    [self.table reloadData];
}

+ (NSArray<NSDictionary *> *)rendererCatalogFromData:(NSData *)data {
    id catalog = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    if (![catalog isKindOfClass:NSDictionary.class] ||
        ![catalog[@"schema"] isEqual:@1] ||
        ![catalog[@"renderers"] isKindOfClass:NSArray.class]) return @[];

    NSRegularExpression *package = [NSRegularExpression
        regularExpressionWithPattern:@"^plugins/[a-zA-Z0-9][a-zA-Z0-9._-]*[.]zip\\z" options:0 error:nil];
    NSCharacterSet *invalidDigest = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"] invertedSet];
    NSMutableSet<NSString *> *ids = [NSMutableSet set];
    NSMutableArray<NSDictionary *> *renderers = [NSMutableArray array];
    for (id entry in catalog[@"renderers"]) {
        if (![entry isKindOfClass:NSDictionary.class]) return @[];
        for (NSString *key in @[@"id", @"name", @"version", @"file", @"sha256", @"summary"]) {
            NSString *value = entry[key];
            if (![value isKindOfClass:NSString.class] || value.length == 0) return @[];
        }
        NSString *identifier = entry[@"id"];
        NSString *file = entry[@"file"];
        NSString *digest = entry[@"sha256"];
        NSNumber *size = entry[@"size"];
        if ([ids containsObject:identifier] ||
            ![package numberOfMatchesInString:file options:0 range:NSMakeRange(0, file.length)] ||
            digest.length != 64 || [digest rangeOfCharacterFromSet:invalidDigest].location != NSNotFound ||
            ![size isKindOfClass:NSNumber.class] || size.doubleValue <= 0 ||
            size.doubleValue != size.unsignedLongLongValue) return @[];
        [ids addObject:identifier];
        [renderers addObject:entry];
    }
    return renderers;
}

#pragma mark - 表格

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;   // 0 = 远程目录 / 1 = 本地已装
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        if (self.remoteItems.count > 0) return self.remoteItems.count;
        return (self.remoteStatus.length > 0 || !self.remoteFetched) ? 1 : 0;   // 状态行/空态占位
    }
    return self.installedItems.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return localize(@"ame475.repo.section_remote", @"在线目录");
    return self.installedItems.count > 0 ? localize(@"ame475.repo.section_local", @"已安装") : nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    Ame475RendererRepoCardCell *cell = [self.table dequeueReusableCellWithIdentifier:@"Ame475RendererRepoCardCell"
                                                                       forIndexPath:indexPath];
    if (indexPath.section == 0) {
        if (self.remoteItems.count == 0) {
            NSString *ame475_status = self.remoteStatus ?: localize(@"ame475.repo.empty", @"在线目录为空");
            [cell ame475_setTitles:ame475_status sub:@""];
            [cell ame475_applyActionStyle:3 title:@"" handler:nil];
            return cell;
        }
        NSDictionary *ame475_p = self.remoteItems[(NSUInteger)indexPath.row];
        NSString *ame475_pid = ame475_p[@"id"];
        NSString *ame475_title = [NSString stringWithFormat:@"%@  v%@",
            localize([@"neko.renderer.name." stringByAppendingString:ame475_pid], ame475_p[@"name"]), ame475_p[@"version"] ?: @"?"];
        double ame475_sizeMB = [ame475_p[@"size"] doubleValue] / (1024 * 1024);
        NSString *ame475_sub = [NSString stringWithFormat:@"%@\n%@ · %.1f MB · sha256 ✓",
            localize([@"neko.renderer.summary." stringByAppendingString:ame475_pid], ame475_p[@"summary"]),
            localize(@"ame475.repo.official", @"官方件"), (double)ame475_sizeMB];
        [cell ame475_setTitles:ame475_title sub:ame475_sub];

        NSDictionary *ame475_installed = [self ame475_installedEntryForId:ame475_pid];
        if ([self.installing containsObject:ame475_pid]) {
            [cell ame475_applyActionStyle:0
                                    title:localize(@"ame475.repo.installing", @"下载中…")
                                  handler:nil];
        } else if (ame475_installed == nil) {
            __weak typeof(self) wself475 = self;
            [cell ame475_applyActionStyle:0
                                    title:localize(@"ame475.repo.install", @"安装")
                                  handler:^{ [wself475 ame475_beginRemoteInstallForPluginId:ame475_pid]; }];
        } else if ([ame475_installed[@"version"] isEqualToString:ame475_p[@"version"]]) {
            [cell ame475_applyActionStyle:1
                                    title:localize(@"ame475.repo.installed", @"已安装")
                                  handler:nil];
        } else {
            __weak typeof(self) wself475b = self;
            [cell ame475_applyActionStyle:2
                                    title:localize(@"ame475.repo.update", @"更新")
                                  handler:^{ [wself475b ame475_beginRemoteInstallForPluginId:ame475_pid]; }];
        }
        return cell;
    }
    NSDictionary *ame475_i = self.installedItems[(NSUInteger)indexPath.row];
    NSString *ame475_isub = [NSString stringWithFormat:@"%@ · %@",
        ame475_i[@"pluginId"],
        ([ame475_i[@"enabled"] boolValue]
            ? localize(@"ame475.repo.enabled", @"已启用")
            : localize(@"ame475.repo.disabled", @"已停用（插件页可启停）"))];
    [cell ame475_setTitles:[NSString stringWithFormat:@"%@  v%@",
        ame475_i[@"rendererName"], ame475_i[@"version"]] sub:ame475_isub];
    // ★Task477 卸载入口三面之一（用户实测「装完找不到卸载」定谳）：本地已装
    //   行尾常驻卸载钮（error destructive）→ ZL2M3Dialog 红色确认 →
    //   uninstallRendererPlugin purge（插件列表页 ame429 同款语义；运行中
    //   会话不受影响，下次启动生效）。卸载后本地区重扫 + 双区表刷新。
    __weak typeof(self) wself477 = self;
    NSString *ame477_pid = ame475_i[@"pluginId"];
    [cell ame475_applyActionStyle:4
                            title:localize(@"ame477.repo.uninstall", @"卸载")
                          handler:^{
        [ZL2M3Dialog showTitle:ame475_i[@"rendererName"] ?: ame477_pid
                          body:localize(@"ame429.list.delete_confirm", nil)
                  confirmTitle:localize(@"ame429.list.delete_ok", nil)
                   destructive:YES
                    onConfirm:^{
            [PLRendererPluginService uninstallRendererPlugin:ame477_pid];
            [wself477 ame475_reloadInstalled];
            [wself477.table reloadData];
        }
                     onCancel:nil];
    }];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

#pragma mark - 远程安装链（镜像下载 → sha256 → installRendererPluginFromZip）

- (void)ame475_beginRemoteInstallForPluginId:(NSString *)pid {
    NSUInteger ame475_idx = [self.remoteItems indexOfObjectPassingTest:^BOOL(NSDictionary *p, NSUInteger idx, BOOL *stop) {
        return [p[@"id"] isKindOfClass:[NSString class]] && [(NSString *)p[@"id"] isEqualToString:pid];
    }];
    if (ame475_idx == NSNotFound) return;
    NSDictionary *ame475_p = self.remoteItems[ame475_idx];
    NSString *ame475_file = ame475_p[@"file"];
    NSString *ame475_sha = ame475_p[@"sha256"];
    if (ame475_file.length == 0 || ame475_sha.length != 64) return;
    if ([self.installing containsObject:pid]) return;
    [self.installing addObject:pid];
    [self.table reloadData];

    NSString *ame475_base = [NSUserDefaults.standardUserDefaults stringForKey:ame475_repoMirrorPrefKey];
    if (ame475_base.length == 0) ame475_base = ame475_repoBaseOfficial;
    // ★Task494（P2-13）：下载复用 index 拉取的多镜像回退链（原实现仅粘性
    //   镜像单次尝试，单镜像抖动即安装失败；对比 index 拉取四路回退）。
    NSArray<NSString *> *ame494_chain = [self.class ame494_mirrorChainWithStickyBase:ame475_base];
    __weak typeof(self) wself = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *ame475_tmpZip = [NSTemporaryDirectory()
            stringByAppendingPathComponent:
                [NSString stringWithFormat:@"ame475-repo-%@.zip", [NSUUID UUID].UUIDString]];
        AmePluginInstallResult ame475_code = AmePluginInstallErrDownload;
        NSString *ame475_installedId = nil;
        // ★Task494（P2-13）：多镜像回退下载。ame494_mirrorUsed = 命中镜像
        //   （链上 1-based 下标）；ame494_tried = 实际发起过请求的镜像数
        //   （全败时的 tier 日志口径）。
        __block NSUInteger ame494_mirrorUsed = 0;
        __block NSUInteger ame494_tried = 0;
        for (NSUInteger ame494_i = 0; ame494_i < ame494_chain.count; ame494_i++) {
            NSString *ame475_b = ame494_chain[ame494_i];
            // ★Task342 同款：下载 URL 加 cache-busting query（jsdelivr 文件级缓存
            // 失效双保险）；sha256 内存直算（ame333 范式）。
            NSURL *ame475_url = [NSURL URLWithString:[NSString stringWithFormat:@"%@%@?cb=%lld",
                ame475_b, ame475_file, (long long)([NSDate date].timeIntervalSince1970 * 1000.0)]];
            if (!ame475_url) continue;
            ame494_tried++;
            NSData *ame475_data = [NSData dataWithContentsOfURL:ame475_url];
            NSLog(@"[Ame475] renderer package download %@ via %@ -> %@B", pid, ame475_b, ame475_data ? @(ame475_data.length) : @"0");
            if (!ame475_data.length) continue;   // 本镜像空包（网络不可达/404）→ 下一镜像
            NSString *ame475_gotSha = [wself.class ame475_sha256OfData:ame475_data];
            if (ame475_data.length != [ame475_p[@"size"] unsignedLongLongValue] ||
                ![ame475_gotSha isEqualToString:ame475_sha]) {
                // sha 不符（CDN 缓存旧/仓库未同步）→ 换下一镜像再试
                NSLog(@"[Ame475] renderer package sha mismatch for %@ via %@ (got %@ want %@)", pid, ame475_b, ame475_gotSha, ame475_sha);
                ame475_code = AmePluginInstallErrShaMismatch;
                continue;
            }
            ame494_mirrorUsed = ame494_i + 1;
            // ★Task494（P2-13）：tmp zip 落盘结果显式消费（原实现忽略写失败
            //   → 后续 install 按 zip 读失败误报解压档）；失败即 disk 档。
            if (![ame475_data writeToFile:ame475_tmpZip options:NSDataWritingAtomic error:nil]) {
                ame475_code = AmePluginInstallErrMove;
                break;
            }
            ame475_code = [PLRendererPluginService installRendererPluginFromZip:ame475_tmpZip
                                                                         outId:&ame475_installedId];
            // 镜像粘性记忆（成功的通道下次优先；与 index 拉取同款）
            [NSUserDefaults.standardUserDefaults setObject:ame475_b
                                                    forKey:ame475_repoMirrorPrefKey];
            break;
        }
        [[NSFileManager defaultManager] removeItemAtPath:ame475_tmpZip error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(wself) sself = wself;
            if (!sself) return;
            [sself.installing removeObject:pid];
            [sself ame475_reloadInstalled];
            [sself.table reloadData];
            NSString *ame475_body = nil;
            // ★Task494（P2-13）：错误分级文案——按失败阶段区分网络不可达 /
            //   校验失败（manifest 结构族） / 解压失败 / 磁盘写入失败四档
            //   （原实现 ErrBadSchema/ErrReadZip 等全被吞成「下载失败（网络
            //   不可达）」）；键名 ame494.repo.download_failed.<tier>，
            //   localize 中文 fallback 兜底（strings 未落地时仍可读）。
            NSString *ame494_tier = nil;
            switch (ame475_code) {
                case AmePluginInstallOK:
                    NSLog(@"[Ame475] renderer repo install ok: %@ (id=%@, auto-enabled on first install)",
                          pid, ame475_installedId);
                    ame475_body = localize(@"ame475.repo.install_ok", @"渲染器插件已安装并启用；在设置→渲染器选择该档位后启动游戏生效。");
                    break;
                case AmePluginInstallErrReadZip:
                    ame494_tier = @"zip";
                    ame475_body = localize(@"ame494.repo.download_failed.zip", @"安装包解压失败，请重试；若持续出现请反馈该渲染器包损坏。");
                    break;
                case AmePluginInstallErrNoManifest:
                case AmePluginInstallErrBadJSON:
                case AmePluginInstallErrBadSchema:
                case AmePluginInstallErrBadEntry:
                case AmePluginInstallErrAPITooNew:
                    ame494_tier = @"schema";
                    ame475_body = localize(@"ame494.repo.download_failed.schema", @"安装包校验失败（manifest 结构非法），请反馈仓库该包损坏。");
                    break;
                case AmePluginInstallErrMove:
                    ame494_tier = @"disk";
                    ame475_body = localize(@"ame494.repo.download_failed.disk", @"磁盘写入失败，请检查存储空间后重试。");
                    break;
                case AmePluginInstallErrShaMismatch:
                    // 全镜像 sha 均不符：既有独立提示键保形（校验档的细化分支）
                    ame494_tier = @"sha";
                    ame475_body = localize(@"ame475.repo.sha_mismatch", @"下载内容校验失败（sha256 不符），请重试或切换镜像。");
                    break;
                default:
                    // AmePluginInstallErrDownload：全镜像网络不可达
                    ame494_tier = @"network";
                    ame475_body = localize(@"ame494.repo.download_failed.network", @"下载失败（网络不可达，已尝试全部镜像），请检查网络或稍后重试。");
                    break;
            }
            if (ame475_code != AmePluginInstallOK) {
                // ★Task494 P2-13：失败档位日志（network/sha 档 = 尝试镜像总数；
                //   其余档 = 命中镜像下标）
                NSLog(@"[Task494] P2-13: download failed tier=%@ mirror=%lu",
                      ame494_tier, (unsigned long)(ame494_mirrorUsed > 0 ? ame494_mirrorUsed : ame494_tried));
            }
            [ZL2M3Dialog showTitle:(ame475_code == AmePluginInstallOK
                                        ? localize(@"ame317.common.ok", @"完成")
                                        : localize(@"ame475.repo.install_failed", @"安装失败"))
                              body:ame475_body
                      confirmTitle:localize(@"ame317.common.ok", @"确定")
                       destructive:NO
                        onConfirm:nil
                         onCancel:nil];
        });
    });
}

#pragma mark - sha256（ame333 同款内存直算）

+ (NSString *)ame475_sha256OfData:(NSData *)data {
    unsigned char ame475_digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, ame475_digest);
    NSMutableString *ame475_hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int ame475_i = 0; ame475_i < CC_SHA256_DIGEST_LENGTH; ame475_i++) {
        [ame475_hex appendFormat:@"%02x", ame475_digest[ame475_i]];
    }
    return ame475_hex;
}

@end
