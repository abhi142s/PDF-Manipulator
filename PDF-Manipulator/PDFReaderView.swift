//
//  PDFReaderView.swift
//  PDF-Manipulator
//
//  Created by Abhi Srinivasan on 3/17/26.
//

import SwiftUI
import PDFKit

struct PDFReaderView: View {
    let pdfDocument: PDFDocument
    @State private var currentPage: Int = 1
    @State private var pdfKitDocument: PDFKit.PDFDocument?
    @State private var scale: CGFloat = 1.0
    
    var body: some View {
        VStack(spacing: 0) {
            // PDF Viewer
            if let pdfKitDocument = pdfKitDocument {
                PDFKitView(
                    document: pdfKitDocument,
                    currentPage: $currentPage,
                    scale: $scale
                )
            } else {
                ContentUnavailableView(
                    "Unable to Load PDF",
                    systemImage: "doc.text.fill",
                    description: Text("The PDF file could not be loaded.")
                )
            }
            
            // Controls
            controlBar
        }
        .navigationTitle(pdfDocument.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear {
            loadPDF()
        }
    }
    
    private var controlBar: some View {
        HStack {
            // Page Navigation
            Button {
                if currentPage > 1 {
                    currentPage -= 1
                }
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(currentPage <= 1)
            
            Text("Page \(currentPage) of \(pdfDocument.pageCount)")
                .font(.subheadline)
                .frame(minWidth: 120)
            
            Button {
                if currentPage < pdfDocument.pageCount {
                    currentPage += 1
                }
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(currentPage >= pdfDocument.pageCount)
            
            Spacer()
            
            // Zoom Controls
            Button {
                scale = max(0.5, scale - 0.25)
            } label: {
                Image(systemName: "minus.magnifyingglass")
            }
            .disabled(scale <= 0.5)
            
            Text("\(Int(scale * 100))%")
                .font(.subheadline)
                .frame(minWidth: 50)
            
            Button {
                scale = min(3.0, scale + 0.25)
            } label: {
                Image(systemName: "plus.magnifyingglass")
            }
            .disabled(scale >= 3.0)
            
            Button {
                scale = 1.0
            } label: {
                Text("Reset")
            }
        }
        .padding()
        #if os(macOS)
        .background(Color(nsColor: .controlBackgroundColor))
        #else
        .background(Color(uiColor: .secondarySystemBackground))
        #endif
    }
    
    private func loadPDF() {
        pdfKitDocument = PDFKit.PDFDocument(data: pdfDocument.fileData)
    }
}

// PDFKit wrapper for SwiftUI
struct PDFKitView: View {
    let document: PDFKit.PDFDocument
    @Binding var currentPage: Int
    @Binding var scale: CGFloat
    
    var body: some View {
        #if os(macOS)
        PDFKitRepresentable(
            document: document,
            currentPage: $currentPage,
            scale: $scale
        )
        #else
        PDFKitRepresentable(
            document: document,
            currentPage: $currentPage,
            scale: $scale
        )
        #endif
    }
}

#if os(macOS)
struct PDFKitRepresentable: NSViewRepresentable {
    let document: PDFKit.PDFDocument
    @Binding var currentPage: Int
    @Binding var scale: CGFloat
    
    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .vertical
        
        // Set up notification observer for page changes
        NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: pdfView,
            queue: .main
        ) { _ in
            if let currentPDFPage = pdfView.currentPage {
                let pageIndex = document.index(for: currentPDFPage)
                currentPage = pageIndex + 1
            }
        }
        
        return pdfView
    }
    
    func updateNSView(_ pdfView: PDFView, context: Context) {
        // Update page if changed externally
        if let page = document.page(at: currentPage - 1),
           pdfView.currentPage != page {
            pdfView.go(to: page)
        }
        
        // Update scale
        pdfView.scaleFactor = scale
    }
}
#else
struct PDFKitRepresentable: UIViewRepresentable {
    let document: PDFKit.PDFDocument
    @Binding var currentPage: Int
    @Binding var scale: CGFloat
    
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .vertical
        
        // Set up notification observer for page changes
        NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: pdfView,
            queue: .main
        ) { _ in
            if let currentPDFPage = pdfView.currentPage {
                let pageIndex = document.index(for: currentPDFPage)
                currentPage = pageIndex + 1
            }
        }
        
        return pdfView
    }
    
    func updateUIView(_ pdfView: PDFView, context: Context) {
        // Update page if changed externally
        if let page = document.page(at: currentPage - 1),
           pdfView.currentPage != page {
            pdfView.go(to: page)
        }
        
        // Update scale
        pdfView.scaleFactor = scale
    }
}
#endif

#Preview {
    NavigationStack {
        if let samplePDFData = createSamplePDF() {
            let sampleDoc = PDFDocument(
                name: "Sample.pdf",
                fileData: samplePDFData,
                pageCount: 1
            )
            PDFReaderView(pdfDocument: sampleDoc)
        }
    }
}

// Helper function to create a sample PDF for preview
private func createSamplePDF() -> Data? {
    #if os(macOS)
    let pdfMetaData = [
        kCGPDFContextTitle as String: "Sample PDF"
    ]
    
    let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 size
    let data = NSMutableData()
    
    var mediaBox = pageRect
    guard let dataConsumer = CGDataConsumer(data: data as CFMutableData),
          let context = CGContext(
            consumer: dataConsumer,
            mediaBox: &mediaBox,
            pdfMetaData as CFDictionary
          ) else { return nil }
    
    context.beginPDFPage(nil)
    
    let text = "Sample PDF Document" as NSString
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 24)
    ]
    text.draw(at: CGPoint(x: 50, y: 792), withAttributes: attributes)
    
    context.endPDFPage()
    context.closePDF()
    
    return data as Data
    #else
    let pdfMetaData = [
        kCGPDFContextTitle: "Sample PDF"
    ]
    let format = UIGraphicsPDFRendererFormat()
    format.documentInfo = pdfMetaData as [String: Any]
    
    let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 size
    let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
    
    let data = renderer.pdfData { context in
        context.beginPage()
        let text = "Sample PDF Document"
        let attributes = [
            NSAttributedString.Key.font: UIFont.systemFont(ofSize: 24)
        ]
        text.draw(at: CGPoint(x: 50, y: 50), withAttributes: attributes)
    }
    
    return data
    #endif
}
