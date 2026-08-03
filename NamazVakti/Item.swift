//
//  Item.swift
//  NamazVakti
//
//  Created by Emrah Atalay on 3.08.2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
