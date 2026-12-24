#import <UIKit/UIKit.h>
#import "NekoRendererCatalog.h"

@interface RendererPreview : UITableViewController
@property(nonatomic) NSString *selected;
@end

@implementation RendererPreview
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Renderer";
    self.selected = @"auto";
    self.tableView.accessibilityIdentifier = @"neko.renderers";
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return NekoRendererChoices().count;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    NSArray<NSString *> *choice = NekoRendererChoices()[path.row];
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.text = NSLocalizedString(choice[1], nil);
    cell.detailTextLabel.text = [choice[0] isEqualToString:@"auto"] ? nil : choice[0];
    cell.accessoryType = [self.selected isEqualToString:choice[0]]
        ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    self.selected = NekoRendererChoices()[path.row][0];
    [tableView reloadData];
}
@end

@interface PreviewApp : UIResponder <UIApplicationDelegate>
@property(nonatomic) UIWindow *window;
@end

@implementation PreviewApp
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    RendererPreview *preview = [[RendererPreview alloc] initWithStyle:UITableViewStyleInsetGrouped];
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:preview];
    [self.window makeKeyAndVisible];
    dispatch_async(dispatch_get_main_queue(), ^{
        NSMutableSet *ids = [NSMutableSet set];
        NSArray<NSArray<NSString *> *> *choices = NekoRendererChoices();
        NSUInteger zinkRow = NSNotFound;
        for (NSUInteger row = 0; row < choices.count; row++) {
            NSArray<NSString *> *choice = choices[row];
            if ([ids containsObject:choice[0]] ||
                [NSLocalizedString(choice[1], nil) isEqualToString:choice[1]]) abort();
            [ids addObject:choice[0]];
            if ([choice[0] isEqualToString:@ RENDERER_NAME_ZINK26]) zinkRow = row;
        }
        if (zinkRow == NSNotFound) abort();
        NSIndexPath *zink = [NSIndexPath indexPathForRow:zinkRow inSection:0];
        [preview tableView:preview.tableView didSelectRowAtIndexPath:zink];
        UITableViewCell *cell = [preview tableView:preview.tableView cellForRowAtIndexPath:zink];
        if (![preview.selected isEqualToString:@ RENDERER_NAME_ZINK26] ||
            cell.accessoryType != UITableViewCellAccessoryCheckmark) abort();
        NSURL *documents = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory
                                                               inDomains:NSUserDomainMask].firstObject;
        if (![@"PASS\n" writeToURL:[documents URLByAppendingPathComponent:@"renderer-smoke.txt"]
                         atomically:YES encoding:NSUTF8StringEncoding error:nil]) abort();
    });
    return YES;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(PreviewApp.class));
    }
}
