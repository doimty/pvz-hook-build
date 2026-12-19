// Category SexySearchExtension (NSData)
@interface NSData (SexySearchExtension)
- (id)objectFromJSONData;
- (id)objectFromJSONDataWithParseOptions:(unsigned long long)arg1;
- (id)objectFromJSONDataWithParseOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)mutableObjectFromJSONData;
- (id)mutableObjectFromJSONDataWithParseOptions:(unsigned long long)arg1;
- (id)mutableObjectFromJSONDataWithParseOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)apm_MD5Data;
- (long long)apm_64LSBMD5;
- (long long)apm_64LeastSignificantBits;
- (CGImage *)stk_imageRef:(int)arg1;
- (id)stk_AESPKCS7PaddingEncryptedDataWithKey:(id)arg1 initialVector:(id)arg2;
- (id)stk_SHA256HEXUppercased;
- (id)stk_base32EncodedString;
- (id)gzipDispatchQueue;
- (id)stk_gzipCompressedDataWithError:(id *)arg1;
- (id)stk_gzipDecompressedDataWithError:(id *)arg1;
- (void)stk_gzipCompressedDataAsync:(id)arg1;
- (void)stk_gzipDecompressedDataAsync:(id)arg1;
- (id)uads_gzippedDataWithCompressionLevel:(float)arg1;
- (id)uads_gzippedData;
- (id)uads_gunzippedData;
- (BOOL)uads_isGzippedData;
- (id)tj_hexStringValue;
- (BOOL)isMTGGzippedData;
- (id)mtgGzippedDataWithCompressionLevel:(float)arg1;
- (id)mtgGzippedData;
- (id)mtgUngzippedData;
- (id)ISCompressAndEncryptWithKey:(id)arg1;
- (id)ISDecryptAndDecompressWithKey:(id)arg1;
- (id)ISAES256EncryptWithKey:(id)arg1;
- (id)ISAES256DecryptWithKey:(id)arg1;
- (id)dictionaryFromJsonData;
- (id)levelPlayGzippedDataWithCompressionLevel:(long long)arg1;
- (id)levelPlayGzippedData;
- (id)levelPlayGunzippedData;
- (BOOL)isLevelPlayGzippedData;
- (id)meta_hexString;
- (id)meta_hexStringWithSeparator:(char)arg1 bytesPerSeparation:(unsigned long long)arg2 uppercase:(BOOL)arg3;
- (id)awsgzip_gzippedDataWithCompressionLevel:(float)arg1;
- (id)awsgzip_gzippedData;
- (id)awsgzip_gunzippedData;
- (id)tbEncryptedDataWithHexKey:(id)arg1 hexIV:(id)arg2;
- (id)tbOriginalDataWithHexKey:(id)arg1 hexIV:(id)arg2;
- (id)aqGzippedDataWithCompressionLevel:(float)arg1;
- (id)aqGzippedData;
- (id)aqGzipInflate;
- (BOOL)aqIsGzippedData;
- (_NSRange)rangeOfData:(id)arg1 range:(_NSRange)arg2;
+ (id)gul_dataByInflatingGzippedData:(id)arg1 error:(id *)arg2;
+ (id)gul_dataByGzippingData:(id)arg1 error:(id *)arg2;
+ (void)stk_imageRef:(CGImage * *)arg1 data:(id)arg2 size:(int)arg3;
+ (id)stk_random128BitVector;
+ (id)stk_dataFromSecKeyRef:(__SecKey *)arg1;
+ (id)stk_dataWithBase32String:(id)arg1;
+ (id)meta_dataWithHexString:(id)arg1;
+ (id)dataFromHexString:(id)arg1;
+ (void)fillDataArray:(char * *)arg1 length:(unsigned long long)arg2 usingHexString:(id)arg3;
@end

// Category Traceback (NSObject)
@interface NSObject (Traceback)
- (BOOL)stk_jsonSerializable;
- (Class)stk_classByPropertyKey:(id)arg1;
- (unsigned long long)stk_ivarTypeByPropertyKey:(id)arg1;
- (id)stk_anyString;
- (id)stk_anyNumber;
- (id)stk_anyUrl;
- (id)stk_anyUrlQueryStringFromString:(id)arg1;
- (id)stk_array;
- (id)stk_arrayOfString;
- (id)stk_arrayOfURL;
- (id)stk_valueForKeyPath:(id)arg1;
- (id)stk_recurrentlyObjectSearch:(id)arg1;
- (id)stk_recurrentlyValueSearch:(id)arg1;
- (id)uads_deepCopy;
- (void)resolverDeepLinkURLString:(id)arg1 completionHandler:(id)arg2;
- (void)appendClickInfoFor:(id *)arg1 suffixItem:(id)arg2 deeplinkResult:(long long)arg3;
- (void)appendIgnoreTagFor:(id *)arg1 suffixItem:(id)arg2 shouldIgnoreStorekit:(BOOL)arg3 shouldIgnoreSKoverlay:(BOOL)arg4;
- (BOOL)replacePlaceHolderURLWith:(id *)arg1 suffixItem:(id)arg2;
- (void)replacePlaceholder:(id)arg1 value:(double)arg2 urlString:(id *)arg3;
- (id)addEndScreenType:(id)arg1 endScreenType:(long long)arg2;
- (id)deeplinkSuffix:(long long)arg1;
- (id)window2AddHiddenView;
- (void)performBlock_by_mv:(id)arg1 afterDelay:(double)arg2;
- (void)performBlockOnBackground_by_mv:(id)arg1;
- (void)performBlockOnAsyncDefault_by_mv:(id)arg1;
- (void)performBlockOnMainThread_by_mv:(id)arg1;
- (void)mv_setNativeAd:(id)arg1;
- (void)mv_removeNativeAd;
- (id)mv_nativeAd;
- (BOOL)IA_isNumber;
- (BOOL)IA_isString;
- (id)IA_nonEmptyStringOrNil;
- (id)adnw_configManager;
- (id)aws_properties;
- (void)aws_copyPropertiesFromObject:(id)arg1;
- (id)optValueForKey:(id)arg1;
- (id)optValueForPathArray:(id)arg1;
- (id)getAllValuesForPathArray:(id)arg1;
- (id)optValueForPath:(id)arg1;
+ (objc_ivar *)stk_ivarByProperyKey:(id)arg1;
+ (id)stk_isValid;
+ (BOOL)uads_containsMethods:(id)arg1;
+ (BOOL)containsMethod:(id)arg1;
@end

// Category Traceback (WKWebView)
@interface WKWebView (Traceback)
- (void)updateInspectableIfAvailable:(BOOL)arg1;
- (id)soomlaTraceback_init;
- (id)soomlaTraceback_initWithFrame:(CGRect)arg1 configuration:(id)arg2;
- (id)soomlaTraceback_initWithCoder:(id)arg1;
- (void)soomlaTraceback_setNavigationDelegate:(id)arg1;
- (void)soomlaTraceback_didMoveToWindow;
- (BOOL)shouldWrapDelegate:(id)arg1;
- (id)soomlaTraceback_navigationDelegate;
- (id)tbWrapDelegate:(id)arg1;
- (BOOL)shouldHoldStrongReference:(id)arg1;
+ (id)uads_getUserAgentSync;
+ (id)getUserAgentSyncFallBack:(id)arg1;
+ (void)adQualityInitialize;
@end

// Category AWSRequestSerializer (NSMutableURLRequest)
@interface NSMutableURLRequest (AWSRequestSerializer)
- (void)aws_validateHTTPMethodAndBody;
@end

// Category AWSMTLModelException (NSError)
@interface NSError (AWSMTLModelException) <UADSError>
- (id)errorInfo;
- (id)errorString;
- (id)errorCode;
- (id)errorDomain;
- (id)userInfoErrorCode;
+ (id)messagingErrorWithCode:(unsigned long long)arg1 failureReason:(id)arg2;
+ (id)apm_errorWithCode:(long long)arg1 description:(id)arg2;
+ (id)apm_errorWithCode:(long long)arg1 description:(id)arg2 monitorContext:(id)arg3;
+ (id)uads_ow_newNoContent;
+ (id)errorWithFailureDictionary:(id)arg1;
+ (id)tj_errorInvalidApiKey;
+ (id)tj_errorWrongPlatform;
+ (id)tj_errorUnsupportedOsVersion;
+ (id)tj_errorConnectPingFailed:(int)arg1 underlyingError:(id)arg2;
+ (id)tj_errorWithHttpStatusCode:(long long)arg1 responseData:(id)arg2;
+ (id)tj_errorSetCurrencyBalanceEmptyId;
+ (id)tj_errorSetCurrencyBalanceInvalidId;
+ (id)tj_errorSetCurrencyBalanceManaged;
+ (id)tj_errorSetCurrencyRequiredAmountNegativeOrZero;
+ (id)tj_errorMultipleConnectCalled;
+ (id)tj_errorCurrencyAmountNotPositiveWithTag:(long long)arg1;
+ (id)tj_errorCurrencyType:(long long)arg1 notSupportedWithTag:(long long)arg2;
+ (id)tj_errorNoopWithMessage:(id)arg1;
+ (id)tj_errorRequestFailedWithString:(id)arg1;
+ (id)awsmtl_modelErrorWithException:(id)arg1;
@end

// Category AWSMTLInversionAdditions (NSValueTransformer)
@interface NSValueTransformer (AWSMTLInversionAdditions)
- (id)awsmtl_invertedTransformer;
@end

// Category AWSMTLManipulationAdditions (NSArray)
@interface NSArray (AWSMTLManipulationAdditions) <METAURLQueryItemsDictionaryValueType>
- (id)JSONDataWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingBlock:(id)arg2 error:(id *)arg3;
- (id)JSONStringWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingBlock:(id)arg2 error:(id *)arg3;
- (id)JSONData;
- (id)JSONDataWithOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)JSONDataWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingDelegate:(id)arg2 selector:(SEL)arg3 error:(id *)arg4;
- (id)JSONString;
- (id)JSONStringWithOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)JSONStringWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingDelegate:(id)arg2 selector:(SEL)arg3 error:(id *)arg4;
- (id)stk_transform:(id)arg1;
- (id)stk_concat;
- (id)stk_filter:(id)arg1;
- (id)stk_intersectArray:(id)arg1;
- (id)stk_arrayByRemovingObject:(id)arg1;
- (id)stk_arrayByReplacingObject:(id)arg1 withObject:(id)arg2;
- (id)stk_recurrentlyArraySearch:(id)arg1;
- (id)uads_getItemSafelyAtIndex:(long long)arg1;
- (id)uads_removingFirstElements:(unsigned long long)arg1;
- (id)uads_mapObjectsUsingBlock:(id)arg1;
- (id)uads_filter:(id)arg1;
- (BOOL)uads_allSatisfy:(id)arg1;
- (id)uads_removingFirstWhere:(id)arg1;
- (id)uads_firstWhere:(id)arg1;
- (id)tj_map:(id)arg1;
- (id)toJsonString:(id *)arg1;
- (id)objectAtIndexOrNil:(unsigned long long)arg1;
- (void)meta_removeDuplicates;
- (BOOL)respondsToSelector:(SEL)arg1;
- (id)meta_arrayByRemovingDuplicates;
- (id)adnw_map;
- (id)adnw_reduce;
- (id)adnw_filter;
- (id)adnw_each;
- (id)adnw_joined;
- (id)awsmtl_firstObject;
- (id)awsmtl_arrayByRemovingObject:(id)arg1;
- (id)awsmtl_arrayByRemovingFirstObject;
- (id)awsmtl_arrayByRemovingLastObject;
+ (id)stk_concat:(id)arg1;
+ (id)uads_newWithRepeating:(id)arg1 count:(int)arg2;
@end

// Category AWSMTLPredefinedTransformerAdditions (NSValueTransformer)
@interface NSValueTransformer (AWSMTLPredefinedTransformerAdditions)
+ (void)load;
+ (id)awsmtl_JSONDictionaryTransformerWithModelClass:(Class)arg1;
+ (id)awsmtl_JSONArrayTransformerWithModelClass:(Class)arg1;
+ (id)awsmtl_valueMappingTransformerWithDictionary:(id)arg1;
+ (id)awsmtl_valueMappingTransformerWithDictionary:(id)arg1 defaultValue:(id)arg2 reverseDefaultValue:(id)arg3;
+ (id)awsmtl_NSInputStreamValueTransformerWithData:(id)arg1;
@end

// Category AWS (NSDate)
@interface NSDate (AWS)
- (double)stk_timeIntervalSince1970InMilliseconds;
- (id)uads_timeIntervalSince1970;
- (long long)timeIntervalSinceNowInMicroseconds;
- (id)aws_stringValue:(id)arg1;
+ (id)stk_yearFromDate;
+ (id)stk_timeIntervalFromString;
+ (long long)stk_currentTimeInMilliseconds;
+ (unsigned long long)stk_currentTimeInSeconds;
+ (unsigned long long)stk_currentTimeInHour;
+ (unsigned long long)stk_currentTimeInDay;
+ (unsigned long long)stk_monotonicTimeInSeconds;
+ (double)uads_currentTimestampSince1970;
+ (id)tj_currentTimestampString;
+ (id)aws_clockSkewFixedDate;
+ (id)aws_dateFromString:(id)arg1;
+ (id)aws_dateFromString:(id)arg1 format:(id)arg2;
+ (id)aws_RFC822Date1Formatter;
+ (id)aws_ISO8601Date1Formatter;
+ (id)aws_ISO8601Date2Formatter;
+ (id)aws_ISO8601Date3Formatter;
+ (id)aws_ShortDateFormat1Formatter;
+ (id)aws_ShortDateFormat2Formatter;
+ (void)aws_setRuntimeClockSkew:(double)arg1;
+ (double)aws_getRuntimeClockSkew;
@end

// Category AWS (NSDictionary)
@interface NSDictionary (AWS)
- (id)JSONDataWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingBlock:(id)arg2 error:(id *)arg3;
- (id)JSONStringWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingBlock:(id)arg2 error:(id *)arg3;
- (id)JSONData;
- (id)JSONDataWithOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)JSONDataWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingDelegate:(id)arg2 selector:(SEL)arg3 error:(id *)arg4;
- (id)JSONString;
- (id)JSONStringWithOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)JSONStringWithOptions:(unsigned long long)arg1 serializeUnsupportedClassesUsingDelegate:(id)arg2 selector:(SEL)arg3 error:(id *)arg4;
- (id)fcm_string;
- (BOOL)fcm_hasNonStringKeysOrValues;
- (id)fcm_trimNonStringValues;
- (id)apm_queryString;
- (id)stk_recurrentlyDictionarySearch:(id)arg1;
- (id)uads_newdictionaryByMergingWith:(id)arg1;
- (id)uads_flatUsingSeparator:(id)arg1 includeTopLevelKeys:(id)arg2 andReduceKeys:(id)arg3 andSkipKeys:(id)arg4;
- (BOOL)shouldIncludeKey:(id)arg1 keysToInclude:(id)arg2 andKeysToSkip:(id)arg3;
- (void)flatUsingSeparator:(id)arg1 andParentName:(id)arg2 outPutDictionary:(id)arg3 andReduceKeys:(id)arg4 andSkipKeys:(id)arg5;
- (id)uads_jsonEncodedString;
- (id)uads_jsonData;
- (id)uads_queryString;
- (BOOL)uads_isEmpty;
- (id)uads_filter:(id)arg1;
- (id)uads_mapKeys:(id)arg1;
- (id)uads_mapValues:(id)arg1;
- (id)tj_urlQueryString;
- (id)toString;
- (id)meta_copyWithBracketSuffixedKeysForArrayValues;
- (id)meta_sortedDictionary;
- (id)meta_sortedDictionaryUsingFunction:(void * *)arg1 context:(void *)arg2;
- (id)meta_sortedDictionaryUsingSelector:(SEL)arg1;
- (id)meta_sortedDictionaryUsingComparator:(id)arg1;
- (id)meta_sortedDictionaryWithOptions:(unsigned long long)arg1 usingComparator:(id)arg2;
- (id)meta_sortedDictionaryWithAutoSortingComparator:(id)arg1;
- (BOOL)meta_replaceObject:(id)arg1 withObject:(id)arg2 includingArrayItems:(BOOL)arg3;
- (BOOL)respondsToSelector:(SEL)arg1;
- (id)meta_dictionaryByReplacingObject:(id)arg1 withObject:(id)arg2 includingArrayItems:(BOOL)arg3;
- (id)adnw_objectForKeyOrNil:(id)arg1;
- (id)adnw_objectForKey:(id)arg1 orDefault:(id)arg2;
- (id)objectForKey:(id)arg1 ofClass:(Class)arg2 orDefault:(id)arg3;
- (id)adnw_stringForKeyOrNil:(id)arg1;
- (id)adnw_stringForKey:(id)arg1 orDefault:(id)arg2;
- (id)adnw_urlForKeyOrNil:(id)arg1;
- (id)adnw_numberForKeyOrNil:(id)arg1;
- (id)adnw_numberForKey:(id)arg1 orDefault:(id)arg2;
- (long long)adnw_integerForKey:(id)arg1 orDefault:(long long)arg2;
- (unsigned long long)adnw_unsignedIntegerForKey:(id)arg1 orDefault:(unsigned long long)arg2;
- (double)adnw_doubleForKey:(id)arg1 orDefault:(double)arg2;
- (double)adnw_cgfloatForKey:(id)arg1 orDefault:(double)arg2;
- (BOOL)adnw_boolForKey:(id)arg1 orDefault:(BOOL)arg2;
- (id)adnw_colorForKey:(id)arg1 orDefault:(id)arg2;
- (id)adnw_colorForKeyOrNil:(id)arg1;
- (id)adnw_dictionaryForKeyOrNil:(id)arg1;
- (id)adnw_dictionaryWithOnlyStringValues;
- (id)adnw_dictionaryForKey:(id)arg1 orDefault:(id)arg2;
- (id)adnw_dictionaryByAddingContentFromDictionary:(id)arg1;
- (id)adnw_arrayForKeyOrNil:(id)arg1;
- (id)adnw_arrayForKey:(id)arg1 orDefault:(id)arg2;
- (id)adnw_objectForKeyOrNil:(id)arg1 ofClass:(Class)arg2;
- (id)attemptRecoveryOfObject:(id)arg1 ofClass:(Class)arg2;
- (id)adnw_map;
- (id)adnw_mapValues;
- (id)adnw_reduce;
- (id)adnw_filter;
- (id)adnw_each;
- (id)adnw_merging;
- (id)awsxml_attributes;
- (id)awsxml_childNodes;
- (id)awsxml_comments;
- (id)awsxml_nodeName;
- (id)awsxml_innerText;
- (id)awsxml_innerXML;
- (id)awsxml_XMLString;
- (id)awsxml_arrayValueForKeyPath:(id)arg1;
- (id)awsxml_stringValueForKeyPath:(id)arg1;
- (id)awsxml_dictionaryValueForKeyPath:(id)arg1;
- (id)awsmtl_dictionaryByAddingEntriesFromDictionary:(id)arg1;
- (id)awsmtl_dictionaryByRemovingEntriesWithKeys:(id)arg1;
- (id)aws_removeNullValues;
- (id)aws_recursivelyRemoveNullEntries:(id)arg1;
- (id)aws_objectForCaseInsensitiveKey:(id)arg1;
+ (id)apm_dictionaryWithHttpArgumentsString:(id)arg1;
+ (id)uads_dictionaryByMerging:(id)arg1 secondary:(id)arg2;
+ (id)uads_getHeadersMap:(id)arg1;
+ (id)uads_getHeadersArray:(id)arg1;
+ (id)uads_getRequestHeaders:(id)arg1;
+ (id)awsxml_dictionaryWithXMLParser:(id)arg1;
+ (id)awsxml_dictionaryWithXMLData:(id)arg1;
+ (id)awsxml_dictionaryWithXMLString:(id)arg1;
+ (id)awsxml_dictionaryWithXMLFile:(id)arg1;
@end

// Category AWS (NSJSONSerialization)
@interface NSJSONSerialization (AWS)
+ (id)IA_JSONObjectWithData:(id)arg1 options:(unsigned long long)arg2 clearNullObjects:(BOOL)arg3 error:(id *)arg4;
+ (id)aws_dataWithJSONObject:(id)arg1 options:(unsigned long long)arg2 error:(id *)arg3;
@end

// Category AWS (NSNumber)
@interface NSNumber (AWS)
- (long long)reportActionValue;
- (id)tj_numberWithDecimalPlaced:(long long)arg1;
- (BOOL)IA_isNumber;
- (BOOL)IA_isBoolean;
- (id)IA_formattedDecimalStringWithRoundingMode:(unsigned long long)arg1 minimumFractionDigits:(unsigned long long)arg2 maximumFractionDigits:(unsigned long long)arg3;
+ (id)aws_numberFromString:(id)arg1;
@end

// Category AWS (NSString)
@interface NSString (AWS) <METAURLQueryItemsDictionaryValueType>
- (id)JSONData;
- (id)JSONDataWithOptions:(unsigned long long)arg1 includeQuotes:(BOOL)arg2 error:(id *)arg3;
- (id)JSONString;
- (id)JSONStringWithOptions:(unsigned long long)arg1 includeQuotes:(BOOL)arg2 error:(id *)arg3;
- (id)objectFromJSONString;
- (id)objectFromJSONStringWithParseOptions:(unsigned long long)arg1;
- (id)objectFromJSONStringWithParseOptions:(unsigned long long)arg1 error:(id *)arg2;
- (id)mutableObjectFromJSONString;
- (id)mutableObjectFromJSONStringWithParseOptions:(unsigned long long)arg1;
- (id)mutableObjectFromJSONStringWithParseOptions:(unsigned long long)arg1 error:(id *)arg2;
- (unsigned long long)apm_UTF32Length;
- (void)apm_getUTF32Bytes:(void *)arg1 maxBytes:(unsigned long long)arg2;
- (id)apm_stringByUnescapingFromURLArgument;
- (id)apm_MD5String;
- (BOOL)isBitEnabledAtIndex:(long long)arg1;
- (id)stk_XORDecrypted;
- (id)stk_SHA1HEXUppercased;
- (id)stk_SHA256HEXUppercased;
- (id)stk_MD5HEXUppercased;
- (id)stk_SHA256;
- (id)stk_HEXDump;
- (long long)bidmachine_placement_format;
- (id)uads_sha256;
- (id)tj_sha256;
- (id)tj_urlQueryString;
- (id)dictionaryFromJSONString;
- (id)MD5String;
- (id)SHA2String;
- (id)compressAndEncryptWithKey:(id)arg1;
- (id)decryptAndDecompressWithKey:(id)arg1;
- (id)IA_stringEncodedForURLHostPathQueryFragment;
- (id)IA_stringEncodedForSingleQuery;
- (id)IA_stringEncodedForMRAIDParam;
- (id)IA_stringByAddingExtraEscapes;
- (BOOL)IA_isNumber;
- (BOOL)IA_isNumberAndIsNonNegative;
- (BOOL)IA_isBoolean;
- (BOOL)IA_isUUID;
- (id)DTX_toNumber;
- (BOOL)DTX_isIntegerPositive;
- (id)meta_encodeForURLQueryItemElement;
- (id)meta_redactWithinMargins:(unsigned long long)arg1;
- (id)meta_dataGivenHexString;
- (unsigned long long)meta_characterCount;
- (BOOL)meta_containsMultiCodepointCharacterSequence;
- (id)meta_substringFromCharacterIndex:(unsigned long long)arg1;
- (id)meta_substringToCharacterIndex:(unsigned long long)arg1;
- (id)meta_substringWithCharacterRange:(_NSRange)arg1;
- (_NSRange)meta_convertRangeToCharacterRange:(_NSRange)arg1;
- (_NSRange)meta_convertCharacterRangeToRange:(_NSRange)arg1;
- (id)componentsSeparatedByRegularExpression:(id)arg1;
- (id)componentsSeparatedByRegularExpression:(id)arg1 matchGroupIndex:(unsigned long long)arg2;
- (id)componentsSeparatedByRegularExpression:(id)arg1 matchGroupIndex:(unsigned long long)arg2 inRange:(_NSRange)arg3;
- (id)componentsSeparatedByRegularExpression:(id)arg1 matchGroupIndex:(unsigned long long)arg2 inRange:(_NSRange)arg3 componentMapper:(id)arg4;
- (id)_sanitizedPath;
- (id)adnw_URLEncodedString;
- (BOOL)adnw_isValidURL;
- (CGSize)adnw_sizeThatFitsWithFont:(id)arg1;
- (id)awsxml_XMLEncodedString;
- (BOOL)aws_isBase64Data;
- (id)aws_stringWithURLEncoding;
- (id)aws_stringWithURLEncodingPath;
- (id)aws_stringWithURLEncodingPathWithoutPriorDecoding;
- (id)aws_decodeURLEncoding;
- (BOOL)aws_isDNSBucketName;
- (BOOL)aws_isVirtualHostedStyleCompliant;
- (long long)aws_regionTypeValue;
- (BOOL)aws_contains:(id)arg1;
+ (id)verifierSha256WithTimestamp:(id)arg1 appId:(id)arg2 secret:(id)arg3 advertisingId:(id)arg4 appendingString:(id)arg5;
+ (id)IA_formattedDurationTimeInterval:(double)arg1;
+ (id)fbad_stringWithContentsOfURL:(id)arg1 encoding:(unsigned long long)arg2 error:(id *)arg3;
+ (id)meta_hexStringWithData:(id)arg1;
+ (id)meta_hexStringWithData:(id)arg1 separator:(char)arg2 bytesPerSeparation:(unsigned long long)arg3 uppercase:(BOOL)arg4;
+ (BOOL)adnw_isStringEmpty:(id)arg1;
+ (BOOL)adnw_isStringNilEmptyOrWhiteSpace:(id)arg1;
+ (id)aws_stringWithHTTPMethod:(long long)arg1;
+ (id)aws_base64md5FromData:(id)arg1;
@end

// Category AWS (NSFileManager)
@interface NSFileManager (AWS)
- (id)stk_containsFile;
- (id)stk_containsDirectory;
- (id)stk_contentOfDirectory;
- (id)stk_removeFile;
- (id)stk_createDirectory;
- (id)stk_setAttribute;
- (id)stk_getAttribute;
- (id)stk_enumerateDirectory;
- (id)stk_copy;
- (BOOL)fb_getSizeOfDirectory:(unsigned long long *)arg1 atURL:(id)arg2 error:(id *)arg3;
- (BOOL)adnw_directorySize:(unsigned long long *)arg1 atURL:(id)arg2 error:(id *)arg3;
- (BOOL)aws_atomicallyCopyItemAtURL:(id)arg1 toURL:(id)arg2 backupItemName:(id)arg3 error:(id *)arg4;
@end

// Category FBAudienceNetworkUtilitySwift (UIViewController)
@interface UIViewController (FBAudienceNetworkUtilitySwift)
- (void)observeScreenOrientationChanges:(id)arg1;
- (void)fb_viewWillTransitionTo:(CGSize)arg1 with:(id)arg2;
+ (void)swizzleOrientationObserver;
@end

// Category FBAdQualityViewabilityMeasurement (UIColor)
@interface UIColor (FBAdQualityViewabilityMeasurement)
- (double)alpha;
+ (id)stk_fromHex;
+ (id)tj_colorFromHexString:(id)arg1;
+ (id)colorWithUInt:(unsigned int)arg1 withAlpha:(float)arg2;
+ (id)colorWithInteger:(unsigned long long)arg1;
+ (id)colorFromHexString:(id)arg1;
@end

// Category FBAdQualityViewabilityMeasurement (UIWindow)
@interface UIWindow (FBAdQualityViewabilityMeasurement)
- (id)apmStack;
- (void)setApmStack:(id)arg1;
- (id)findVisibleViewController;
- (id)findVisibleViewControllerWithCurrent:(id)arg1;
- (id)presentingViewController;
- (id)siblingWindows;
+ (id)tj_currentWindow;
+ (BOOL)tj_isSceneEnabled;
@end

// Category FBAdQualityViewabilityMeasurement (UIView)
@interface UIView (FBAdQualityViewabilityMeasurement) <MTGBDComponentAnimationProtocol, _TtP15QuickLayoutImpl25BodyContainerViewProvider_, _TtP15QuickLayoutImpl18BodyStatusProvider_, FBViewpointTrackableExtended>
- (id)stk_snapshot;
- (void)stk_alignToCenter;
- (void)stk_alignToTop;
- (void)stk_alignToBottom;
- (void)stk_edgesEqual:(id)arg1;
- (void)stk_edgesEqualSafeArea:(id)arg1;
- (void)stk_centerEqual:(id)arg1;
- (void)stk_topEqual:(id)arg1;
- (void)stk_bottomEqual:(id)arg1;
- (void)stk_edgesEqual:(id)arg1 witInset:(UIEdgeInsets)arg2;
- (void)stk_edgesEqualSafeArea:(id)arg1 witInset:(UIEdgeInsets)arg2;
- (BOOL)stk_prepareView:(id)arg1;
- (BOOL)stk_hasHiddenSuperview;
- (BOOL)stk_isHiddenByAnotherView:(double)arg1;
- (BOOL)stk_intersectsParentViewWithPercentage:(double)arg1;
- (BOOL)stk_isExistsInTopViewControllerHierarchy;
- (BOOL)stk_isExistsInViewHierarchy:(id)arg1;
- (id)stk_parentWindow;
- (BOOL)stk_isViewableWindow:(id)arg1;
- (BOOL)stk_intersectsParentWindow;
- (BOOL)stk_isHiddenByAnotherWindow:(double)arg1;
- (double)stk_intersectsParentWindowPercentage;
- (BOOL)stk_intersectsParentWindowWithPercentage:(double)arg1;
- (id)stk_allViewsThatHeigherOnScreen;
- (BOOL)stk_geometryNotNil;
- (BOOL)stk_isVisibleOnScreenWithPercentage:(double)arg1 overlayDetection:(BOOL)arg2 weakDeviceSupportMode:(BOOL)arg3;
- (id)stk_visibilityFailureReasonWithPercentage:(double)arg1 overlayDetection:(BOOL)arg2 weakDeviceSupportMode:(BOOL)arg3;
- (id)stk_build;
- (id)stk_left;
- (id)stk_right;
- (id)stk_top;
- (id)stk_bottom;
- (id)stk_leading;
- (id)stk_trailing;
- (id)stk_width;
- (id)stk_height;
- (id)stk_centerX;
- (id)stk_centerY;
- (id)stk_lastBaseline;
- (id)stk_firstBaseline;
- (id)stk_safeGuide;
- (id)stk_guide;
- (void)addSubview:(id)arg1 withSize:(CGSize)arg2;
- (void)snapSubview:(id)arg1;
- (id)parentViewController;
- (id)firstAvailableViewController;
- (id)traverseResponderChainForFirstViewController;
- (double)left_by_mv;
- (void)setLeft_by_mv:(double)arg1;
- (double)top_by_mv;
- (void)setTop_by_mv:(double)arg1;
- (double)right_by_mv;
- (void)setRight_by_mv:(double)arg1;
- (double)bottom_by_mv;
- (void)setBottom_by_mv:(double)arg1;
- (double)centerX_by_mv;
- (void)setCenterX_by_mv:(double)arg1;
- (double)centerY_by_mv;
- (void)setCenterY_by_mv:(double)arg1;
- (double)width_by_mv;
- (void)setWidth_by_mv:(double)arg1;
- (double)height_by_mv;
- (void)setHeight_by_mv:(double)arg1;
- (CGPoint)origin_by_mv;
- (void)setOrigin_by_mv:(CGPoint)arg1;
- (CGSize)size_by_mv;
- (void)setSize_by_mv:(CGSize)arg1;
- (id)descendantOrSelfWithClass:(Class)arg1;
- (id)subviewWithTag_by_mv:(long long)arg1;
- (id)viewController_by_mv;
- (void)rasterizeSelf_by_mv;
- (void)cornerRadius_by_mv:(double)arg1;
- (id)mtg_addConstraintWithAttr:(long long)arg1 toItem:(id)arg2 attr:(long long)arg3 offset:(double)arg4;
- (id)mtg_addConstraintWithAttr:(long long)arg1 toItem:(id)arg2 attr:(long long)arg3 multiplier:(double)arg4 offset:(double)arg5;
- (id)mtg_addConstraintsWithTop:(id)arg1 left:(id)arg2 bottom:(id)arg3 right:(id)arg4 width:(id)arg5 height:(id)arg6 sizePriority:(BOOL)arg7;
- (id)mtg_addConstraintsWithTop:(id)arg1 left:(id)arg2 bottom:(id)arg3 right:(id)arg4 width:(id)arg5 height:(id)arg6;
- (id)mtg_addCenterXConstraints;
- (id)mtg_addCenterXConstraintsWithOffset:(double)arg1;
- (id)mtg_addCenterYConstraints;
- (id)mtg_addCenterYConstraintsWithOffset:(double)arg1;
- (id)mtg_addCenterConstraints;
- (void)mtg_addConstraints:(id)arg1;
- (void)mtg_removeConstraints:(id)arg1;
- (void)mtg_remakeConstraints:(id)arg1;
- (id)mtg_addedConstraints;
- (BOOL)mtg_isValidVFLString:(id)arg1;
- (void)setAddedConstraints:(id)arg1;
- (id)addedConstraints;
- (void)sameConstriantsWithSuperView;
- (void)setMv_isShowMTGLoadingView:(id)arg1;
- (id)mv_isShowMTGLoadingView;
- (BOOL)mv_isVisibleInScreen;
- (id)mv_parentWindow;
- (BOOL)mv_intersectsParentWindow;
- (BOOL)mv_intersectsParentWindowWithPercent:(double)arg1;
- (BOOL)hasHiddenAncestor;
- (id)mv_viewController;
- (void)MTGImpressionWithBlock:(id)arg1;
- (void)MTGImpressionWithBlock:(id)arg1 obj:(id)arg2;
- (void)MTGImpressionWithDisplayPercentage:(id)arg1 displaySeconds:(id)arg2 block:(id)arg3;
- (void)MTGStopImpression;
- (void)MTGStopImpressionTimerWithDisplayTime;
- (BOOL)mv_checkViewAlphaWithPercent:(double)arg1;
- (BOOL)mv_checkAncestorAlphaWithPercent:(double)arg1;
- (void)setBind_text:(id)arg1;
- (void)setBind_img:(id)arg1;
- (void)mtg_binding;
- (void)mtg_bindLeft:(id)arg1 value:(id)arg2;
- (void)mtg_bindText:(id)arg1;
- (void)mtg_bindImg:(id)arg1;
- (void)renderBDAnimation;
- (void)mtg_startAnimationWithType:(id)arg1 config:(id)arg2;
- (void)mtg_animationToBase64String:(id)arg1;
- (void)mtg_setSelected:(BOOL)arg1;
- (void)mtg_setHighlighted:(BOOL)arg1;
- (void)setMtg_observingStoreage:(id)arg1;
- (id)mtg_observingStoreage;
- (void)setMtg_viewModel:(id)arg1;
- (id)mtg_viewModel;
- (void)setObsMTGData:(id)arg1;
- (void)mtg_addObserving:(id)arg1;
- (void)mtg_observingWithObject:(id)arg1 keyName:(id)arg2;
- (void)mtg_bindCustomScheme:(id)arg1 value:(id)arg2;
- (void)mtg_observingWithViewModel:(id)arg1;
- (void)setMtg_bindingResults:(id)arg1;
- (id)mtg_bindingResults;
- (void)setMtg_var:(id)arg1;
- (id)mtg_var;
- (void)setMtg_bindingStoreage:(id)arg1;
- (id)mtg_bindingStoreage;
- (void)setBindMTGVar:(id)arg1;
- (void)setBindMTGProperty:(id)arg1;
- (void)setBindMTGData:(id)arg1;
- (void)mtg_addBinding:(id)arg1;
- (id)mtg_getBindingResultWithKeyName:(id)arg1;
- (void)mtg_bindingWithObject:(id)arg1 keyName:(id)arg2;
- (void)mtg_bindingWithViewModel:(id)arg1;
- (void)mtg_bindScheme:(id)arg1 value:(id)arg2;
- (void)mtg_bindOtherScheme:(id)arg1 value:(id)arg2;
- (void)mtg_bindText:(id)arg1;
- (void)mtg_bindI18nText:(id)arg1;
- (void)mtg_setTextValue:(id)arg1;
- (void)mtg_bindImg:(id)arg1;
- (void)mtg_bindVideo:(id)arg1;
- (void)mtg_bindBase64Img:(id)arg1;
- (void)mtg_bindLocalImg:(id)arg1;
- (void)mtg_bindListDataSource:(id)arg1;
- (void)mtg_setImgValue:(id)arg1;
- (void)mtg_setSelectedImg:(id)arg1;
- (void)mtg_bindTextColor:(id)arg1;
- (void)mtg_setColorValue:(id)arg1;
- (void)mtg_bindSelectedTextColor:(id)arg1;
- (void)mtg_bindSelectedImg:(id)arg1;
- (void)mtg_bindColorImage:(id)arg1;
- (id)colorFromHexString:(id)arg1;
- (id)mtg_findContainer:(Class)arg1;
- (void)mtg_setOffsetWithLeftTop:(double)arg1 rightTop:(double)arg2 rightBottom:(double)arg3 leftBottom:(double)arg4;
- (void)setMtgBindActionArray:(id)arg1;
- (id)mtgBindActionArray;
- (void)setMtgBindAction:(id)arg1;
- (id)mtgBindAction;
- (id)mtg_innerTapGestureRecognizer;
- (void)setMtg_innerTapGestureRecognizer:(id)arg1;
- (void)mtg_setImageWithURL:(id)arg1 placeholderImage:(id)arg2 completed:(id)arg3;
- (void)mtg_setNonGifImageWithURL:(id)arg1 placeholderImage:(id)arg2 completed:(id)arg3;
- (id)mtg_imageView;
- (void)mtg_setGifImageWithURL:(id)arg1 placeholderImage:(id)arg2 completed:(id)arg3;
- (id)mtg_webView;
- (id)findViewController;
- (id)findFirstViewController;
- (id)parentViewController;
- (void)addSubviewAndAdjust:(id)arg1;
- (id)findLastViewController;
- (void)addMiddleBottomSubView:(id)arg1;
- (BOOL)isViewVisible;
- (BOOL)isViewIsKeyWindow;
- (BOOL)areAllSuperviewsVisible;
- (BOOL)isViewIntersectingWithSuperviewBounds;
- (BOOL)isControllerTopMostWithFullScreenModal;
- (BOOL)IA_isVisibleOnScreen;
- (double)IA_visiblePercentageOnScreen;
- (void)IA_setConstraintsFromSelfToView:(id)arg1;
- (id)IA_takeScreenshot;
- (BOOL)adnw_isRegularSizeClass;
- (void)setNativeAdViewTag:(unsigned long long)arg1;
- (unsigned long long)nativeAdViewTag;
- (id)an_topSafeAnchor;
- (id)an_leadingSafeAnchor;
- (id)an_bottomSafeAnchor;
- (id)an_trailingSafeAnchor;
- (BOOL)fb_isTap:(CGPoint)arg1 inBoundsByMarginPercentage:(long long)arg2;
- (id)initWith__declarativeAwareWithFrame:(CGRect)arg1;
- (void)__declarativeAwareLayoutSubviews;
- (void)__declarativeAwareWillMoveToWindow:(id)arg1;
- (CGSize)__declarativeAwareSizeThatFits:(CGSize)arg1;
- (char)__declarativeAwareQuick_flexibilityFor:(char)arg1;
- (id)bodyContainerView;
- (BOOL)isBodyEnabled;
- (char)quick_viewType;
- (char)quick_flexibilityFor:(char)arg1;
- (void)startTrackingWithAction:(id)arg1;
- (void)startTrackingWithActions:(id)arg1;
- (void)startTrackingWithActionName:(id)arg1 modelKey:(id)arg2 actionBlock:(id)arg3;
- (void)startTrackingWithActionName:(id)arg1 modelKey:(id)arg2 actionConfig:(id)arg3 actionBlock:(id)arg4;
- (void)stopTrackingWithActions:(id)arg1;
- (void)stopTrackingWithAction:(id)arg1;
- (void)stopTrackingViewpoint;
- (CGRect)vp_visibleRectRelativeToWindow;
- (CGPoint)vp_topLeftRelativeToWindow;
- (CGPoint)vp_bottomRightRelativeToWindow;
- (double)vp_visibleAreaInViewport:(CGRect)arg1;
- (double)vp_totalArea;
- (long long)vp_level;
- (BOOL)vp_shouldTrack;
- (unsigned long long)vp_boundsCalculationFix;
- (BOOL)vp_shouldOccludeTrackablesBelow;
- (id)vp_parentTrackable;
- (id)vp_childTrackables;
- (void)setVp_level:(long long)arg1;
- (void)setVp_shouldOccludeTrackablesBelow:(BOOL)arg1;
- (BOOL)getVp_shouldOccludeTrackablesBelow;
- (id)vp_asOverlay;
- (void)setVp_boundsCalculationFix:(unsigned long long)arg1;
- (id)vp_occlusiondetection_parent;
- (id)vp_occlusiondetection_children;
- (BOOL)vp_occlusiondetection_isOpaque;
- (CGRect)screenRect;
- (CGRect)clippedScreenRect;
- (double)displayedAlpha;
- (BOOL)isWindow;
- (BOOL)visible;
- (BOOL)blocking;
+ (id)imageFromBase64String:(id)arg1;
@end

// Category FBAdFunctional (NSHashTable)
@interface NSHashTable (FBAdFunctional)
- (id)adnw_map;
- (id)adnw_reduce;
- (id)adnw_filter;
- (id)adnw_each;
@end

// Category FBAdNetworkingCancellable (NSURLSessionDataTask)
@interface NSURLSessionDataTask (FBAdNetworkingCancellable) <FBAdNetworkingCancellable>
- (BOOL)adnw_isRunning;
- (void)adnw_cancel;
@end

// Category FBAdNetworkingService (NSURLResponse)
@interface NSURLResponse (FBAdNetworkingService)
- (id)serializeToControllerCallback;
- (id)adnw_httpResponse;
@end

// Category FBAdUtility (NSMutableDictionary)
@interface NSMutableDictionary (FBAdUtility)
- (id)uads_removeObjectForKeyAndReturn:(id)arg1;
- (void)uads_setValueIfNotNil:(id)arg1 forKey:(id)arg2;
- (void)setValueIfValid:(id)arg1 forKey:(id)arg2 withDefault:(id)arg3;
- (void)setIntIfValid:(id)arg1 forKey:(id)arg2 withDefault:(int)arg3;
- (void)setValueIfValid:(id)arg1 forKey:(id)arg2;
- (void)setValueIfNotNil:(id)arg1 forKeyIfNotNil:(id)arg2;
- (void)setValueIfNotEmpty:(id)arg1 forKey:(id)arg2;
- (void)IA_removeNullsRecursively;
- (void)adnw_setNonNilObject:(id)arg1 forKey:(id)arg2;
- (void)adnw_setNullStringIfNilObject:(id)arg1 forKey:(id)arg2;
- (void)adnw_setNullStringIfNullCharPointer:(char *)arg1 forKey:(id)arg2;
- (void)adnw_setObjectIfNotExists:(id)arg1 forKey:(id)arg2;
- (void)adnw_setNSTimeInterval:(double)arg1 forKey:(id)arg2;
- (void)adnw_setFloat:(float)arg1 forKey:(id)arg2;
- (void)adnw_deepReplaceValuesWithDictionary:(id)arg1;
- (void)setNonNilObject:(id)arg1 forKey:(id)arg2;
- (void)setNullStringIfNilObject:(id)arg1 forKey:(id)arg2;
- (void)setNullStringIfNullCharPointer:(char *)arg1 forKey:(id)arg2;
- (void)setObjectIfNotExists:(id)arg1 forKey:(id)arg2;
- (void)setNSTimeInterval:(double)arg1 forKey:(id)arg2;
- (void)setFloat:(float)arg1 forKey:(id)arg2;
@end

// Category FBAdUtils (NSMutableArray)
@interface NSMutableArray (FBAdUtils)
- (void)addFriendlyObstructionWithView:(id)arg1 type:(unsigned long long)arg2;
- (void)stk_addObject:(id)arg1;
- (void)DTX_safelyRemoveObjectsInRangeAtLocation:(long long)arg1 length:(long long)arg2;
- (void)IA_removeNullsRecursively;
- (void)adnw_safeAddObject:(id)arg1;
- (void)adnw_safeAddObjectsFromArray:(id)arg1;
- (void)adnw_deepReplaceValuesWithDictionary:(id)arg1;
@end

// Category FBAdUtils (NSNumberFormatter)
@interface NSNumberFormatter (FBAdUtils)
- (id)adnw_safeNumberFromString:(id)arg1;
+ (id)adnw_defaultFormatter;
@end

// Category FBAdUtils (NSThread)
@interface NSThread (FBAdUtils)
- (id)fb_threadIdentifier;
+ (void)IA_ensureIsMainQueueDispatchToAsync:(id)arg1;
@end

// Category FBAdUtils (NSURL)
@interface NSURL (FBAdUtils)
- (BOOL)stk_isLocalUrl;
- (BOOL)stk_isRemoteUrl;
- (BOOL)stk_isITMS;
- (BOOL)stk_isDPLK;
- (BOOL)stk_canOpen;
- (id)stk_storeId;
- (id)IA_queryAsDictionary;
- (id)IA_queryParameterForKey:(id)arg1;
- (id)IA_queryParametersForKey:(id)arg1;
- (BOOL)IA_isEquivalent:(id)arg1;
- (BOOL)IA_isStore;
- (id)IA_storeID;
- (BOOL)IA_isStoreStory;
- (BOOL)IA_isWeb;
- (BOOL)IA_isMapCoordinates;
- (BOOL)IA_isExternalApp;
- (BOOL)IA_isInternal;
- (BOOL)IA_isSystemDefaultByScheme;
- (BOOL)IA_isSystemDefaultByQueryParam;
- (BOOL)IA_isSmartlink;
- (BOOL)FMP_isSecure;
- (id)DTX_mimeType;
- (BOOL)meta_hasSubdomainHost:(id)arg1 options:(long long)arg2;
- (BOOL)meta_hasRootDomainHost:(id)arg1 options:(long long)arg2;
- (id)meta_queryItemsDictionaryForValueAccessing;
- (id)ig_queryItemsDictionaryWithoutPlusses;
- (id)ig_queryItemsDictionaryWithPlussesAndTrueInsteadOfNull;
- (id)meta_queryItems;
- (id)meta_path;
- (BOOL)meta_isDecomposable;
- (id)meta_composition;
- (id)meta_URLByReplacingHost:(id)arg1;
- (id)meta_URLByRemovingComponents:(long long)arg1;
- (id)meta_queryItemsPercentEncoded;
- (id)meta_queryItemsDictionaryWithOptions:(long long)arg1;
- (id)meta_firstValueForQueryItemWithName:(id)arg1;
- (id)meta_URLByReplacingScheme:(id)arg1;
- (id)meta_URLByAppendingQueryItems:(id)arg1;
- (id)meta_URLByAppendingQueryItemsDictionary:(id)arg1 sortComparator:(id)arg2;
- (id)meta_URLByAppendingQueryItemsDictionary:(id)arg1;
- (id)meta_URLByRemovingQueryItemWithName:(id)arg1;
- (id)meta_URLByRemovingQueryItemsWithNames:(id)arg1;
- (id)meta_URLByMergingQueryItemsDictionary:(id)arg1 behavior:(long long)arg2 sortComparator:(id)arg3;
- (id)meta_URLByMergingQueryItemsDictionary:(id)arg1 behavior:(long long)arg2;
- (id)meta_URLByAppendingFragment:(id)arg1;
- (id)_meta_URLByAppendingEncodedQueryItems:(id)arg1;
- (id)parseQueryString;
+ (id)stk_url:(id)arg1;
+ (BOOL)meta_doesSubdomainHost:(id)arg1 belongToRootHost:(id)arg2 options:(long long)arg3;
+ (id)meta_URLWithScheme:(id)arg1 host:(id)arg2 path:(id)arg3 percentEncodedQueryItems:(id)arg4;
+ (id)meta_URLWithScheme:(id)arg1 host:(id)arg2 path:(id)arg3 queryItems:(id)arg4;
+ (id)meta_URLWithScheme:(id)arg1 host:(id)arg2 path:(id)arg3 queryItemsDictionary:(id)arg4 sortComparator:(id)arg5;
+ (id)meta_URLWithScheme:(id)arg1 host:(id)arg2 path:(id)arg3 queryItemsDictionary:(id)arg4;
+ (id)parseQuery:(id)arg1;
@end

// Category FBViewpointManager (UICollectionReusableView)
@interface UICollectionReusableView (FBViewpointManager)
- (void)fbvm_prepareForReuse;
@end

// Category FBViewpointManager (UITableViewCell)
@interface UITableViewCell (FBViewpointManager)
- (id)bodyContainerView;
- (void)fbvm_prepareForReuse;
@end

// Category QuicklyCore (UILabel)
@interface UILabel (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UITextField)
@interface UITextField (QuicklyCore) <CCUITextInput>
- (id)ccui_text;
- (void)ccui_setText:(id)arg1;
- (id)ccui_placeholder;
- (void)ccui_setPlaceholder:(id)arg1;
- (id)ccui_textColor;
- (void)ccui_setTextColor:(id)arg1;
- (id)ccui_font;
- (void)ccui_setFont:(id)arg1;
- (long long)ccui_alignment;
- (void)ccui_setTextHorizontalAlignment:(long long)arg1;
- (id)ccui_placeholderTextColor;
- (void)ccui_setPlaceholderTextColor:(id)arg1;
- (id)ccui_placeholderFont;
- (void)ccui_setPlaceholderFont:(id)arg1;
- (BOOL)ccui_secureTextEntry;
- (void)ccui_setSecureTextEntry:(BOOL)arg1;
- (void)ccui_setDelegate:(id)arg1;
- (char)quick_viewType;
@end

// Category QuicklyCore (UISearchBar)
@interface UISearchBar (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UISlider)
@interface UISlider (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UIProgressView)
@interface UIProgressView (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UISearchTextField)
@interface UISearchTextField (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UITextView)
@interface UITextView (QuicklyCore) <CCUITextInput>
- (id)ccui_text;
- (void)ccui_setText:(id)arg1;
- (id)ccui_placeholder;
- (void)ccui_setPlaceholder:(id)arg1;
- (id)ccui_textColor;
- (void)ccui_setTextColor:(id)arg1;
- (id)ccui_font;
- (void)ccui_setFont:(id)arg1;
- (long long)ccui_alignment;
- (void)ccui_setTextHorizontalAlignment:(long long)arg1;
- (id)ccui_placeholderTextColor;
- (void)ccui_setPlaceholderTextColor:(id)arg1;
- (id)ccui_placeholderFont;
- (void)ccui_setPlaceholderFont:(id)arg1;
- (BOOL)ccui_secureTextEntry;
- (void)ccui_setSecureTextEntry:(BOOL)arg1;
- (void)ccui_setDelegate:(id)arg1;
- (char)quick_viewType;
@end

// Category QuicklyCore (UITableView)
@interface UITableView (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UIScrollView)
@interface UIScrollView (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UIImageView)
@interface UIImageView (QuicklyCore)
- (id)stkFastImageCache;
- (id)stkPlaceholderFastImageCache;
- (void)mtg_setImageWithURL:(id)arg1 placeholderImage:(id)arg2;
- (void)mtg_internalSetImageWithURL:(id)arg1 placeholderImage:(id)arg2 options:(unsigned long long)arg3;
- (void)mtg_setImage:(id)arg1 imageData:(id)arg2;
- (void)fbad_setIcon:(id)arg1 completion:(id)arg2;
- (BOOL)fbad_containsImage:(id)arg1;
- (char)quick_viewType;
+ (id)stk_fastImageQueue;
+ (id)stkFastImageCache;
+ (id)stkFastBitmap;
+ (id)stkPlaceholderFastImageCache;
@end

// Category QuicklyCore (UIActivityIndicatorView)
@interface UIActivityIndicatorView (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UIStepper)
@interface UIStepper (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UIPageControl)
@interface UIPageControl (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuicklyCore (UISwitch)
@interface UISwitch (QuicklyCore)
- (char)quick_viewType;
@end

// Category QuickLayoutImpl (UICollectionViewCell)
@interface UICollectionViewCell (QuickLayoutImpl)
- (id)bodyContainerView;
@end

// Category METAURL (NSURLComponents)
@interface NSURLComponents (METAURL) <METAURLComposition>
- (id)meta_queryItems;
- (id)ig_queryItemsDictionaryWithoutPlusses;
- (id)ig_queryItemsDictionaryWithPlussesAndTrueInsteadOfNull;
- (id)meta_URL;
- (void)setMeta_percentEncodedPath:(id)arg1;
- (id)meta_percentEncodedPath;
- (id)meta_pathQueryFragmentString;
- (void)setMeta_pathQueryFragmentString:(id)arg1;
- (id)meta_queryItemsDictionary;
- (void)setMeta_queryItemsDictionary:(id)arg1;
- (id)meta_percentEncodedQueryItemsDictionary;
- (void)setMeta_percentEncodedQueryItemsDictionary:(id)arg1;
- (id)meta_queryItemsDictionaryWithOptions:(long long)arg1;
- (id)meta_firstValueForQueryItemWithName:(id)arg1;
- (void)_meta_setQueryItemsDictionary:(id)arg1 percentEncoded:(BOOL)arg2;
+ (id)meta_encodeQueryItemElement:(id)arg1;
@end

// Category METAURLQueryItemsDictionaryValueType (NSNull)
@interface NSNull (METAURLQueryItemsDictionaryValueType) <METAURLQueryItemsDictionaryValueType>
@end

// Category METAURL (NSURLQueryItem)
@interface NSURLQueryItem (METAURL)
- (id)encode;
- (id)decode;
+ (id)meta_queryItemWithName:(id)arg1 value:(id)arg2 options:(long long)arg3;
+ (id)meta_percentEncodedQueryItemWithName:(id)arg1 value:(id)arg2;
+ (id)meta_nonnullPercentEncodedQueryItemWithName:(id)arg1 value:(id)arg2;
+ (id)meta_encodeQueryItems:(id)arg1;
+ (id)meta_decodeQueryItems:(id)arg1;
+ (id)meta_queryItemsFromDictionary:(id)arg1 percentEncode:(BOOL)arg2 sortComparator:(id)arg3;
+ (id)meta_queryItemsFromDictionary:(id)arg1 percentEncode:(BOOL)arg2;
+ (id)meta_dictionaryFromQueryItems:(id)arg1 options:(long long)arg2;
+ (id)meta_queryItemsFromString:(id)arg1 percentEncoded:(BOOL)arg2;
+ (id)meta_queryStringFromQueryItems:(id)arg1 allowedCharacters:(id)arg2;
+ (id)meta_queryStringFromQueryItemsDictionary:(id)arg1 allowedCharacters:(id)arg2;
+ (id)meta_queryStringFromQueryItemsDictionary:(id)arg1 allowedCharacters:(id)arg2 sortComparator:(id)arg3;
@end

// Category METAString_URLEncoding (NSCharacterSet)
@interface NSCharacterSet (METAString_URLEncoding)
+ (id)meta_URLQueryItemElementAllowedCharacterSet;
+ (id)meta_URLQueryItemElementStrictAllowedCharacterSet;
+ (id)meta_URLPathAllowedCharacterSet;
@end

// Category METAUIGraphics (UIGraphicsImageRendererFormat)
@interface UIGraphicsImageRendererFormat (METAUIGraphics)
+ (id)meta_basicFormat;
+ (id)meta_basicFormatThatIsOpaque:(BOOL)arg1 scale:(double)arg2;
+ (id)meta_formatForTraitCollection:(id)arg1 opaque:(BOOL)arg2;
+ (id)meta_formatForImage:(id)arg1 options:(long long)arg2;
@end

// Category METAUIGraphics (UIGraphicsImageRenderer)
@interface UIGraphicsImageRenderer (METAUIGraphics)
+ (id)meta_renderWithSize:(CGSize)arg1 format:(id)arg2 actions:(id)arg3;
@end

// Category METAUIGraphics (UIImage)
@interface UIImage (METAUIGraphics)
- (CGSize)meta_pixelSize;
- (BOOL)meta_isOpaque:(long long)arg1;
+ (id)imageRef;
+ (id)stkBitmap;
+ (id)MTGAF_sMTGAFeImageWithData:(id)arg1;
+ (id)iIconBase64String;
+ (id)iIcon;
+ (id)dtLogoBase64String;
+ (id)dtLogo;
+ (id)fmpWhiteHand;
+ (id)fmpClose;
+ (id)browserBack;
+ (id)browserDismiss;
+ (id)browserForward;
+ (id)play;
+ (id)closeBase64String;
+ (id)close;
+ (id)muteBase64String;
+ (id)mute;
+ (id)muteSelectedBase64String;
+ (id)muteSelected;
@end

// Category Patch (SKStoreProductViewController)
@interface SKStoreProductViewController (Patch)
- (void)adnw_sceneDisconnected:(id)arg1;
- (void)adnw_appWillTerminate;
@end

// Category FBCURL (NSURLRequest)
@interface NSURLRequest (FBCURL)
- (id)getISuniqueIdentifier;
- (id)fb_CURLCommand;
+ (id)tj_requestWithURL:(id)arg1 cachePolicy:(unsigned long long)arg2 timeoutInterval:(double)arg3;
+ (id)requestWithUrlString:(id)arg1 ISuniqueIdentifier:(id)arg2;
+ (id)requestWithUrlString:(id)arg1 ISuniqueIdentifier:(id)arg2 method:(id)arg3 headers:(id)arg4 data:(id)arg5 cache:(BOOL)arg6 timeout:(double)arg7;
@end

// Category FBAd (UIScreen)
@interface UIScreen (FBAd)
- (BOOL)adnw_isRegularSizeClass;
@end

// Category FBAd (WKUserContentController)
@interface WKUserContentController (FBAd)
- (void)adnw_safeAddScriptMessageHandler:(id)arg1 name:(id)arg2;
- (void)adnw_injectJavaScript:(id)arg1 injectionTime:(long long)arg2 forMainFrameOnly:(BOOL)arg3;
@end

// Category IAUtils (UIViewController)
@interface UIViewController (IAUtils)
- (id)IA_topMostController;
+ (id)IA_topMostController;
+ (id)topMostControllerFromController:(id)arg1;
@end

// Category IAUtils (UIApplication)
@interface UIApplication (IAUtils)
- (id)stk_keyWindow;
- (id)stk_windows;
- (unsigned long long)DTX_currentSupportedOrientationsForWindow:(id)arg1;
@end

// Category ISMeasurement (NSMeasurement)
@interface NSMeasurement (ISMeasurement)
- (id)millisecondsValue;
- (id)secondsValue;
@end

// Category ISTimeUnit (NSUnitDuration)
@interface NSUnitDuration (ISTimeUnit)
+ (id)ms;
@end

// Category mtgAdditions (NSURLSessionTaskMetrics)
@interface NSURLSessionTaskMetrics (mtgAdditions)
- (BOOL)dnsResult;
- (void)setDnsResult:(BOOL)arg1;
- (id)mtg_detailedDescription;
- (id)mtg_dictionaryValue;
@end

// Category mtgAdditions (NSURLSessionTaskTransactionMetrics)
@interface NSURLSessionTaskTransactionMetrics (mtgAdditions)
- (BOOL)dnsResult;
- (void)setDnsResult:(BOOL)arg1;
- (id)mtg_dictionaryValue;
- (id)mtg_dictionaryDescription;
- (id)_mtg_dictionaryValue:(BOOL)arg1;
- (id)mtg_medadata;
- (id)_mtg_metadata:(BOOL)arg1;
- (id)mtg_resourceFetchTypeDebugString;
- (id)mtg_timingDescription;
- (id)mtg_earliestDate;
- (id)mtg_latestDate;
- (double)mtg_knownDuration;
- (id)mtg_transportConnectionStartDate;
- (id)mtg_transportConnectionEndDate;
- (id)mtg_domainLookupDuration;
- (id)mtg_connectDuration;
- (id)mtg_transportConnectionDuration;
- (id)mtg_secureConnectionDuration;
- (id)mtg_requestSendDuration;
- (id)mtg_serverTimeDuration;
- (id)mtg_responseReceiveDuration;
- (id)mtg_totalDuration;
- (id)mtg_secureConnectionDurationExt;
@end

// Category MTGWebCache (UIButton)
@interface UIButton (MTGWebCache)
- (void)mtg_setImageWithURL:(id)arg1 forState:(unsigned long long)arg2;
- (void)mtg_setImageWithURL:(id)arg1 forState:(unsigned long long)arg2 placeholderImage:(id)arg3;
- (void)mtg_internalSetImageWithURL:(id)arg1 forState:(unsigned long long)arg2 placeholderImage:(id)arg3 options:(unsigned long long)arg4;
- (void)mtg_setImage:(id)arg1 imageData:(id)arg2 forState:(unsigned long long)arg3;
@end

// Category MTGCampaign (SKOverlay)
@interface SKOverlay (MTGCampaign)
- (void)setMtgCampaignExp:(id)arg1;
- (id)mtgCampaignExp;
@end

// Category MTGAddition (NSURLSessionTask)
@interface NSURLSessionTask (MTGAddition)
- (void)setTaskMetrics:(id)arg1;
- (id)taskMetrics;
- (BOOL)dnsResult;
- (void)setDnsResult:(BOOL)arg1;
@end

// Category MTGMarqueeLabelHelpers (CAMediaTimingFunction)
@interface CAMediaTimingFunction (MTGMarqueeLabelHelpers)
- (double)durationPercentageForPositionPercentage:(double)arg1 withDuration:(double)arg2;
- (double)solveTForY:(double)arg1 withEpsilon:(double)arg2 controlPoints:(id)arg3;
- (double)YforCurveAt:(double)arg1 withControlPoints:(id)arg2;
- (double)XforCurveAt:(double)arg1 withControlPoints:(id)arg2;
- (double)derivativeYValueForCurveAt:(double)arg1 withControlPoints:(id)arg2;
- (id)controlPoints;
@end

// Category TJLanguage (NSLocale)
@interface NSLocale (TJLanguage)
- (id)uads_Dictionary;
+ (id)tj_language;
@end

// Category Tapjoy (NSBundle)
@interface NSBundle (Tapjoy) <UADSPlistReader>
- (id)uads_getStringValueForKey:(id)arg1;
- (id)tj_compileSDKVersion;
+ (id)uads_getFromMainBundleValueForKey:(id)arg1;
+ (id)uads_getBuiltSDKVersion;
@end

// Category TJStubMethods_iOS15_7 (SKStoreProductViewController)
@interface SKStoreProductViewController (TJStubMethods_iOS15_7)
+ (void)load;
+ (void)tj_stubMethod:(id)arg1 argTypes:(char *)arg2;
@end

// Category Category (NSInvocation)
@interface NSInvocation (Category)
+ (void)uads_invokeUsingMethod:(id)arg1 classType:(Class)arg2 target:(id)arg3 args:(id)arg4;
+ (id)uads_invokeWithReturnedUsingMethod:(id)arg1 classType:(Class)arg2 target:(id)arg3 args:(id)arg4;
+ (id)uads_invokeWithReturnedBoxingPrimitivesAsNumberUsingMethod:(id)arg1 classType:(Class)arg2 target:(id)arg3 args:(id)arg4;
+ (id)uads_newUsingMethod:(id)arg1 classType:(Class)arg2 target:(id)arg3 args:(id)arg4;
@end

// Category Dictionary (SKOverlayAppConfiguration)
@interface SKOverlayAppConfiguration (Dictionary)
+ (id)uads_overlayAppConfigurationFrom:(id)arg1;
@end

// Category Dictionary (SKPayment)
@interface SKPayment (Dictionary)
- (id)uads_Dictionary;
@end

// Category Dictionary (SKPaymentTransaction)
@interface SKPaymentTransaction (Dictionary)
- (id)uads_Dictionary;
@end

// Category Category (SKProductsRequest)
@interface SKProductsRequest (Category)
- (id)uads_uniqueID;
@end

// Category TopViewController (UIViewController)
@interface UIViewController (TopViewController)
+ (id)uads_getTopController;
@end

// Category WindowScene (UIViewController)
@interface UIViewController (WindowScene)
+ (id)uads_currentWindowScene;
@end

// Category STKUIKit (UIViewController)
@interface UIViewController (STKUIKit)
- (id)stk_topController;
+ (id)stk_topPresentedViewController;
+ (id)stk_topViewControllerFromController:(id)arg1;
+ (id)stk_actualController;
@end

// Category STKFoundation (NSDateFormatter)
@interface NSDateFormatter (STKFoundation)
+ (id)stk_formatter;
+ (id)stk_stringFromDate;
@end

// Category APMScreenClassName (UIViewController)
@interface UIViewController (APMScreenClassName)
- (id)apmScreen;
- (void)setApmScreen:(id)arg1;
+ (void)load;
@end

// Category AWSMTLPredefinedTransformerAdditions (NSValueTransformer)
@interface NSValueTransformer (AWSMTLPredefinedTransformerAdditions)
+ (void)load;
+ (id)awsmtl_JSONDictionaryTransformerWithModelClass:(Class)arg1;
+ (id)awsmtl_JSONArrayTransformerWithModelClass:(Class)arg1;
+ (id)awsmtl_valueMappingTransformerWithDictionary:(id)arg1;
+ (id)awsmtl_valueMappingTransformerWithDictionary:(id)arg1 defaultValue:(id)arg2 reverseDefaultValue:(id)arg3;
+ (id)awsmtl_NSInputStreamValueTransformerWithData:(id)arg1;
@end

// Category TJStubMethods_iOS15_7 (SKStoreProductViewController)
@interface SKStoreProductViewController (TJStubMethods_iOS15_7)
+ (void)load;
+ (void)tj_stubMethod:(id)arg1 argTypes:(char *)arg2;
@end

// Category APMScreenClassName (UIViewController)
@interface UIViewController (APMScreenClassName)
- (id)apmScreen;
- (void)setApmScreen:(id)arg1;
+ (void)load;
@end
