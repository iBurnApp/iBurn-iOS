//
//  NSUserDefaults+iBurn.m
//  iBurn
//
//  Created by David Chiles on 8/1/14.
//  Copyright (c) 2014 Burning Man Earth. All rights reserved.
//

#import "NSUserDefaults+iBurn.h"
#import "iBurn-Swift.h"

static NSString *const kBRCSelectedEventsTypesKey    = @"kBRCSelectedEventsTypesKey";
static NSString *const kBRCShowExpiredEventsKey      = @"kBRCShowExpiredEventsKey";
static NSString *const kBRCRecentLocationKey         = @"kBRCRecentLocationKey";
static NSString *const kBRCHasViewedOnboardingKey = @"kBRCHasViewedOnboardingKey";
static NSString *const kBRCShowAllDayEventsKey = @"kBRCShowAllDayEventsKey";

NSString *const kBRCSortEventsByStartTimeKey = @"kBRCSortEventsByStartTimeKey";

/// The embargo latches are year-stamped (`kBRCEntered<YEAR>EmbargoPasscodeKey`) so a new
/// year's build re-arms the embargo: last year's passcode or playa visit doesn't carry over.
/// The year comes from `YearSettings.plist`, so the keys roll over with it.
static NSString *BRCEnteredEmbargoPasscodeKey(void) {
    return [NSString stringWithFormat:@"kBRCEntered%@EmbargoPasscodeKey", YearSettings.playaYear];
}

static NSString *BRCEnteredBurningManRegionKey(void) {
    return [NSString stringWithFormat:@"kBRCEntered%@BurningManRegionKey", YearSettings.playaYear];
}


@implementation NSUserDefaults (iBurn)
@dynamic showAllDayEvents;

- (NSArray *)selectedEventTypes
{
    return [self objectForKey:kBRCSelectedEventsTypesKey];
}
- (void)setSelectedEventTypes:(NSArray *)selectedEventTypes
{
    if ([selectedEventTypes count]) {
        [self setObject:selectedEventTypes forKey:kBRCSelectedEventsTypesKey];
    }
    else {
        [self removeObjectForKey:kBRCSelectedEventsTypesKey];
    }
    [self synchronize];
}

- (BOOL)showExpiredEvents
{
    return [self boolForKey:kBRCShowExpiredEventsKey];
}
- (void)setShowExpiredEvents:(BOOL)showEpiredEvents
{
    [self setBool:showEpiredEvents forKey:kBRCShowExpiredEventsKey];
    [self synchronize];
}

- (void) setRecentLocation:(CLLocation *)recentLocation {
    NSError *error = nil;
    NSData *locationData = [NSKeyedArchiver archivedDataWithRootObject:recentLocation requiringSecureCoding:YES error:&error];
    if (error) {
        NSLog(@"Error serializing location: %@", error);
    }
    [self setObject:locationData forKey:kBRCRecentLocationKey];
    [self synchronize];
}

- (CLLocation*) recentLocation {
    NSData *locationData = [self objectForKey:kBRCRecentLocationKey];
    if (!locationData) {
        return nil;
    }
    NSError *error = nil;
    CLLocation *location = [NSKeyedUnarchiver unarchivedObjectOfClass:CLLocation.class fromData:locationData error:&error];
    if (error) {
        NSLog(@"Error deserializing location: %@", error);
    }
    return location;
}

- (BOOL)enteredEmbargoPasscode
{
    return [self boolForKey:BRCEnteredEmbargoPasscodeKey()];
}

- (void)setEnteredEmbargoPasscode:(BOOL)enteredEmbargoPasscode
{
    [self setBool:enteredEmbargoPasscode forKey:BRCEnteredEmbargoPasscodeKey()];
    [self synchronize];
}

- (BOOL)enteredBurningManRegion
{
    return [self boolForKey:BRCEnteredBurningManRegionKey()];
}

- (void)setEnteredBurningManRegion:(BOOL)enteredBurningManRegion
{
    [self setBool:enteredBurningManRegion forKey:BRCEnteredBurningManRegionKey()];
    [self synchronize];
}

- (BOOL)hasViewedOnboarding {
    return [self boolForKey:kBRCHasViewedOnboardingKey];
}

- (void)setHasViewedOnboarding:(BOOL)hasViewedOnboarding {
    [self setBool:hasViewedOnboarding forKey:kBRCHasViewedOnboardingKey];
    [self synchronize];
}

- (void) setShowAllDayEvents:(BOOL)showAllDayEvents {
    [self setBool:showAllDayEvents forKey:kBRCShowAllDayEventsKey];
    [self synchronize];
}

- (BOOL) showAllDayEvents {
    return [self boolForKey:kBRCShowAllDayEventsKey];
}

@end
