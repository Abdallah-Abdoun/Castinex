//
//  CastinexModels.swift
//  Castinex
//
//  Created by Abdallah Al Abdoun Almashall on 16.10.25.
//

// Castinex – Data Models (SwiftData + Codable value types)
// Version: 0.1 (MVP)
// Notes:
// - @Model classes are persisted by SwiftData.
// - Complex values (colors, rects, backgrounds, layer kinds, price items, etc.)
//   are stored as Codable structs/enums inside @Model classes.
// - Keep arrays small per entity to simplify migrations.
// - All IDs use UUID for easy cross‑references (e.g., Playlist → Page).

import Foundation
import SwiftUI
import SwiftData

// MARK: - Helpers (Codable Value Types)

public struct CNColor: Codable, Hashable {
    public var r: Double
    public var g: Double
    public var b: Double
    public var a: Double
    public init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }
    public static let black = CNColor(r: 0, g: 0, b: 0, a: 1)
    public static let white = CNColor(r: 1, g: 1, b: 1, a: 1)
}

public struct CNRect: Codable, Hashable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
    public var midX: Double { x + width/2 }
    public var midY: Double { y + height/2 }
}

public enum CNTextAlignment: String, Codable { case leading, center, trailing }

public enum CNBackground: Codable, Hashable {
    case solid(CNColor)
    case gradient(CNColor, CNColor, angle: Double)
    case templateRef(UUID) // reference to Template asset/background
}

public struct CNText: Codable, Hashable {
    public var localized: [String:String]          // e.g. ["ar":"شاورما","de":"Shawarma"]
    public var fontName: String                   // PostScript name
    public var fontSize: Double                   // points
    public var weight: Double                     // 100..900
    public var color: CNColor
    public var alignment: CNTextAlignment
    public init(localized: [String:String], fontName: String, fontSize: Double, weight: Double = 600, color: CNColor = .white, alignment: CNTextAlignment = .center) {
        self.localized = localized
        self.fontName = fontName
        self.fontSize = fontSize
        self.weight = weight
        self.color = color
        self.alignment = alignment
    }
}

public enum CNShapeKind: String, Codable { case rect, roundedRect, circle, line }

public struct CNShape: Codable, Hashable {
    public var kind: CNShapeKind
    public var fill: CNColor?
    public var stroke: CNColor?
    public var lineWidth: Double
    public init(kind: CNShapeKind, fill: CNColor? = nil, stroke: CNColor? = .white, lineWidth: Double = 2) {
        self.kind = kind; self.fill = fill; self.stroke = stroke; self.lineWidth = lineWidth
    }
}

public struct CNPriceItem: Codable, Hashable {
    public var name: [String:String]
    public var desc: [String:String]
    public var price: Decimal
    public init(name: [String:String], desc: [String:String] = [:], price: Decimal) {
        self.name = name; self.desc = desc; self.price = price
    }
}

public struct CNPriceTable: Codable, Hashable {
    public var title: [String:String]
    public var items: [CNPriceItem]
    public init(title: [String:String], items: [CNPriceItem]) {
        self.title = title; self.items = items
    }
}

public enum CNLayerKind: Codable, Hashable {
    case text(CNText)
    case image(assetId: UUID, contentMode: String)  // "fit" or "fill"
    case shape(CNShape)
    case priceTable(CNPriceTable)
}

// MARK: - SwiftData Models (@Model)

@available(iOS 17, *)
@Model
public final class CNProject {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var locales: [String]                 // e.g. ["ar","de","en"]
    public var createdAt: Date
    public var updatedAt: Date

    @Relationship(deleteRule: .cascade) public var pages: [CNPage]
    @Relationship(deleteRule: .cascade) public var assets: [CNAsset]
    @Relationship(deleteRule: .cascade) public var displayGroups: [CNDisplayGroup]

    public var isProOnly: Bool

    public init(name: String, locales: [String] = ["ar","de","en"]) {
        self.id = UUID()
        self.name = name
        self.locales = locales
        self.createdAt = .now
        self.updatedAt = .now
        self.pages = []
        self.assets = []
        self.displayGroups = []
        self.isProOnly = false
    }
}

@available(iOS 17, *)
@Model
public final class CNPage {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var width: Double                     // pixels for render canvas
    public var height: Double
    public var order: Int                        // sort index in project

    // Codable values
    public var backgroundRaw: Data?              // CNBackground (Codable)

    @Relationship(deleteRule: .cascade) public var layers: [CNLayer]

    public init(title: String, size: CGSize, order: Int = 0, background: CNBackground = .solid(.black)) {
        self.id = UUID()
        self.title = title
        self.width = size.width.native
        self.height = size.height.native
        self.order = order
        self.layers = []
        self.backgroundRaw = try? JSONEncoder().encode(background)
    }

    public var background: CNBackground {
        get { (try? JSONDecoder().decode(CNBackground.self, from: backgroundRaw ?? Data())) ?? .solid(.black) }
        set { backgroundRaw = try? JSONEncoder().encode(newValue) }
    }
}

@available(iOS 17, *)
@Model
public final class CNLayer {
    @Attribute(.unique) public var id: UUID

    // Codable values
    public var kindRaw: Data?                    // CNLayerKind (Codable)
    public var frameRaw: Data?                   // CNRect (Codable)

    public var rotation: Double                  // degrees
    public var zIndex: Int
    public var isLocked: Bool
    public var isHidden: Bool

    public init(kind: CNLayerKind, frame: CNRect, zIndex: Int = 0, rotation: Double = 0, isLocked: Bool = false, isHidden: Bool = false) {
        self.id = UUID()
        self.kindRaw = try? JSONEncoder().encode(kind)
        self.frameRaw = try? JSONEncoder().encode(frame)
        self.rotation = rotation
        self.zIndex = zIndex
        self.isLocked = isLocked
        self.isHidden = isHidden
    }

    public var kind: CNLayerKind {
        get { (try? JSONDecoder().decode(CNLayerKind.self, from: kindRaw ?? Data())) ?? .shape(CNShape(kind: .rect, fill: .white)) }
        set { kindRaw = try? JSONEncoder().encode(newValue) }
    }

    public var frame: CNRect {
        get { (try? JSONDecoder().decode(CNRect.self, from: frameRaw ?? Data())) ?? CNRect(x: 0, y: 0, width: 100, height: 100) }
        set { frameRaw = try? JSONEncoder().encode(newValue) }
    }
}

@available(iOS 17, *)
@Model
public final class CNAsset {
    @Attribute(.unique) public var id: UUID
    public var createdAt: Date
    public var filename: String                  // stored in app container (Documents/ or Library/)
    public var kind: String                      // "imageRaster" | "imageVector" | "icon" | "templateBg"
    public var note: String?

    public init(filename: String, kind: String, note: String? = nil) {
        self.id = UUID()
        self.createdAt = .now
        self.filename = filename
        self.kind = kind
        self.note = note
    }
}

@available(iOS 17, *)
@Model
public final class CNDisplayGroup {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var shareCode: String                 // 6–10 chars for pairing (QR)
    @Relationship(deleteRule: .cascade) public var displays: [CNDisplay]
    @Relationship(deleteRule: .cascade) public var playlists: [CNPlaylist]

    public init(name: String, shareCode: String = CNDisplayGroup.generateShareCode()) {
        self.id = UUID()
        self.name = name
        self.shareCode = shareCode
        self.displays = []
        self.playlists = []
    }

    public static func generateShareCode() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8).uppercased()
    }
}

@available(iOS 17, *)
@Model
public final class CNDisplay {
    @Attribute(.unique) public var id: UUID
    public var nickname: String
    public var screenIndex: Int                  // 1..N within group
    public var isActive: Bool
    public var preferredLocale: String?          // e.g. "ar"

    public init(nickname: String, screenIndex: Int, preferredLocale: String? = nil) {
        self.id = UUID()
        self.nickname = nickname
        self.screenIndex = screenIndex
        self.isActive = true
        self.preferredLocale = preferredLocale
    }
}

@available(iOS 17, *)
@Model
public final class CNPlaylist {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var durationSec: Int                  // default duration per item
    public var syncGroupKey: String?             // playlists with the same key flip together
    public var mode: String                      // "split" | "sync" | "mirror"

    public var itemsRaw: Data?                   // [CNPlaylistItem]

    public init(title: String, durationSec: Int = 10, mode: String = "sync", syncGroupKey: String? = nil, items: [CNPlaylistItem] = []) {
        self.id = UUID()
        self.title = title
        self.durationSec = durationSec
        self.mode = mode
        self.syncGroupKey = syncGroupKey
        self.itemsRaw = try? JSONEncoder().encode(items)
    }

    public var items: [CNPlaylistItem] {
        get { (try? JSONDecoder().decode([CNPlaylistItem].self, from: itemsRaw ?? Data())) ?? [] }
        set { itemsRaw = try? JSONEncoder().encode(newValue) }
    }
}

public struct CNPlaylistItem: Codable, Hashable {
    public var pageId: UUID
    public var overrideLocale: String?           // if nil → use display's preferredLocale or project default
    public var targetScreenIndex: Int?           // direct target; nil → any (auto distribution)
    public init(pageId: UUID, overrideLocale: String? = nil, targetScreenIndex: Int? = nil) {
        self.pageId = pageId
        self.overrideLocale = overrideLocale
        self.targetScreenIndex = targetScreenIndex
    }
}

// MARK: - Convenience Defaults

public enum CNDefaults {
    public static let projectLocales = ["ar","de","en"]
    public static let canvasHD = CGSize(width: 1920, height: 1080)
    public static let canvas4K = CGSize(width: 3840, height: 2160)
}

// MARK: - Extensions

private extension CGFloat {
    var native: Double { Double(self) }
}
