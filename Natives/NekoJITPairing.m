#import "NekoJITPairing.h"
#import "NekoJITHelperClient.h"
#import "LauncherPreferences.h"
#import "utils.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static const NSUInteger pairingSizeLimit = 1024 * 1024;

static NSURL *pairingDirectory(void) {
    NSURL *support = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory
                                                        inDomains:NSUserDomainMask].firstObject;
    return [support URLByAppendingPathComponent:@"JIT" isDirectory:YES];
}

static NSURL *pairingFile(void) {
    return [pairingDirectory() URLByAppendingPathComponent:@"pairing.plist"];
}

static NSData *validatedPairingData(NSURL *url) {
    if (!url.isFileURL) return nil;
    NSDictionary *values = [url resourceValuesForKeys:@[NSURLIsRegularFileKey, NSURLFileSizeKey] error:nil];
    NSUInteger size = [values[NSURLFileSizeKey] unsignedIntegerValue];
    if (![values[NSURLIsRegularFileKey] boolValue] || size == 0 || size > pairingSizeLimit) return nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:nil];
    if (data.length != size) return nil;
    id value = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:nil error:nil];
    if (![value isKindOfClass:NSDictionary.class]) return nil;
    id publicKey = value[@"public_key"];
    id privateKey = value[@"private_key"];
    id identifier = value[@"identifier"];
    if (![publicKey isKindOfClass:NSData.class] || [publicKey length] != 32 ||
        ![privateKey isKindOfClass:NSData.class] || [privateKey length] != 32 ||
        ![identifier isKindOfClass:NSString.class] || [identifier length] == 0) return nil;
    return data;
}

NSData *NekoJITReadPairingFile(void) {
    return validatedPairingData(pairingFile());
}

@interface NekoJITPairingController : UIViewController <UIDocumentPickerDelegate>
@property(nonatomic, strong) UILabel *status;
@end

@implementation NekoJITPairingController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = localize(@"jit.title", nil);
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
    self.status = [UILabel new];
    self.status.numberOfLines = 0;
    self.status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.status.adjustsFontForContentSizeCategory = YES;
    UIButton *import = [UIButton buttonWithType:UIButtonTypeSystem];
    [import setTitle:localize(@"jit.import", nil) forState:UIControlStateNormal];
    [import addTarget:self action:@selector(importPairing) forControlEvents:UIControlEventTouchUpInside];
    UIButton *remove = [UIButton buttonWithType:UIButtonTypeSystem];
    [remove setTitle:localize(@"jit.remove", nil) forState:UIControlStateNormal];
    [remove addTarget:self action:@selector(confirmRemoval) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.status, import, remove]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    [scroll addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:20],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-20],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-20],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40],
    ]];
    [self refreshStatus];
}

- (void)refreshStatus {
    BOOL available = NekoJITHelperClient.shared.isAvailable && getEntitlementValue(@"get-task-allow");
    NSString *key = !available ? @"jit.unavailable" : (NekoJITReadPairingFile() ? @"jit.configured" : @"jit.missing");
    NSString *status = localize(key, nil);
    self.status.text = isJITEnabled(NO) ? [localize(@"jit.enabled", nil) stringByAppendingFormat:@"\n\n%@", status] : status;
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)importPairing {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeData] asCopy:NO];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *source = urls.firstObject;
    if (!source) return;
    BOOL accessing = [source startAccessingSecurityScopedResource];
    __block NSData *data;
    NSFileCoordinator *coordinator = [[NSFileCoordinator alloc] initWithFilePresenter:nil];
    [coordinator coordinateReadingItemAtURL:source options:0 error:nil byAccessor:^(NSURL *url) {
        data = validatedPairingData(url);
    }];
    if (accessing) [source stopAccessingSecurityScopedResource];
    if (!data) {
        self.status.text = localize(@"jit.invalid_file", nil);
        return;
    }

    NSURL *directory = pairingDirectory();
    BOOL saved = [NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES
        attributes:@{NSFileProtectionKey: NSFileProtectionComplete, NSFilePosixPermissions: @0700} error:nil] &&
        [directory setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil] &&
        [data writeToURL:pairingFile() options:NSDataWritingAtomic | NSDataWritingFileProtectionComplete error:nil];
    if (saved) {
        [self refreshStatus];
    } else {
        self.status.text = localize(@"jit.save_failed", nil);
    }
}

- (void)confirmRemoval {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:localize(@"jit.remove", nil)
        message:localize(@"jit.remove_prompt", nil) preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"Cancel", nil) style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:localize(@"jit.remove", nil) style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSURL *url = pairingFile();
        if (![NSFileManager.defaultManager fileExistsAtPath:url.path] || [NSFileManager.defaultManager removeItemAtURL:url error:nil]) {
            [self refreshStatus];
        } else {
            self.status.text = localize(@"jit.remove_failed", nil);
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

void NekoJITShowPairingSettings(UIViewController *host) {
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:[NekoJITPairingController new]];
    navigation.modalPresentationStyle = UIModalPresentationFormSheet;
    [host presentViewController:navigation animated:YES completion:nil];
}
