//
//  ExtentionUIColorHexString.swift
//  MeatMarket
//
//  Created by YardenSwisa on 22/04/2020.
//  Copyright © 2020 YardenSwisa. All rights reserved.
//

import UIKit

extension UIColor {

    // Supports 6-char (#RRGGBB) and 8-char (#RRGGBBAA) hex strings.
    public convenience init?(hex: String) {
        guard hex.hasPrefix("#") else { return nil }
        let start = hex.index(hex.startIndex, offsetBy: 1)
        let hexColor = String(hex[start...])
        let scanner = Scanner(string: hexColor)
        var hexNumber: UInt64 = 0
        guard scanner.scanHexInt64(&hexNumber) else { return nil }

        switch hexColor.count {
        case 6:
            let r = CGFloat((hexNumber & 0xff0000) >> 16) / 255
            let g = CGFloat((hexNumber & 0x00ff00) >> 8)  / 255
            let b = CGFloat( hexNumber & 0x0000ff)         / 255
            self.init(red: r, green: g, blue: b, alpha: 1)
        case 8:
            let r = CGFloat((hexNumber & 0xff000000) >> 24) / 255
            let g = CGFloat((hexNumber & 0x00ff0000) >> 16) / 255
            let b = CGFloat((hexNumber & 0x0000ff00) >> 8)  / 255
            let a = CGFloat( hexNumber & 0x000000ff)         / 255
            self.init(red: r, green: g, blue: b, alpha: a)
        default:
            return nil
        }
    }

    // MARK: - App semantic colors (automatic dark/light mode)
    static var appAccent: UIColor {
        UIColor(hex: "#CF5C36") ?? .systemOrange
    }

    static var appBackground: UIColor {
        .systemBackground
    }

    static var appSecondaryBackground: UIColor {
        .secondarySystemBackground
    }

    static var appLabel: UIColor {
        .label
    }

    static var appSecondaryLabel: UIColor {
        .secondaryLabel
    }
}
