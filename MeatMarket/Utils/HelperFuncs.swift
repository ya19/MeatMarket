//
//  HelperFuncs.swift
//  MeatMarket
//  Copyright © 2019 YardenSwisa. All rights reserved.

import UIKit
import SDWebImage
import Firebase

struct HelperFuncs {

    // MARK: - Toast

    static func showToast(message: String, view: UIView) {
        let padding: CGFloat = 16
        let maxWidth = min(view.frame.width - 48, 340)

        let label = UILabel()
        label.text = message
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.82)
        label.layer.cornerRadius = 12
        label.clipsToBounds = true

        let size = label.sizeThatFits(CGSize(width: maxWidth - padding * 2, height: .greatestFiniteMagnitude))
        let labelWidth = min(size.width + padding * 2, maxWidth)
        let labelHeight = size.height + padding
        let posX = (view.frame.width - labelWidth) / 2
        let posY = view.frame.height - labelHeight - 90

        label.frame = CGRect(x: posX, y: posY, width: labelWidth, height: labelHeight)
        label.alpha = 0

        view.addSubview(label)

        UIView.animate(withDuration: 0.3, animations: {
            label.alpha = 1
        }, completion: { _ in
            UIView.animate(withDuration: 0.4, delay: 2.6, options: .curveEaseOut, animations: {
                label.alpha = 0
            }, completion: { _ in
                label.removeFromSuperview()
            })
        })
    }

    // MARK: - Data

    static func getData(from url: URL, completion: @escaping (Data?, URLResponse?, Error?) -> Void) {
        URLSession.shared.dataTask(with: url, completionHandler: completion).resume()
    }

    static func getReadableDate(timeStamp: Double) -> String? {
        let date = Date(timeIntervalSince1970: timeStamp)
        let dateFormatter = DateFormatter()

        if Calendar.current.isDateInTomorrow(date) {
            return "Tomorrow"
        } else if Calendar.current.isDateInYesterday(date) {
            return "Yesterday"
        } else if dateFallsInCurrentWeek(date: date) {
            if Calendar.current.isDateInToday(date) {
                dateFormatter.dateFormat = "dd.MM.yyyy HH:mm"
                return dateFormatter.string(from: date)
            } else {
                dateFormatter.dateFormat = "EEEE"
                return dateFormatter.string(from: date)
            }
        } else {
            dateFormatter.dateFormat = "MMM dd, yyyy"
            return dateFormatter.string(from: date)
        }
    }

    // MARK: - Rating

    static func calculateRecipeRating(ratingsData: DataSnapshot) -> Double {
        guard let ratingsDict = ratingsData.value as? [String: Any], !ratingsDict.isEmpty else {
            return 1.0
        }
        let total = ratingsDict.values.compactMap { $0 as? Double }.reduce(0, +)
        return total / Double(ratingsDict.count)
    }

    // MARK: - Formatting

    static func formatMinutes(_ minutes: Int) -> String {
        if minutes >= 60 {
            let h = minutes / 60
            let m = minutes % 60
            return m == 0 ? "\(h)h" : "\(h)h \(m)m"
        }
        return "\(minutes) min"
    }

    static func dateFallsInCurrentWeek(date: Date) -> Bool {
        let cal = Calendar.current
        return cal.component(.weekOfYear, from: date) == cal.component(.weekOfYear, from: Date())
    }
}
