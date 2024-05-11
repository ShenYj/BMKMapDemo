//
//  AppDelegate.swift
//  BMKDemo
//
//  Created by EZen on 2024/05/10.
//

import UIKit
import OSLog
import Dispatch
import BaiduMapAPI_Base

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var mapManager: BMKMapManager?
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        _initialMapKit()
        return true
    }
    
    private func _initWindow() {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = UINavigationController(rootViewController: ViewController())
        window?.makeKeyAndVisible()
    }
}

extension AppDelegate {
    
    @discardableResult
    private func _initialMapKit() -> Bool {
        
        BMKLocationAuth.sharedInstance()?.checkPermision(withKey: "j3jzy2h3HzCSQA7JQhTBQeGv4dJJFiBj", authDelegate: self)
        
        // ‼️重要：设置用户是否同意定位SDK隐私协议
        //BMKLocationAuth.sharedInstance()?.setAgreePrivacy(true)
        // ‼️重要：设置用户是否同意SDK隐私协议
        BMKMapManager.setAgreePrivacy(true)
        
        mapManager = BMKMapManager()
        
        if BMKMapManager.setCoordinateTypeUsedInBaiduMapSDK(BMK_COORD_TYPE.COORDTYPE_BD09LL) {
            os_log(.info, "‼️重要：经纬度类型 COORDTYPE_BD09LL 设置成功 %{time_t}d", Int(Date().timeIntervalSince1970))
        }
        else {
            os_log(.error, "‼️重要：经纬度类型 COORDTYPE_BD09LL 设置失败 %{time_t}d", Int(Date().timeIntervalSince1970))
        }
        
        //启动引擎并设置AK并设置delegate
        if !(mapManager!.start("j3jzy2h3HzCSQA7JQhTBQeGv4dJJFiBj", generalDelegate: self)) {
            os_log(.error, "‼️重要：启动引擎失败 %{time_t}d", Int(Date().timeIntervalSince1970))
            return false
        }
        return true
    }
}

extension AppDelegate: BMKLocationAuthDelegate {
    
    func onCheckPermissionState(_ iError: BMKLocationAuthErrorCode) {
        
        switch iError {
        case .unknown:          os_log(.error, "‼️重要：BMKLocationAuthDelegate 未知错误 %{time_t}d", Int(Date().timeIntervalSince1970))
        case .success:          os_log(.info, "‼️重要：BMKLocationAuthDelegate 鉴权成功 %{time_t}d", Int(Date().timeIntervalSince1970))
        case .networkFailed:    os_log(.error, "‼️重要：BMKLocationAuthDelegate 因网络鉴权失败 %{time_t}d", Int(Date().timeIntervalSince1970))
        case .failed:           os_log(.error, "‼️重要：BMKLocationAuthDelegate KEY非法鉴权失败 %{time_t}d", Int(Date().timeIntervalSince1970))
        @unknown default:       os_log(.error, "‼️重要：BMKLocationAuthDelegate @unknown %{time_t}d", Int(Date().timeIntervalSince1970))
        }
    }
}

extension AppDelegate: BMKGeneralDelegate {
    
    func onGetNetworkState(_ iError: Int32) {
        if 0 == iError {
            os_log(.info, "‼️重要：联网成功 %{time_t}d", Int(Date().timeIntervalSince1970))
        } else {
            os_log(.error, "‼️重要：联网失败 %{time_t}d：", Int(Date().timeIntervalSince1970), iError)
        }
    }
    
    func onGetPermissionState(_ iError: Int32) {
        if 0 == iError {
            os_log(.info, "‼️重要：授权成功 %{time_t}d", Int(Date().timeIntervalSince1970))
            DispatchQueue.main.async { self._initWindow() }
        } else {
            os_log(.error, "‼️重要：授权失败 %{time_t}d：", Int(Date().timeIntervalSince1970), iError)
        }
    }
}

func loadLocalJsonFile(_ fileName: String) -> Array<[String: Any]>? {
    
    guard let path = Bundle.main.path(forResource: fileName, ofType: "json") else {
        return nil
    }
    
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let json = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed, .mutableContainers]) as? Array<[String: Any]>? else {
        return nil
    }
    
    return json
}
