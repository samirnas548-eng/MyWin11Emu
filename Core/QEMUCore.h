#import <Foundation/Foundation.h>

@interface QEMUCore : NSObject
+ (NSString *)startVMWithArguments:(NSArray<NSString *> *)arguments;
@end
