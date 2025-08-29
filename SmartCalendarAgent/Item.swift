//
//  Item.swift
//  SmartCalendarAgent
//
//  Created by Ayush Puthiyavettle on 8/28/25.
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
