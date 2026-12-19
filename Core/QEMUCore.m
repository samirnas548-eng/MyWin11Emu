#import "QEMUCore.h"

@implementation QEMUCore
+ (NSString *)startVMWithArguments:(NSArray<NSString *> *)arguments {
    return [NSString stringWithFormat:@"Prepared %lu QEMU args (no native libqemu linked yet).",
            (unsigned long)arguments.count];
}
@end
