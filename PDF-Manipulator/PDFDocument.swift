//
//  PDFDocument.swift
//  PDF-Manipulator
//
//  Created by Abhi Srinivasan on 3/17/26.
//

import Foundation
import SwiftData

@Model
final class PDFDocument {
    var id: UUID
    var name: String
    var dateAdded: Date
    var fileData: Data
    var pageCount: Int
    
    init(name: String, fileData: Data, pageCount: Int) {
        self.id = UUID()
        self.name = name
        self.dateAdded = Date()
        self.fileData = fileData
        self.pageCount = pageCount
    }
}
