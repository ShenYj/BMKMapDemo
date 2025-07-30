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
import Dollar
import RxSwift
import RxOptional
import RxSwiftExt
import NSObject_Rx
import ObjectMapper
import SwifterSwift
import BaiduMapAPI_Map

class ViewController: UIViewController {
    
    private var autoAutoPlayingScenicSpot: ScenicSpot?
    private var autoTourNearestScenicSpots: [ScenicSpot] = []
    private var autoTourNearestCircleOverlayViews: [BMKCircleView] = []
    private var autoTourNearestPolygonOverlayViews: [BMKPolygonView] = []
    
    private var overlays: [BMKOverlay] = []
    
    private var bdLocationManager: BMKLocationManager?
    
    private lazy var mapView = BMKMapView(frame: view.bounds).then {
        $0.isZoomEnabled = true
        $0.isOverlookEnabled = false
        $0.forceTouchEnabled = false
        $0.isRotateEnabled = false
        //$0.showMapPoi = false
        $0.delegate = self
        $0.supportBackgroundDraw = true
        $0.switchLayerOrder(kBMKLayerSDKOverlay, otherLayer: kBMKLayerNewSDKDefaultOverlay)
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
        //BMKMapView.setBaiduMapSDKOverlayNewVersionEnable(false)
        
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
                case true: if let polygon = BDPolygonOverlay(coordinates: &coords, count: UInt(coords.count)) { polygon } else { nil }
                case false:if let audioCoor = scenicSpot.audioCoorBaidu, let audioRadiu = scenicSpot.audioRadiu { BDCircleOverlay(center: audioCoor, radius: audioRadiu) } else { nil }
                }
                
                switch overlay {
                case let circle as BDCircleOverlay:     circle.scenicSpot = scenicSpot
                case let polygon as BDPolygonOverlay:   polygon.scenicSpot = scenicSpot
                default:                                break
                }
                if let overlay { overlays.append(overlay) }
            }
            
            if overlays.isNotEmpty {
                /// 开启定时任务轮训随机展示三个Overlay
                self.overlays = overlays
                self._timer()
            }
        }
    }
    
    private func _timer() {
        
        RxSwift.Observable<Int>.interval(.milliseconds(300), scheduler: MainScheduler.instance)
            .withUnretained(self)
            .subscribe(with: self, onNext: { owner, _ in
                owner._auto()
            })
            .disposed(by: rx.disposeBag)
    }
    
    private func _auto() {
        
        let randomOverlays = Array(overlays.shuffled().prefix(3))
        let randomScenicSpots = _convertTo(ScenicSpots: randomOverlays)
        autoAutoPlayingScenicSpot = randomScenicSpots.randomElement()
        
        let randomMarkerNames = randomScenicSpots.compactMap{ $0.markerName }.joined(separator: "、")
        os_log(.info, "随机小景点: %@", randomMarkerNames)
        
        if let showingOverlays = mapView.overlays {
            
            let showingScenicSpots = _convertTo(ScenicSpots: showingOverlays)
            
            if Dollar.xor(showingScenicSpots, randomScenicSpots).isEmpty == true {
                /// 没有改变
                
                return
            }
            
            /// 发生改变
            mapView.removeOverlays(showingOverlays)
            mapView.addOverlays(randomOverlays)
            
            return
        }
        
        /// 第一次添加
        randomOverlays.forEach { overlay in
            switch overlay {
            case let circle as BDCircleOverlay:     if let showingScenicSpost = circle.scenicSpot { autoTourNearestScenicSpots.append(showingScenicSpost) }
            case let polygon as BDPolygonOverlay:   if let showingScenicSpost = polygon.scenicSpot { autoTourNearestScenicSpots.append(showingScenicSpost) }
            default:                                break
            }
        }
        
        mapView.addOverlays(randomOverlays)
    }
    
    private func _convertTo(ScenicSpots overlays: [BMKOverlay]) -> [ScenicSpot] {
        
        var scenicSpots: [ScenicSpot] = []
        overlays.forEach { overlay in
            
            switch overlay {
            case let circle as BDCircleOverlay:     if let scenicSpost = circle.scenicSpot { scenicSpots.append(scenicSpost) }
            case let polygon as BDPolygonOverlay:   if let scenicSpost = polygon.scenicSpot { scenicSpots.append(scenicSpost) }
            default:                                break
            }
        }
        return scenicSpots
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
        case let overlay as BDPolygonOverlay:
            guard let polygonView = BMKPolygonView(polygon: overlay) else { return nil }
            polygonView.lineWidth = 1
            if let autoAutoPlayingScenicSpot, autoAutoPlayingScenicSpot == overlay.scenicSpot {
                polygonView.fillColor = .systemYellow.alpha(0.2)
                polygonView.strokeColor = .systemYellow.alpha(0.5)
            }
            else {
                polygonView.fillColor = .systemGray.alpha(0.2)
                polygonView.strokeColor = .systemGray.alpha(0.5)
            }
            return polygonView
            /// 圆形
        case let overlay as BDCircleOverlay:
            guard let circleView: BMKCircleView = BMKCircleView(circle: overlay) else { return nil }
            circleView.lineWidth = 1
            if let autoAutoPlayingScenicSpot, autoAutoPlayingScenicSpot == overlay.scenicSpot {
                circleView.fillColor = .systemYellow.alpha(0.2)
                circleView.strokeColor = .systemYellow.alpha(0.5)
            }
            else {
                circleView.fillColor = .systemGray.alpha(0.2)
                circleView.strokeColor = .systemGray.alpha(0.5)
            }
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
