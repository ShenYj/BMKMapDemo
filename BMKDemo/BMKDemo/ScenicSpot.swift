//
//  ScenicSpot.swift
//  Tour
//
//  Created by EZen on 2022/5/20.
//

import Foundation
import ObjectMapper

public enum MarkerType: String {
    case sc, ssc, nsc, tag
}


/// 小景点

public struct ScenicSpot: Mappable {
    
    // 自定义字段, 在测算小景点距离时使用, 该字段不应该在业务中使用, 只是计算中途临时记录用来排序的
    var distance: CLLocationDistance = -1
    // 自定义字段, 在自动导览模式下, 进入景点音频有效半径内, 满足播放条件时如果正在播放其他音频, 则展示提示, 用来记录提醒的时间, 防止5分钟内重复提醒
    // 没提醒过的满足条件就提醒, 提醒过的5分钟内不重复提醒
    var attractionsAlertedLatestDate: Date? = nil
    
    /// 小景点 id
    var markerId: String = ""
    /// 小景点名称
    var markerName: String = ""
    var markerEnName: String = ""
    
    /// 小景点类型: 目前只有 `tag` 和 `sc` 两种, 两种类型分别处理聚合
    ///
    /// - `sc`   代表是有耳机可以播放的
    /// - `nsc` 代表关联了内部景区的, 自身也包含音频
    /// - `ssc` 包含子景区的小景点
    /// - `tag` 只展示名称 无耳机
    ///
    var markerType: MarkerType?
    
    /// 耳机图标
    var viewIcon: String = ""
    
    /// 点击耳机时展示的小景点预览图片
    var pictureUrl: String = ""
    
    /// 当 `markerType` 是 `nsc` 时, 这个关联了内部景区的小景点自身的图片
    var insideImg: String?
    
    /// 小景点的坐标
    var baiduCoor: CLLocationCoordinate2D? = nil
    
    /// 自动播放功能的中心点坐标
    var audioCoorBaidu: CLLocationCoordinate2D? = nil
    
    /// 画圆的半径
    var audioRadiu: Double?
    
    /// 城市导览新增字段:
    /// 当当前定位在同一个城市时, 有值, 距离 mark点的距离
    var userToMarDistance: String?
    
    /// 距离排序字段
    /// v 3.7/3.6 城市观光改版新增
    var userToMarDistanceVal: Int64 = -1
    
    
    /// 预览图的版权说明
    var copyright: String?
    
    /// 目前版本忽略
    var audioScopeType: String = ""
    var description: String?
    
    /// v 3.0 新增
    /// 0 依赖半径绘制圆形
    /// 1 依赖多边形区域
    var audioRely: Int = 0
    
    /// 多边形坐标点
    ///
    /// - Note: audioRely == 1 时使用
    ///
    var audioAreaBaidu: [CLLocationCoordinate2D] = []
    
    
    public init?(map: Map) { }
    
    public mutating func mapping(map: Map) {
        markerId            <- map["markerId"]
        markerName          <- map["markerName"]
        markerEnName        <- map["markerEnName"]
        markerType          <- map["markerType"]
        viewIcon            <- map["viewIcon"]
        pictureUrl          <- map["pictureUrl"]
        description         <- map["description"]
        baiduCoor           <- (map["baiduCoor"], SingleCoordinateConvertiable<Array<Double>>())
        audioScopeType      <- map["audioScopeType"]
        audioCoorBaidu      <- (map["audioCoorBaidu"], SingleCoordinateConvertiable<Array<Double>>())
        audioRadiu          <- map["audioRadiu"]
        insideImg           <- map["insideImg"]
    
        copyright           <- map["copyright"]
        audioRely           <- map["audioRely"]
        audioAreaBaidu      <- (map["audioAreaBaidu"], MultiCoordinateConvertiable<Array<Double>>())
        
        userToMarDistance   <- map["userToMarDistance"]
        userToMarDistanceVal <- map["userToMarDistanceVal"]
    }
}

extension ScenicSpot {
    
    /// v3.3 新增, 绘制多边形
    var bdDrawPolygons: Bool { audioRely == 1 && audioAreaBaidu.count > 2 }
}


extension ScenicSpot: Equatable {
    
    public static func == (lhs: ScenicSpot, rhs: ScenicSpot) -> Bool {
        (lhs.markerId == rhs.markerId) && (lhs.markerName == rhs.markerName)
    }
}

extension ScenicSpot: Hashable {
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(markerId)
        hasher.combine(markerName)
    }
}

extension ScenicSpot {
    
    static func updateAlertedDate(target: inout ScenicSpot) {
        target.attractionsAlertedLatestDate = Date()
    }
}

extension ScenicSpot {
    
    var copyrightStatement: String { copyright ?? "" }
}



struct Sub3DModel: Mappable {
    
    var modelName: String = ""
    var modelPic: String = ""
    var modelUrl: String = ""
    
    public init?(map: Map) { }
    
    public mutating func mapping(map: Map) {
        modelName         <- map["modelName"]
        modelPic          <- map["modelPic"]
        modelUrl          <- map["modelUrl"]
    }
}

extension Sub3DModel: Equatable {
    public static func == (lhs: Sub3DModel, rhs: Sub3DModel) -> Bool {
        (lhs.modelName == rhs.modelName)
    }
}



/// 单个坐标点数据
class SingleCoordinateConvertiable<Element>: TransformType {
    
    public typealias Object = CLLocationCoordinate2D
    public typealias JSON = Element
    
    public init() {}
    
    func transformFromJSON(_ value: Any?) -> CLLocationCoordinate2D? {
        
        guard let value = value as? JSON else { return nil }
        
        switch value {
            
        case let value as Array<Double>:
            
            guard let lat = value.first, let lng = value.last else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lng)

        case let value as String:
            
            guard value.contains(",") else { return nil }
            let cooris = value.split(separator: ",").compactMap{ Double($0) }
            guard let lat = cooris.first, let long = cooris.last else  { return nil }
            let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: long)
            return coordinate
            
        case let value as [String]:
            
            guard let lat = value.first?.double(), let lng = value.last?.double() else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lng)
            
        default:
            return nil
        }
    }
    
    func transformToJSON(_ value: CLLocationCoordinate2D?) -> JSON? {
        
        guard let coor = value else { return nil }
        
        let type = Element.self
        switch type {
        case is Array<Double>.Type:     return [coor.latitude, coor.longitude] as? SingleCoordinateConvertiable<Element>.JSON
        case is String.Type:            return "\(coor.latitude),\(coor.longitude)" as? SingleCoordinateConvertiable<Element>.JSON
        case is [String].Type:          return [coor.latitude.string, coor.longitude.string] as? SingleCoordinateConvertiable<Element>.JSON
        default:                        return nil
        }
    }
}

/// 多个坐标点数据 >= 2
class MultiCoordinateConvertiable<Element>: TransformType {
    
    public typealias Object = [CLLocationCoordinate2D]
    public typealias JSON = Element
    
    public init() { }
    
    func transformFromJSON(_ value: Any?) -> [CLLocationCoordinate2D]? {
        
        guard let value = value else { return nil }
        
        switch value {
        case let value as Array<[NSNumber]>:
            
            var coordinates: [CLLocationCoordinate2D] = []
            for (_, arr) in value.enumerated() {
                guard let lat = arr.first, let lng = arr.last else { continue }
                let coor = CLLocationCoordinate2D(latitude: lat.doubleValue, longitude: lng.doubleValue)
                coordinates.append(coor)
            }
            return coordinates
            
        case let value as Array<[Double]>:
            
            var coordinates: [CLLocationCoordinate2D] = []
            for (_, arr) in value.enumerated() {
                guard let lat = arr.first, let lng = arr.last else { continue }
                let coor = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                coordinates.append(coor)
            }
            return coordinates
            
        default:
            return nil
        }
    }
    
    func transformToJSON(_ value: [CLLocationCoordinate2D]?) -> JSON? {
        
        guard let coors = value else { return nil }
        
        let type = Element.self
        switch type {
        case is Array<[Double]>.Type:
            guard let coor1 = coors.first, let coor2 = coors.last else { return nil }
            let coord1Lat = coor1.latitude
            let coor1Lng = coor1.longitude
            let coord2Lat = coor2.latitude
            let coor2Lng = coor2.longitude
            return [[coord1Lat, coor1Lng], [coord2Lat, coor2Lng]] as? SingleCoordinateConvertiable<Element>.JSON
        default:                        return nil
        }
    }
}
