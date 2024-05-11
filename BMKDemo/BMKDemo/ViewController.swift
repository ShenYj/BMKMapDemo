//
//  ViewController.swift
//  BMKDemo
//
//  Created by EZen on 2024/05/10.
//

import Hue
import Then
import UIKit
import OSLog
import RxOptional
import RxSwiftExt
import ObjectMapper
import SwifterSwift
import BaiduMapAPI_Map

class ViewController: UIViewController {
    
    private var bdLocationManager: BMKLocationManager?
    
    private lazy var mapView = BMKMapView(frame: view.bounds).then {
        $0.isZoomEnabled = true
        $0.isOverlookEnabled = false
        $0.forceTouchEnabled = false
        $0.isRotateEnabled = false
        //$0.showMapPoi = false
        $0.delegate = self
        $0.supportBackgroundDraw = true
        //$0.switchLayerOrder(kBMKLayerSDKOverlay, otherLayer: kBMKLayerNewSDKDefaultOverlay)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        _initialLocationManager()
        _setupUI()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        mapView.viewWillAppear()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        _prepareMap()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        mapView.viewWillDisappear()
    }
}

extension ViewController {
    
    
    private func _setupUI() {
        
#if targetEnvironment(simulator)
        BMKMapView.setBaiduMapSDKMetalEnable(false)
#endif
        /// 使用旧版本的 Overlay 绘制逻辑, 观察是佛还有自动导览刷新圈 crash 的情况
        BMKMapView.setBaiduMapSDKOverlayNewVersionEnable(false)
        
        view.backgroundColor = .white
        view.addSubview(mapView)
    }
    
    private func _prepareMap() {
        
        /// 地图基础设定
        let status = BMKMapStatus()
        let scenicAreaCooridinate = CLLocationCoordinate2D(latitude: 39.96437105595, longitude: 116.45572969795)
        status.targetGeoPt = scenicAreaCooridinate
        status.fLevel = 19
        mapView.setMapStatus(status, withAnimation: true)
        
        mapView.setPoiTagEnable(true, poiTagType: kBMKPoiTagTypeTravel)
        
        /// Marker 数据
        if let json = loadLocalJsonFile("markers"),
           let data = Mapper<ScenicSpot>().mapArray(JSONObject: json) {
            
            /// 小景点 Annotation
            let annotations = data.compactMap { scenicSpot in
                if let coor = scenicSpot.baiduCoor {
                    let annotation = BMKPointAnnotation()
                    annotation.coordinate = coor
                    annotation.title = scenicSpot.markerName
                    return annotation
                }
                return nil
            }
            os_log(.info, "小景点个数: %d", annotations.count)
            mapView.addAnnotations(annotations)
            
            /// 音频有效范围 Overlay
            var overlays: [BMKOverlay] = []
            data.forEach { scenicSpot in
                
                var coords = scenicSpot.audioAreaBaidu
                
                let overlay: BMKOverlay? = switch scenicSpot.bdDrawPolygons {
                case true:  if let polygon = BMKPolygon(coordinates: &coords, count: UInt(coords.count)) { polygon } else { nil }
                case false: if let audioCoor = scenicSpot.audioCoorBaidu, let audioRadiu = scenicSpot.audioRadiu { BMKCircle(center: audioCoor, radius: audioRadiu) } else { nil }
                }
                
                if let overlay { overlays.append(overlay) }
            }
            
            if overlays.isNotEmpty {
                mapView.addOverlays(overlays)
            }
        }
    }
}


extension ViewController: BMKMapViewDelegate {
    
    
    /// annotation
    func mapView(_ mapView: BMKMapView, viewFor annotation: any BMKAnnotation) -> BMKAnnotationView? {
        
        switch annotation {
        case let annotation as BMKPointAnnotation:
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: "scenicSpot") as? BMKPinAnnotationView
            if annotationView == nil {
                annotationView = BMKPinAnnotationView(annotation: annotation, reuseIdentifier: "scenicSpot")
            }
            else {
                
            }
            annotationView?.canShowCallout = true
            return annotationView
        default:
            return nil
        }
    }
    
    /// overlay
    func mapView(_ mapView: BMKMapView, viewFor overlay: any BMKOverlay) -> BMKOverlayView? {
        
        switch overlay {
            /// 矩形
        case let overlay as BMKPolygon:
            guard let polygonView = BMKPolygonView(polygon: overlay) else { return nil }
            polygonView.lineWidth = 1
            polygonView.fillColor = .systemYellow.alpha(0.2)
            polygonView.strokeColor = .systemYellow.alpha(0.5)
            return polygonView
            /// 圆形
        case let overlay as BMKCircle:
            guard let circleView: BMKCircleView = BMKCircleView(circle: overlay) else { return nil }
            circleView.lineWidth = 1
            circleView.fillColor = .systemYellow.alpha(0.2)
            circleView.strokeColor = .systemYellow.alpha(0.5)
            return circleView
        default:
            return nil
        }
    }
}

extension ViewController: BMKLocationManagerDelegate {
    
    private func _initialLocationManager() {
        
        bdLocationManager = BMKLocationManager()
        bdLocationManager?.delegate = self
        bdLocationManager?.coordinateType = BMKLocationCoordinateType.BMK09LL
        bdLocationManager?.desiredAccuracy = kCLLocationAccuracyBest
        /// - SeeAlso: `https://developer.apple.com/documentation/corelocation/clactivitytype/othernavigation`
        bdLocationManager?.activityType = .otherNavigation
        bdLocationManager?.pausesLocationUpdatesAutomatically = false
        bdLocationManager?.allowsBackgroundLocationUpdates = true
        bdLocationManager?.locationTimeout = 3
        bdLocationManager?.reGeocodeTimeout = 5
        bdLocationManager?.locatingWithReGeocode = false
        
        bdLocationManager?.startUpdatingLocation()
        bdLocationManager?.startUpdatingHeading()
    }

    func bmkLocationManager(_ manager: BMKLocationManager, didUpdate heading: CLHeading?) {
        
        if let _ = heading {}
    }
    
    /// 连续定位回调函数
    func bmkLocationManager(_ manager: BMKLocationManager, didUpdate location: BMKLocation?, orError error: Error?) {
        if let error = error?.localizedDescription {
            os_log(.error, "‼️重要：BD Auth BMKLocationManagerDelegate 定位 %{time_t}d locError: %@", Int(Date().timeIntervalSince1970), error)
            return
        }
        
        guard let location = location?.location else {
            os_log(.error, "‼️重要 didUpdate 获取定位失败 %{time_t}d", Int(Date().timeIntervalSince1970))
            return
        }
        
        os_log(.info, "‼️ didUpdate [%{time_t}d]: %@", Int(Date().timeIntervalSince1970), location.coordinate as CVarArg)
    }
    
    /**
     @brief 当定位发生错误时，会调用代理的此方法
     @param manager 定位 BMKLocationManager 类
     @param error 返回的错误，参考 CLError
     */
    func bmkLocationManager(_ manager: BMKLocationManager, didFailWithError error: Error?) {
        os_log(.error, "‼️重要 didFailWithError %{time_t}d", Int(Date().timeIntervalSince1970))
    }
}
