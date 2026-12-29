#import "GRLogic.h"
#import "GRUtil.h"

static NSCalendar *GRCalendar(void) {
  NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
  calendar.timeZone = [NSTimeZone localTimeZone];
  return calendar;
}

@implementation GRLogic

+ (NSArray<NSDictionary *> *)rooms {
  static NSArray *rooms;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    rooms = @[@{@"id":@"menjador",@"name":@"Menjador"}, @{@"id":@"cuina",@"name":@"Cuina"},
              @{@"id":@"habitacio",@"name":@"Habitació"}, @{@"id":@"despatx",@"name":@"Despatx"},
              @{@"id":@"rebedor",@"name":@"Rebedor"}, @{@"id":@"bany",@"name":@"Bany"},
              @{@"id":@"passadis",@"name":@"Passadís"}, @{@"id":@"lavabo",@"name":@"Lavabo"}];
  });
  return rooms;
}

+ (NSDictionary *)roomWithId:(NSString *)roomId {
  for(NSDictionary *room in [self rooms]) { if([room[@"id"] isEqualToString:roomId]) { return room; } }
  return nil;
}

+ (NSString *)stateTextForEntity:(NSDictionary *)entity connected:(BOOL)connected demo:(BOOL)demo {
  NSString *status = GRStr(entity[@"status"]), *state = GRStr(entity[@"state"]), *domain = GRStr(entity[@"domain"]);
  if((!connected && !demo) || !entity || [status isEqualToString:@"pending"]) { return @"Pendent de connexió"; }
  if([status isEqualToString:@"missing"]) { return @"No trobada a Home Assistant"; }
  if([status isEqualToString:@"unavailable"]) { return @"No disponible"; }
  if([status isEqualToString:@"unresponsive"]) { return @"No respon a les ordres"; }
  // A button that has never been pressed reports "unknown".
  if([status isEqualToString:@"unknown"] && [@[@"button", @"input_button"] containsObject:domain ?: @""]) { return @"A punt"; }
  if([status isEqualToString:@"unknown"] || !state) { return @"Estat desconegut"; }
  NSDictionary *names = @{@"on":@"Encès",@"off":@"Apagat",@"disarmed":@"Desarmada",@"armed_home":@"Armada · a casa",
                          @"armed_away":@"Armada · fora",@"armed_night":@"Armada · nit",@"armed_vacation":@"Armada · vacances",
                          @"arming":@"Armant-se",@"disarming":@"Desarmant-se",@"pending":@"Pendent",@"triggered":@"Alarma activada",
                          @"playing":@"En reproducció",@"paused":@"En pausa",@"idle":@"En espera",@"standby":@"En espera"};
  NSDictionary *attributes = GRDict(entity[@"attributes"]) ?: @{};
  BOOL on = [state isEqualToString:@"on"];
  if([domain isEqualToString:@"binary_sensor"] && (on || [state isEqualToString:@"off"])) {
    NSString *dc = GRStr(attributes[@"device_class"]);
    if([dc isEqualToString:@"door"] || [dc isEqualToString:@"window"] || [dc isEqualToString:@"opening"]) { return on ? @"Obert" : @"Tancat"; }
    if([dc isEqualToString:@"motion"] || [dc isEqualToString:@"occupancy"] || [dc isEqualToString:@"presence"]) { return on ? @"Detecció" : @"Sense detecció"; }
    if([dc isEqualToString:@"heat"]) { return on ? @"Escalfant" : @"Sense escalfar"; }
    return on ? @"Actiu" : @"Inactiu";
  }
  if([domain isEqualToString:@"scene"]) { return [@"Estat HA: " stringByAppendingString:state]; }
  if([domain isEqualToString:@"weather"]) { return [self weatherCondition:state]; }
  if([@[@"climate", @"select", @"input_select"] containsObject:domain ?: @""]) { return [self optionText:state]; }
  if([@[@"number", @"input_number"] containsObject:domain ?: @""]) { return [self deviceValue:entity connected:YES]; }
  if([@[@"button", @"input_button"] containsObject:domain ?: @""]) { return @"A punt"; }
  if([domain isEqualToString:@"sensor"]) {
    NSString *unit = GRStr(attributes[@"unit_of_measurement"]);
    if([unit isEqualToString:@"bikes"]) { return [state stringByAppendingString:@" bicis"]; }
    return unit.length ? [NSString stringWithFormat:@"%@ %@", state, unit] : state;
  }
  return names[state] ?: state;
}

+ (NSArray *)entities:(NSArray *)entities matching:(BOOL (^)(NSDictionary *entity))test {
  NSMutableArray *result = [NSMutableArray array];
  for(id item in entities) { if(GRDict(item) && test(item)) { [result addObject:item]; } }
  return result;
}

+ (NSArray<NSDictionary *> *)entities:(NSArray *)entities inCategory:(NSString *)category {
  return [self entities:entities matching:^BOOL(NSDictionary *entity) { return [GRStr(entity[@"category"]) isEqualToString:category]; }];
}

+ (NSArray<NSDictionary *> *)entities:(NSArray *)entities inRoom:(NSString *)room {
  return [self entities:entities matching:^BOOL(NSDictionary *entity) {
    NSString *assigned = GRStr(entity[@"room"]);
    return room ? [assigned isEqualToString:room] : assigned == nil;
  }];
}

+ (NSArray<NSDictionary *> *)lights:(NSArray *)entities {
  return [self entities:entities matching:^BOOL(NSDictionary *entity) { return [GRStr(entity[@"domain"]) isEqualToString:@"light"]; }];
}

+ (BOOL)entity:(NSDictionary *)entity hasEnabledAction:(NSString *)action {
  for(id control in GRArray(entity[@"controls"]) ?: @[]) {
    if([GRStr(GRDict(control)[@"action"]) isEqualToString:action] && [GRDict(control)[@"enabled"] isEqual:@YES]) { return YES; }
  }
  return NO;
}

+ (BOOL)isOk:(NSDictionary *)entity { return [GRStr(entity[@"status"]) isEqualToString:@"ok"]; }

+ (BOOL)canToggleLights:(NSArray *)lights action:(NSString *)action {
  if(!lights.count) { return NO; }
  for(NSDictionary *light in lights) {
    if(![self isOk:light] || ![self entity:light hasEnabledAction:action]) { return NO; }
  }
  return YES;
}

+ (NSUInteger)onlineLights:(NSArray *)lights live:(BOOL)live {
  NSUInteger online = 0;
  for(NSDictionary *light in lights) { if(live && [self isOk:light]) { online++; } }
  return online;
}

+ (NSString *)lightCounts:(NSArray *)lights live:(BOOL)live {
  NSUInteger online = [self onlineLights:lights live:live];
  return [NSString stringWithFormat:@"%lu online · %lu offline", (unsigned long)online, (unsigned long)(lights.count - online)];
}

+ (NSArray<NSDictionary *> *)lightsNeedingAction:(NSArray *)lights action:(NSString *)action {
  NSString *target = [action isEqualToString:@"turn_on"] ? @"on" : @"off";
  return [self entities:lights matching:^BOOL(NSDictionary *entity) { return ![GRStr(entity[@"state"]) isEqualToString:target]; }];
}

+ (NSArray<NSDictionary *> *)availableLights:(NSArray *)lights action:(NSString *)action {
  return [self entities:lights matching:^BOOL(NSDictionary *entity) {
    return [self isOk:entity] && [self entity:entity hasEnabledAction:action];
  }];
}

+ (NSString *)summaryValueForCategory:(NSString *)category entities:(NSArray *)entities connected:(BOOL)connected demo:(BOOL)demo {
  NSArray *items = [self entities:entities inCategory:category];
  if([category isEqualToString:@"lights"]) { return [self lightCounts:items live:connected || demo]; }
  if(!connected && !demo) { return @"—"; }
  NSUInteger valid = 0;
  for(NSDictionary *item in items) { if([self isOk:item]) { valid++; } }
  return [NSString stringWithFormat:@"%lu / %lu amb estat", (unsigned long)valid, (unsigned long)items.count];
}

+ (NSString *)climateReading:(NSDictionary *)entity connected:(BOOL)connected {
  NSString *state = GRStr(entity[@"state"]);
  if(!connected || ![self isOk:entity] || !state) { return @"—"; }
  NSRegularExpression *number = [NSRegularExpression regularExpressionWithPattern:@"^-?\\d+(?:\\.\\d+)?$" options:0 error:NULL];
  if(![number firstMatchInString:state options:0 range:NSMakeRange(0, state.length)]) { return @"—"; }
  NSString *unit = GRStr(GRDict(entity[@"attributes"])[@"unit_of_measurement"]);
  return unit.length ? [NSString stringWithFormat:@"%@ %@", state, unit] : state;
}

+ (NSNumber *)numericState:(NSDictionary *)entity connected:(BOOL)connected {
  NSString *state = GRStr(entity[@"state"]);
  if(!connected || ![self isOk:entity] || !state) { return nil; }
  NSRegularExpression *number = [NSRegularExpression regularExpressionWithPattern:@"^-?\\d+(?:\\.\\d+)?$" options:0 error:NULL];
  if(![number firstMatchInString:state options:0 range:NSMakeRange(0, state.length)]) { return nil; }
  return @(state.doubleValue);
}

+ (NSNumber *)averageClimate:(NSArray *)entities deviceClass:(NSString *)deviceClass connected:(BOOL)connected {
  double total = 0; NSUInteger count = 0;
  for(NSDictionary *entity in [self entities:entities inCategory:@"climate"]) {
    if(![GRStr(GRDict(entity[@"attributes"])[@"device_class"]) isEqualToString:deviceClass]) { continue; }
    NSNumber *value = [self numericState:entity connected:connected];
    if(value) { total += value.doubleValue; count++; }
  }
  return count ? @(total / count) : nil;
}

+ (NSString *)shortNumber:(double)value {
  if(!isfinite(value)) { return @"—"; }
  NSString *text = [NSString stringWithFormat:@"%.1f", round(value * 10) / 10];
  return [text isEqualToString:@"-0.0"] ? @"0,0" : [text stringByReplacingOccurrencesOfString:@"." withString:@","];
}

+ (NSDictionary *)alarmPanel:(NSArray *)entities {
  for(id entity in entities) {
    if([GRStr(GRDict(entity)[@"domain"]) isEqualToString:@"alarm_control_panel"]) { return entity; }
  }
  return nil;
}

+ (NSDictionary<NSString *, NSArray *> *)securityGroups:(NSArray *)entities {
  NSMutableDictionary *groups = [NSMutableDictionary dictionary];
  for(NSString *key in @[@"alarm", @"cameras", @"openings", @"detections", @"sirens", @"sirenPower", @"people", @"batteries"]) {
    groups[key] = [NSMutableArray array];
  }
  BOOL (^has)(NSString *, NSArray *) = ^BOOL(NSString *text, NSArray *words) {
    for(NSString *word in words) { if([text rangeOfString:word].location != NSNotFound) { return YES; } }
    return NO;
  };
  for(id item in entities) {
    NSDictionary *entity = GRDict(item);
    if(!entity) { continue; }
    NSString *domain = GRStr(entity[@"domain"]) ?: @"", *entityId = GRStr(entity[@"entity_id"]) ?: @"";
    NSString *dc = GRStr(GRDict(entity[@"attributes"])[@"device_class"]) ?: @"";
    BOOL siren = has(entityId, @[@"siren", @"sirena"]);
    if([domain isEqualToString:@"alarm_control_panel"]) { [groups[@"alarm"] addObject:entity]; }
    else if([domain isEqualToString:@"camera"]) { [groups[@"cameras"] addObject:entity]; }
    else if([domain isEqualToString:@"person"] || [domain isEqualToString:@"device_tracker"]) { [groups[@"people"] addObject:entity]; }
    else if([domain isEqualToString:@"siren"] || ([domain isEqualToString:@"switch"] && siren)) { [groups[@"sirens"] addObject:entity]; }
    else if([domain isEqualToString:@"sensor"] && ([dc isEqualToString:@"battery"] || [entityId hasSuffix:@"_battery"])) { [groups[@"batteries"] addObject:entity]; }
    else if([domain isEqualToString:@"binary_sensor"]) {
      // Tamper contacts are left out of the page on purpose.
      if([dc isEqualToString:@"tamper"] || [entityId hasSuffix:@"_tamper"]) { continue; }
      if(siren && ([dc isEqualToString:@"power"] || [dc isEqualToString:@"plug"] || has(entityId, @[@"power"]))) { [groups[@"sirenPower"] addObject:entity]; }
      else if([@[@"door", @"window", @"opening", @"garage_door"] containsObject:dc] || has(entityId, @[@"porta", @"finestra", @"door", @"window"])) {
        [groups[@"openings"] addObject:entity];
      } else if([@[@"motion", @"occupancy", @"presence", @"moving"] containsObject:dc] || has(entityId, @[@"motion", @"person_detection", @"moviment"])) {
        [groups[@"detections"] addObject:entity];
      }
    }
  }
  return groups;
}

+ (NSString *)agoText:(NSString *)isoTime now:(NSDate *)now {
  NSDate *date = GRParseISODate(isoTime);
  if(!date) { return nil; }
  NSTimeInterval seconds = MAX(0, [now timeIntervalSinceDate:date]);
  if(seconds < 60) { return @"ara"; }
  if(seconds < 3600) { return [NSString stringWithFormat:@"fa %ld min", (long)(seconds / 60)]; }
  if(seconds < 6 * 3600) { return [NSString stringWithFormat:@"fa %ld h", (long)(seconds / 3600)]; }
  NSCalendar *calendar = GRCalendar();
  NSDateComponents *c = [calendar components:NSCalendarUnitDay|NSCalendarUnitMonth|NSCalendarUnitHour|NSCalendarUnitMinute fromDate:date];
  NSString *time = [NSString stringWithFormat:@"%@:%@", GRPad2(c.hour), GRPad2(c.minute)];
  if([calendar isDate:date inSameDayAsDate:now]) { return [@"avui " stringByAppendingString:time]; }
  if([calendar isDate:date inSameDayAsDate:[now dateByAddingTimeInterval:-86400]]) { return [@"ahir " stringByAppendingString:time]; }
  return [NSString stringWithFormat:@"%ld/%ld %@", (long)c.day, (long)c.month, time];
}

+ (NSString *)climateTime:(NSString *)isoTime {
  NSDate *date = GRParseISODate(isoTime);
  if(!date) { return @"Hora desconeguda"; }
  NSDateComponents *c = [GRCalendar() components:NSCalendarUnitDay|NSCalendarUnitMonth|NSCalendarUnitHour|NSCalendarUnitMinute fromDate:date];
  return [NSString stringWithFormat:@"%ld/%@ %@:%@", (long)c.day, GRPad2(c.month), GRPad2(c.hour), GRPad2(c.minute)];
}

+ (NSString *)attributeSummary:(NSDictionary *)entity live:(BOOL)live {
  NSDictionary *a = GRDict(entity[@"attributes"]) ?: @{};
  NSString *domain = GRStr(entity[@"domain"]);
  NSMutableArray *parts = [NSMutableArray array];
  if(![self isOk:entity] || !live) { return nil; }
  if([domain isEqualToString:@"water_heater"]) {
    NSNumber *current = GRNum(a[@"current_temperature"]);
    NSString *unit = GRStr(a[@"temperature_unit"]);
    if(current) { [parts addObject:[NSString stringWithFormat:@"Temperatura actual: %@ %@", GRFormatNumber(current.doubleValue), unit.length ? unit : @"°"]]; }
    NSNumber *target = GRNum(a[@"temperature"]);
    if(target) { [parts addObject:[NSString stringWithFormat:@"Objectiu: %@ %@", GRFormatNumber(target.doubleValue), unit.length ? unit : @"°"]]; }
    if(GRStr(a[@"operation_mode"]).length) { [parts addObject:[@"Mode: " stringByAppendingString:a[@"operation_mode"]]]; }
  }
  if([domain isEqualToString:@"climate"]) {
    NSNumber *current = GRNum(a[@"current_temperature"]), *target = GRNum(a[@"temperature"]);
    if(current) { [parts addObject:[NSString stringWithFormat:@"Ara: %@°", [self shortNumber:current.doubleValue]]]; }
    if(target) { [parts addObject:[NSString stringWithFormat:@"Objectiu: %@°", [self shortNumber:target.doubleValue]]]; }
  }
  // Bike sharing stations (CityBikes, Bicing).
  NSNumber *electric = GRNum(a[@"free_ebikes"]), *slots = GRNum(a[@"empty_slots"]);
  if([domain isEqualToString:@"sensor"] && electric) { [parts addObject:[NSString stringWithFormat:@"%@ elèctriques", GRFormatNumber(electric.doubleValue)]]; }
  if([domain isEqualToString:@"sensor"] && slots) { [parts addObject:[NSString stringWithFormat:@"%@ llocs lliures", GRFormatNumber(slots.doubleValue)]]; }
  if([domain isEqualToString:@"light"]) {
    NSNumber *brightness = GRNum(a[@"brightness"]), *kelvin = GRNum(a[@"color_temp_kelvin"]);
    if(brightness) { [parts addObject:[NSString stringWithFormat:@"Brillantor: %ld%%", GRRound(brightness.doubleValue / 255 * 100)]]; }
    if(kelvin) { [parts addObject:[NSString stringWithFormat:@"Color: %@ K", GRFormatNumber(kelvin.doubleValue)]]; }
  }
  NSNumber *percentage = GRNum(a[@"percentage"]);
  if([domain isEqualToString:@"fan"] && percentage && percentage.doubleValue > 0 && [GRStr(entity[@"state"]) isEqualToString:@"on"]) { [parts addObject:[NSString stringWithFormat:@"Velocitat: %@%%", GRFormatNumber(percentage.doubleValue)]]; }
  if([domain isEqualToString:@"media_player"]) {
    NSNumber *volume = GRNum(a[@"volume_level"]);
    if(GRStr(a[@"media_title"]).length) { [parts addObject:a[@"media_title"]]; }
    if(volume) { [parts addObject:[NSString stringWithFormat:@"Volum: %ld%%", GRRound(volume.doubleValue * 100)]]; }
  }
  return parts.count ? [parts componentsJoinedByString:@" · "] : nil;
}

+ (NSString *)clockText:(NSDate *)date {
  NSDateComponents *c = [GRCalendar() components:NSCalendarUnitHour|NSCalendarUnitMinute fromDate:date];
  return [NSString stringWithFormat:@"%@:%@", GRPad2(c.hour), GRPad2(c.minute)];
}

+ (NSString *)dateText:(NSDate *)date {
  NSArray *days = @[@"Diumenge",@"Dilluns",@"Dimarts",@"Dimecres",@"Dijous",@"Divendres",@"Dissabte"];
  NSArray *months = @[@"gener",@"febrer",@"març",@"abril",@"maig",@"juny",@"juliol",@"agost",@"setembre",@"octubre",@"novembre",@"desembre"];
  NSDateComponents *c = [GRCalendar() components:NSCalendarUnitWeekday|NSCalendarUnitDay|NSCalendarUnitMonth fromDate:date];
  return [NSString stringWithFormat:@"%@, %ld de %@", days[c.weekday - 1], (long)c.day, months[c.month - 1]];
}

+ (BOOL)isNightForTheme:(NSString *)theme date:(NSDate *)date {
  NSInteger hour = [GRCalendar() component:NSCalendarUnitHour fromDate:date];
  return [theme isEqualToString:@"night"] || ([theme isEqualToString:@"auto"] && (hour < 7 || hour >= 20));
}

+ (NSString *)lastUpdateText:(NSString *)fetchedAt connected:(BOOL)connected demo:(BOOL)demo {
  if(demo) { return @"Simulació de llums · cap ordre real"; }
  NSDate *date = GRParseISODate(fetchedAt);
  if(!connected || !date) { return @"Esperant dades de casa"; }
  NSDateComponents *c = [GRCalendar() components:NSCalendarUnitHour|NSCalendarUnitMinute|NSCalendarUnitSecond fromDate:date];
  return [NSString stringWithFormat:@"Actualitzat a les %@:%@:%@", GRPad2(c.hour), GRPad2(c.minute), GRPad2(c.second)];
}

+ (NSDictionary *)weather:(NSArray *)entities connected:(BOOL)connected {
  if(!connected) { return nil; }
  for(NSDictionary *entity in [self entities:entities inCategory:@"weather"]) {
    if([self isOk:entity] && GRNum(GRDict(entity[@"attributes"])[@"temperature"])) { return entity; }
  }
  return nil;
}

+ (NSString *)weatherCondition:(NSString *)state {
  NSDictionary *names = @{@"clear-night": @"serè", @"cloudy": @"ennuvolat", @"fog": @"boira", @"hail": @"calamarsa",
                          @"lightning": @"tempesta", @"lightning-rainy": @"tempesta i pluja", @"partlycloudy": @"mig ennuvolat",
                          @"pouring": @"xàfecs", @"rainy": @"pluja", @"snowy": @"neu", @"snowy-rainy": @"aiguaneu",
                          @"sunny": @"assolellat", @"windy": @"vent", @"windy-variant": @"vent i núvols", @"exceptional": @"excepcional"};
  return names[state ?: @""] ?: (state ?: @"");
}

+ (NSString *)weatherLine:(NSArray *)entities connected:(BOOL)connected {
  NSDictionary *weather = [self weather:entities connected:connected];
  if(!weather) {
    // Without a weather.* entity, the outdoor thermometer (outdoor_entity_ids).
    for(NSDictionary *entity in connected ? [self entities:entities inCategory:@"outdoor"] : @[]) {
      NSNumber *reading = [GRStr(GRDict(entity[@"attributes"])[@"device_class"]) isEqualToString:@"temperature"] ? [self numericState:entity connected:YES] : nil;
      if(!reading) { continue; }
      // "Barcelona (Gràcia-St.Gervasi), Catalunya, Spain Temperature" -> "Barcelona".
      NSString *name = GRStr(entity[@"name"]) ?: @"";
      NSRange cut = [name rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"(,"]];
      if(cut.location != NSNotFound && cut.location > 1) { name = [name substringToIndex:cut.location]; }
      for(NSString *word in @[@" temperature", @" temperatura"]) { if([name.lowercaseString hasSuffix:word]) { name = [name substringToIndex:name.length - word.length]; } }
      name = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
      return [NSString stringWithFormat:@"%@ %@°", name.length ? name : @"Fora", [self shortNumber:reading.doubleValue]];
    }
    return nil;
  }
  NSNumber *temperature = GRNum(GRDict(weather[@"attributes"])[@"temperature"]);
  NSString *name = GRStr(weather[@"name"]) ?: @"Exterior";
  NSString *condition = [self weatherCondition:GRStr(weather[@"state"])];
  return [NSString stringWithFormat:@"%@ %@°%@", name, [self shortNumber:temperature.doubleValue], condition.length ? [@" · " stringByAppendingString:condition] : @""];
}

+ (NSInteger)fanSpeedForPercentage:(double)percentage speeds:(NSInteger)speeds {
  if(speeds < 1 || percentage <= 0) { return 0; }
  return MAX(1, MIN(speeds, (NSInteger)ceil(percentage * speeds / 100 - 1e-9)));
}

+ (NSInteger)percentageForFanSpeed:(NSInteger)speed speeds:(NSInteger)speeds {
  if(speeds < 1 || speed <= 0) { return 0; }
  return (NSInteger)floor(MIN(speed, speeds) * 100.0 / speeds + 1e-9);
}

+ (NSDictionary *)pvpcSensor:(NSArray *)entities {
  for(NSDictionary *entity in [self entities:entities inCategory:@"energy"]) { return entity; }
  return nil;
}

+ (NSArray *)pvpcPrices:(NSDictionary *)sensor tomorrow:(BOOL)tomorrow {
  NSDictionary *a = GRDict(sensor[@"attributes"]) ?: @{};
  NSMutableArray *prices = [NSMutableArray arrayWithCapacity:24];
  BOOL any = NO;
  for(NSInteger hour = 0; hour < 24; hour++) {
    NSNumber *price = GRNum(a[[NSString stringWithFormat:tomorrow ? @"price_next_day_%02ldh" : @"price_%02ldh", (long)hour]]);
    [prices addObject:price ?: [NSNull null]];
    any = any || price != nil;
  }
  return any ? prices : @[];
}

+ (NSString *)priceLevel:(double)price prices:(NSArray *)prices {
  NSMutableArray *sorted = [NSMutableArray array];
  for(id value in prices) { if(GRNum(value)) { [sorted addObject:value]; } }
  if(sorted.count < 3) { return @"normal"; }
  [sorted sortUsingSelector:@selector(compare:)];
  double low = [sorted[sorted.count / 3 - 1] doubleValue], high = [sorted[sorted.count - sorted.count / 3] doubleValue];
  return price <= low ? @"low" : (price >= high ? @"high" : @"normal");
}

#pragma mark Devices

+ (NSArray<NSDictionary *> *)entities:(NSArray *)entities ofDevice:(NSString *)device except:(NSString *)entityId {
  if(!device.length) { return @[]; }
  return [self entities:entities matching:^BOOL(NSDictionary *entity) {
    return [GRStr(entity[@"device"]) isEqualToString:device] && ![GRStr(entity[@"entity_id"]) isEqualToString:entityId ?: @""];
  }];
}

+ (NSString *)optionText:(NSString *)option {
  static NSDictionary *names;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    names = @{
      // Climate and fans
      @"off": @"Apagat", @"on": @"Encès", @"heat": @"Calefacció", @"cool": @"Fred", @"fan_only": @"Ventilador", @"auto": @"Automàtic",
      @"heat_cool": @"Fred i calor", @"dry": @"Deshumidifica", @"manual": @"Manual", @"heating": @"Escalfant", @"cooling": @"Refredant",
      @"fan": @"Ventilant", @"idle": @"En repòs", @"drying": @"Deshumidificant", @"preheating": @"Preescalfant", @"defrosting": @"Desglaçant",
      @"forward": @"Endavant", @"reverse": @"Enrere", @"custom": @"Personalitzat",
      @"local": @"Xarxa local", @"cloud": @"Núvol", @"disconnected": @"Desconnectat",
      @"good": @"Bona", @"fair": @"Acceptable", @"poor": @"Dolenta", @"very_poor": @"Molt dolenta", @"extremely_poor": @"Pèssima", @"severe": @"Extrema",
      // Air fryer (VeSync)
      @"standby": @"En espera", @"cooking": @"Cuinant", @"cooking_end": @"Acabat", @"cooking_stop": @"Aturat", @"preheat_end": @"Preescalfat",
      @"preheat_stop": @"Preescalfament aturat", @"pull_out": @"Cistella fora",
      @"air fry": @"Fregir amb aire", @"broil": @"Gratinar", @"roast": @"Rostir", @"bake": @"Enfornar", @"reheat": @"Reescalfar", @"steak": @"Bistec",
      @"seafood": @"Peix i marisc", @"veggies": @"Verdures", @"french fries": @"Patates fregides", @"frozen": @"Congelats", @"chicken": @"Pollastre",
      // Oven (AEG)
      @"enabled": @"Activat", @"disabled": @"Desactivat", @"eco": @"Eco", @"running": @"En marxa", @"paused": @"En pausa", @"ready_to_start": @"A punt",
      @"delayed_start": @"Inici programat", @"end_of_cycle": @"Acabat", @"alarm": @"Alarma", @"open": @"Oberta", @"closed": @"Tancada", @"none": @"Cap",
      @"inserted": @"Connectada", @"not_inserted": @"Sense sonda", @"not_safety_relevant_enabled": @"Només ajustos segurs", @"temporary_locked": @"Bloquejat temporalment",
      @"heat_and_hold": @"Mantenint la calor", @"cooling_down": @"Refredant-se",
      @"bake_broil": @"Calor superior i inferior", @"bake_broil_fan": @"Superior, inferior i ventilador", @"bake_true_fan": @"Pizza (inferior i ventilador)",
      @"broil_fan": @"Grill amb ventilador", @"true_fan": @"Aire calent", @"microwave_pure_full": @"Microones", @"microwave_bake_broil": @"Microones, superior i inferior",
      @"microwave_broil": @"Microones i grill", @"microwave_broil_fan": @"Microones, grill i ventilador", @"microwave_true_fan": @"Microones i aire calent",
      @"guided_airfry": @"Guiat: fregir amb aire", @"guided_bake_bread": @"Guiat: pa", @"guided_bake_cake_single": @"Guiat: pastís",
      @"guided_bake_quiche_and_pizza": @"Guiat: quiche i pizza", @"guided_bake_ready_to_bake": @"Guiat: precuinats", @"guided_defrost_bread_and_bakery": @"Descongelar pa i brioixeria",
      @"guided_defrost_fruit_and_vegetables": @"Descongelar fruita i verdura", @"guided_defrost_meat_fish_poultry": @"Descongelar carn, peix i aus",
      @"guided_dehydrate": @"Deshidratar", @"guided_dough_prove": @"Llevar la massa", @"guided_grill_thick": @"Grill: peces gruixudes",
      @"guided_grill_thick_boost": @"Grill: peces gruixudes (boost)", @"guided_grill_thin": @"Grill: peces primes", @"guided_keep_warm": @"Mantenir calent",
      @"guided_melt": @"Fondre", @"guided_plate_warm": @"Escalfar plats", @"guided_preserve": @"Fer conserves", @"guided_refresh": @"Refrescar",
      @"guided_reheat_crisp_boost": @"Reescalfar cruixent (boost)", @"guided_roast_meat_well_done": @"Rostir carn ben feta",
      @"guided_roast_meat_well_done_boost": @"Rostir carn ben feta (boost)", @"guided_roast_vegetables": @"Rostir verdures",
      @"guided_roast_vegetables_boost": @"Rostir verdures (boost)", @"guided_slow_cook": @"Cocció lenta", @"guided_standard_cooking_frozen": @"Congelats",
      @"guided_standard_fresh_single": @"Plats frescos", @"guided_standard_fresh_single_boost": @"Plats frescos (boost)",
      @"guided_stew_closed_container": @"Estofat tapat", @"guided_stew_closed_container_boost": @"Estofat tapat (boost)"};
  });
  if(!option.length) { return @"—"; }
  NSString *known = names[option.lowercaseString];
  if(known) { return known; }
  // "45°", "PM2.5" and names that are already readable stay as they are.
  BOOL digits = [option rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet]].location != NSNotFound;
  if([option rangeOfString:@"_"].location == NSNotFound && (digits || ![option isEqualToString:option.uppercaseString])) { return option; }
  if([option rangeOfCharacterFromSet:[NSCharacterSet letterCharacterSet]].location == NSNotFound) { return option; }
  NSString *text = [[[option stringByReplacingOccurrencesOfString:@"_" withString:@" "] lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
  if(!text.length) { return option; }
  return [text stringByReplacingCharactersInRange:NSMakeRange(0, 1) withString:[[text substringToIndex:1] uppercaseString]];
}

+ (NSString *)deviceEntityName:(NSDictionary *)entity {
  NSString *entityId = GRStr(entity[@"entity_id"]) ?: @"", *device = GRStr(entity[@"device"]);
  // The first ending that matches wins, so the longer ones go first.
  NSArray *names = @[
    // Water heater (Ariston)
    @[@"anti_legionella_cycle", @"Cicle antilegionel·la"], @[@"is_heating", @"Escalfant"], @[@"average_showers", @"Dutxes disponibles"],
    @[@"proc_req_temp", @"Temperatura de procés"], @[@"errors_count", @"Errors"],
    @[@"heating_pump_electricity_consumption", @"Consum de la bomba de calor"], @[@"resistor_electricity_consumption", @"Consum de la resistència"],
    @[@"max_setpoint_temperature", @"Objectiu màxim permès"], @[@"anti_cooling_temperature", @"Temperatura antigel"],
    @[@"permanent_boost", @"Boost permanent"], @[@"anti_legionella", @"Antilegionel·la"], @[@"anti_cooling", @"Antigel"],
    @[@"control_escalfador_per_preu", @"Control per preu"], @[@"llindar_preu_electricitat_escalfador", @"Llindar de preu"],
    // Air purifier and heater (Dyson)
    @[@"night_mode", @"Mode nocturn"], @[@"continuous_monitoring", @"Mesura contínua"], @[@"firmware_auto_update", @"Actualització automàtica"],
    @[@"oscillation_center_angle", @"Centre de l’oscil·lació"], @[@"oscillation_high_angle", @"Límit dret"], @[@"oscillation_low_angle", @"Límit esquerre"],
    @[@"oscillation_angle", @"Amplitud"], @[@"oscillation_active", @"Oscil·lant"], @[@"_oscillation", @"Angle d’oscil·lació"],
    @[@"sleep_timer", @"Apagada automàtica"], @[@"_reconnect", @"Torna a connectar"],
    @[@"air_quality_category", @"Qualitat de l’aire"], @[@"indoor_aqi_15_min", @"Índex interior (15 min)"], @[@"outdoor_aqi", @"Índex exterior"],
    @[@"air_quality_index", @"Índex de qualitat"], @[@"dominant_pollutant", @"Contaminant principal"], @[@"_hcho", @"Formaldehid"], @[@"_no2", @"Diòxid de nitrogen"],
    @[@"_pm10", @"Partícules PM10"], @[@"_pm2_5", @"Partícules PM2,5"], @[@"_voc", @"Compostos volàtils"], @[@"filter_life", @"Vida del filtre"],
    @[@"filter_type", @"Tipus de filtre"], @[@"filter_replacement", @"Canvi de filtre"], @[@"fault_air_quality_sensor", @"Sensor de qualitat de l’aire"],
    @[@"fault_hepa_filter", @"Filtre HEPA"], @[@"fault_filter", @"Filtre"], @[@"fault_motor", @"Motor"], @[@"fault_power_supply", @"Alimentació"],
    @[@"fault_system", @"Sistema"], @[@"fault_temperature_sensor", @"Sensor de temperatura"], @[@"fault_wifi_connection", @"Connexió wifi"],
    @[@"connection_status", @"Connexió"], @[@"wifi_signal", @"Senyal wifi"], @[@"scheduled_events", @"Programacions"],
    // Air fryer (VeSync)
    @[@"up_to_temperature", @"A temperatura"], @[@"cooking_set_temperature", @"Temperatura triada"], @[@"cooking_set_time", @"Temps triat"],
    @[@"cooking_time_remaining", @"Temps restant"], @[@"cooking_temperature", @"Temperatura"], @[@"cooking_time", @"Temps"],
    @[@"cooking_preset", @"Programa"], @[@"cooking_status", @"Estat"], @[@"cooking_mode", @"Mode"], @[@"cook_started", @"Inici"],
    @[@"safe_to_handle_at", @"Es pot tocar a les"], @[@"_cooking", @"Cuinar"],
    // Oven (AEG)
    @[@"execute_command_start", @"Engega el forn"], @[@"execute_command_stopreset", @"Atura el forn"], @[@"start_in", @"Comença d’aquí a"],
    @[@"reminder_time", @"Avís"], @[@"target_duration", @"Durada"], @[@"target_microwave_power", @"Potència del microones"],
    @[@"target_temperature_f", @"Temperatura (F)"], @[@"target_temperature", @"Temperatura"], @[@"display_temperature_c", @"Temperatura ara"],
    @[@"display_temperature_f", @"Temperatura ara (F)"], @[@"process_phase", @"Fase"], @[@"_programme", @"Programa"], @[@"fast_heat_up_feature", @"Escalfament ràpid"],
    @[@"descaling_reminder_state", @"Cal descalcificar"], @[@"cavity_light", @"Llum interior"], @[@"child_lock", @"Bloqueig infantil"],
    @[@"clock_style", @"Estil del rellotge"], @[@"display_brightness", @"Brillantor de la pantalla"], @[@"key_sound_tone", @"So de les tecles"],
    @[@"local_time_automatic_mode", @"Hora automàtica"], @[@"_language", @"Idioma"], @[@"_volume", @"Volum"], @[@"_door", @"Porta"], @[@"_alerts", @"Avisos"],
    @[@"_connection", @"Connexió"], @[@"finishes_at", @"Acaba a les"], @[@"time_to_end", @"Temps restant"], @[@"running_time", @"Temps en marxa"],
    @[@"food_probe", @"Sonda"], @[@"remote_control", @"Control remot"], @[@"_state_2", @"Estat de la cavitat"], @[@"_state", @"Estat"],
    // Ceiling fans (Tuya) and what several devices share
    @[@"light_timer", @"Temporitzador del llum"], @[@"_timer", @"Temporitzador"], @[@"_sound", @"So"], @[@"_humidity", @"Humitat"],
    @[@"current_temperature", @"Temperatura ara"], @[@"_temperature", @"Temperatura"], @[@"_power", @"Alimentació"]];
  if(!device.length) { return nil; }
  for(NSArray *pair in names) { if([entityId hasSuffix:pair[0]]) { return pair[1]; } }
  // Otherwise, what the ID says after the device: "sensor.forn_cpv" -> "Cpv".
  NSString *objectId = [entityId componentsSeparatedByString:@"."].lastObject;
  NSRange range = [objectId rangeOfString:[device stringByAppendingString:@"_"]];
  if(range.location == NSNotFound || NSMaxRange(range) >= objectId.length) { return nil; }
  return [self optionText:[@"_" stringByAppendingString:[objectId substringFromIndex:NSMaxRange(range)]].uppercaseString];
}

+ (NSString *)quantityText:(double)value entity:(NSDictionary *)entity {
  NSString *unit = GRStr(GRDict(entity[@"attributes"])[@"unit_of_measurement"]) ?: @"", *entityId = GRStr(entity[@"entity_id"]) ?: @"";
  if([unit isEqualToString:@"s"] || (!unit.length && [entityId hasSuffix:@"_target_duration"])) {
    long minutes = GRRound(value / 60);
    if(fabs(value) < 60) { return [NSString stringWithFormat:@"%ld s", GRRound(value)]; }
    return minutes < 60 ? [NSString stringWithFormat:@"%ld min", minutes] : [NSString stringWithFormat:@"%ld h %@ min", minutes / 60, GRPad2(minutes % 60)];
  }
  if(!unit.length && [entityId rangeOfString:@"temperature"].location != NSNotFound) { unit = @"°C"; }
  if(!unit.length && [entityId hasSuffix:@"microwave_power"]) { unit = @"W"; }
  if([unit isEqualToString:@"Euro"]) { unit = @"€"; }
  NSString *text = [GRFormatNumber(value) stringByReplacingOccurrencesOfString:@"." withString:@","];
  return unit.length ? [NSString stringWithFormat:[unit isEqualToString:@"°"] ? @"%@%@" : @"%@ %@", text, unit] : text;
}

+ (NSString *)deviceValue:(NSDictionary *)entity connected:(BOOL)connected {
  NSString *domain = GRStr(entity[@"domain"]), *state = GRStr(entity[@"state"]);
  if(!connected || ![self isOk:entity]) {
    // A finished or idle device has no remaining time, end time...: that is not a problem.
    if(connected && [GRStr(entity[@"status"]) isEqualToString:@"unknown"]) { return @"—"; }
    return [self stateTextForEntity:entity connected:connected demo:NO];
  }
  if([domain isEqualToString:@"binary_sensor"]) {
    BOOL problem = [GRStr(GRDict(entity[@"attributes"])[@"device_class"]) isEqualToString:@"problem"];
    return [state isEqualToString:@"on"] ? @"Sí" : (problem ? @"Cap" : @"No");
  }
  if([domain isEqualToString:@"switch"] || [domain isEqualToString:@"input_boolean"]) { return [state isEqualToString:@"on"] ? @"Activat" : @"Desactivat"; }
  NSNumber *number = [self numericState:entity connected:YES];
  if([domain isEqualToString:@"number"] || [domain isEqualToString:@"input_number"]) {
    // The device's placeholder for "no value" (-2147483648) is outside the range.
    NSDictionary *a = GRDict(entity[@"attributes"]) ?: @{};
    NSNumber *low = GRNum(a[@"min"]), *high = GRNum(a[@"max"]);
    if(!number || (low && number.doubleValue < low.doubleValue) || (high && number.doubleValue > high.doubleValue)) { return @"—"; }
  }
  if(number) { return [self quantityText:number.doubleValue entity:entity]; }
  NSDate *date = GRParseISODate(state);
  if(date) { return [GRCalendar() isDateInToday:date] ? [self clockText:date] : [self climateTime:state]; }
  return [self optionText:state];
}

+ (BOOL)action:(NSString *)action needsConfirmationFor:(NSDictionary *)entity {
  if(![GRStr(entity[@"category"]) isEqualToString:@"appliances"]) { return NO; }
  NSString *entityId = GRStr(entity[@"entity_id"]) ?: @"";
  if([action isEqualToString:@"press"]) { return [entityId rangeOfString:@"stop"].location == NSNotFound; }
  return [action isEqualToString:@"turn_on"] && [entityId hasSuffix:@"_cooking"];
}

+ (NSString *)centsText:(double)euros { return [self shortNumber:euros * 100]; }

@end
