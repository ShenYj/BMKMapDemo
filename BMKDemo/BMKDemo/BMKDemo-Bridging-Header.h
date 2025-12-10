//
//  Use this file to import your target's public headers that you would like to expose to Swift.
//

#ifdef __OBJC__

// MARK: 百度地图
#import <BMKLocationkit/BMKLocationComponent.h>
#import <BaiduMapAPI_Map/BMKMapView.h>              // 只引入所需的单个头文件
#import <BaiduMapAPI_Base/BMKBaseComponent.h>       // 引入base相关所有的头文件
#import <BaiduMapAPI_Map/BMKMapComponent.h>         // 引入地图功能所有的头文件
#import <BaiduMapAPI_Search/BMKSearchComponent.h>   // 引入检索功能所有的头文件
#import <BaiduMapAPI_Utils/BMKUtilsComponent.h>     // 引入计算工具所有的头文件
#import <BNaviService.h>

#endif // __OBJC__
