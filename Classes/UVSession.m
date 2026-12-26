//
//  UVSession.m
//  UserVoice
//
//  Created by UserVoice on 10/22/09.
//  Copyright 2009 UserVoice Inc. All rights reserved.
//

#import "UVSession.h"
#import "UVConfig.h"
#import "UVStyleSheet.h"
#import "YOAuth.h"
#import "UVClientConfig.h"
#import "UVForum.h"
#import "UVSubdomain.h"
#import "UVUtils.h"
#import "UVUser.h"
#import "UVAccessToken.h"
#import <stdlib.h>

#define USER_GUID @"uv-user-guid"

@implementation UVSession

+ (UVSession *)currentSession {
    static UVSession *currentSession;
    @synchronized(self) {
        if (!currentSession) {
            currentSession = [UVSession new];
        }
    }

    return currentSession;
}

- (BOOL)loggedIn {
    return _user != nil;
}

- (UVUser *)user {
    return _user;
}

- (void)setUser:(UVUser *)newUser {
    _user = newUser;
    if (_user && _externalIds) {
        for (NSString *scope in _externalIds) {
            NSString *identifier = [_externalIds valueForKey:scope];
            [_user identify:identifier withScope:scope delegate:self];
        }
    }
}

- (void)setClientConfig:(UVClientConfig *)newConfig {
    _clientConfig = newConfig;
}

- (void)setExternalId:(NSString *)identifier forScope:(NSString *)scope {
    if (_externalIds == nil) {
        _externalIds = [NSMutableDictionary dictionary];
    }
    [_externalIds setObject:identifier forKey:scope];
    if (_user) {
        [_user identify:identifier withScope:scope delegate:self];
    }
}

- (void)didIdentifyUser:(UVUser *)user {
    // nothing to do
}

// This is used when dismissing UV so that everything gets reloaded
- (void)clear {
    _requestToken = nil;
    _user = nil;
    _clientConfig = nil;
    _yOAuthConsumer = nil;
}

- (void)forgetStoredUserUnlessGuid:(NSString *)guid {
    NSUserDefaults *prefs = [NSUserDefaults standardUserDefaults];

    // Before the guid of the user was stored, only an access token recorded it
    NSString *tokenGuid = [prefs stringForKey:@"uv-accesstoken-guid"];
    NSString *storedGuid = [prefs stringForKey:USER_GUID] ?: tokenGuid;

    // An access token stored for another guid also means another user, as a version that does not
    // store the guid of the user stores an access token without it
    BOOL isSameUser = (guid == storedGuid || [guid isEqualToString:storedGuid]) && (tokenGuid == nil || [tokenGuid isEqualToString:guid]);

    if (!isSameUser) {
        // Forget the access token, the email and name of the last message, and a saved draft
        [[UVAccessToken new] remove];
        _accessToken = nil;
        [prefs removeObjectForKey:@"uv-user-email"];
        [prefs removeObjectForKey:@"uv-user-name"];
        [prefs removeObjectForKey:@"uv-message-text"];
    }

    if (guid) {
        [prefs setObject:guid forKey:USER_GUID];
    } else {
        [prefs removeObjectForKey:USER_GUID];
    }
    [prefs synchronize];
}

- (YOAuthConsumer *)yOAuthConsumer {
    if (!_yOAuthConsumer) {
        if (_config.key != nil) {
            _yOAuthConsumer = [[YOAuthConsumer alloc] initWithKey:_config.key andSecret:_config.secret];
        } else if (_clientConfig != nil) {
            _yOAuthConsumer = [[YOAuthConsumer alloc] initWithKey:_clientConfig.key andSecret:_clientConfig.secret];
        }
    }
    return _yOAuthConsumer;
}

@end
