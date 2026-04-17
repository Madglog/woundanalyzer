import Foundation
import UIKit

final class PDFService {

    static let shared = PDFService()

    private init() {}

    // MARK: - A4 Constants

    private let pageWidth: CGFloat = 595.0
    private let pageHeight: CGFloat = 842.0
    private let marginLeft: CGFloat = 50.0
    private let marginRight: CGFloat = 50.0
    private let marginTop: CGFloat = 40.0
    private let marginBottom: CGFloat = 40.0

    private var contentWidth: CGFloat {
        pageWidth - marginLeft - marginRight
    }

    // MARK: - Fonts

    private var titleFont: UIFont { UIFont.boldSystemFont(ofSize: 16) }
    private var subtitleFont: UIFont { UIFont.boldSystemFont(ofSize: 13) }
    private var sectionFont: UIFont { UIFont.boldSystemFont(ofSize: 12) }
    private var bodyFont: UIFont { UIFont.systemFont(ofSize: 10) }
    private var bodyBoldFont: UIFont { UIFont.boldSystemFont(ofSize: 10) }
    private var smallFont: UIFont { UIFont.systemFont(ofSize: 9) }

    // MARK: - Public API

    /// Generates an MLC PDF from the given case and returns the file URL.
    func generatePDF(from mlcCase: MLCCase) throws -> URL {
        let fileName = "MLC_\(mlcCase.serialNo)_\(mlcCase.patientName.replacingOccurrences(of: " ", with: "_")).pdf"
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent(fileName)

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

        let data = renderer.pdfData { context in
            var yPosition: CGFloat = 0

            // --- PAGE 1 ---
            context.beginPage()
            yPosition = marginTop

            // Title
            yPosition = drawCenteredText(
                "ACCIDENT REGISTER CUM WOUND CERTIFICATE",
                font: titleFont, y: yPosition, context: context
            )
            yPosition += 4
            yPosition = drawCenteredText(
                "MEDICO-LEGAL CERTIFICATE",
                font: subtitleFont, y: yPosition, context: context
            )
            yPosition += 2
            yPosition = drawHorizontalLine(y: yPosition, context: context)
            yPosition += 10

            // Serial No & Date
            yPosition = drawRow("Serial No:", value: mlcCase.serialNo, y: yPosition)
            yPosition = drawRow("Date & Time:", value: mlcCase.createdAt.formatted(
                .dateTime.day().month(.wide).year().hour().minute()
            ), y: yPosition)
            yPosition += 8

            // Section: Patient Information
            yPosition = drawSectionHeader("PATIENT INFORMATION", y: yPosition, context: context)
            yPosition = drawRow("Name:", value: mlcCase.patientName, y: yPosition)
            yPosition = drawRow("Age / Sex:", value: "\(mlcCase.patientAge) years / \(mlcCase.patientSex)", y: yPosition)
            yPosition = drawRow("Address:", value: mlcCase.patientAddress, y: yPosition)
            yPosition = drawRow("Identification Mark 1:", value: mlcCase.idMark1, y: yPosition)
            yPosition = drawRow("Identification Mark 2:", value: mlcCase.idMark2, y: yPosition)
            yPosition += 8

            // Section: Brought By
            yPosition = drawSectionHeader("BROUGHT BY", y: yPosition, context: context)
            yPosition = drawRow("Name:", value: mlcCase.broughtByName, y: yPosition)
            yPosition = drawRow("Relation:", value: mlcCase.broughtByRelation, y: yPosition)
            yPosition = drawRow("Address:", value: mlcCase.broughtByAddress, y: yPosition)
            yPosition += 8

            // Section: History
            yPosition = drawSectionHeader("HISTORY", y: yPosition, context: context)
            yPosition = drawWrappedText(mlcCase.history.isEmpty ? "Not provided." : mlcCase.history, y: yPosition)
            yPosition += 8

            // Section: General Condition on Examination
            yPosition = drawSectionHeader("GENERAL CONDITION ON EXAMINATION", y: yPosition, context: context)
            yPosition = drawWrappedText(mlcCase.generalCondition, y: yPosition)
            yPosition += 8

            // Section: Findings / Injuries
            yPosition = drawSectionHeader("FINDINGS / INJURIES NOTED", y: yPosition, context: context)
            yPosition = drawRow("Type of Wound:", value: mlcCase.woundType, y: yPosition)
            yPosition = drawRow("Location:", value: mlcCase.woundLocation, y: yPosition)
            yPosition = drawRow("Dimensions:", value: mlcCase.woundDimensions, y: yPosition)
            yPosition = drawRow("Direction:", value: mlcCase.woundDirection, y: yPosition)
            yPosition = drawRow("Margins / Edges:", value: mlcCase.woundMargins, y: yPosition)
            yPosition = drawRow("Surrounding Area:", value: mlcCase.woundSurroundingArea, y: yPosition)
            yPosition = drawRow("Bleeding:", value: mlcCase.woundBleeding, y: yPosition)
            yPosition += 4

            // Detailed Description
            if !mlcCase.woundDescription.isEmpty {
                yPosition = drawRow("Description:", value: "", y: yPosition)
                yPosition = drawWrappedText(mlcCase.woundDescription, y: yPosition)
            }
            yPosition += 8

            // Check if we need a new page before the image
            if yPosition > pageHeight - marginBottom - 200 {
                context.beginPage()
                yPosition = marginTop
            }

            // Wound Image
            if let imageData = mlcCase.woundImageData, let image = UIImage(data: imageData) {
                yPosition = drawSectionHeader("WOUND PHOTOGRAPH", y: yPosition, context: context)

                let maxImageWidth: CGFloat = contentWidth * 0.6
                let maxImageHeight: CGFloat = 200.0
                let imageSize = calculateFitSize(
                    originalSize: image.size,
                    maxWidth: maxImageWidth,
                    maxHeight: maxImageHeight
                )
                let imageX = marginLeft + (contentWidth - imageSize.width) / 2
                let imageRect = CGRect(x: imageX, y: yPosition, width: imageSize.width, height: imageSize.height)

                // Draw border around image
                let borderRect = imageRect.insetBy(dx: -2, dy: -2)
                UIColor.black.setStroke()
                let borderPath = UIBezierPath(rect: borderRect)
                borderPath.lineWidth = 0.5
                borderPath.stroke()

                image.draw(in: imageRect)
                yPosition += imageSize.height + 12
            }

            // Check if we need a new page before opinion
            if yPosition > pageHeight - marginBottom - 180 {
                context.beginPage()
                yPosition = marginTop
            }

            // Section: Opinion
            yPosition = drawSectionHeader("OPINION", y: yPosition, context: context)
            yPosition = drawRow("Probable Weapon / Mechanism:", value: mlcCase.probableWeapon, y: yPosition)
            yPosition = drawRow("Approximate Age of Injury:", value: mlcCase.ageOfInjury, y: yPosition)
            yPosition = drawRow("IPC Classification:", value: mlcCase.ipcClassification, y: yPosition)

            if !mlcCase.ipcReasoning.isEmpty {
                yPosition += 2
                yPosition = drawRow("Reasoning:", value: "", y: yPosition)
                yPosition = drawWrappedText(mlcCase.ipcReasoning, y: yPosition)
            }
            yPosition += 16

            // Check if we need a new page for signature
            if yPosition > pageHeight - marginBottom - 120 {
                context.beginPage()
                yPosition = marginTop
            }

            // Section: Doctor / Signature
            yPosition = drawHorizontalLine(y: yPosition, context: context)
            yPosition += 12

            // Signature block — right aligned
            let signatureX = pageWidth - marginRight - 220
            let signatureWidth: CGFloat = 220

            let sigLine = "___________________________"
            drawText(sigLine, x: signatureX, y: yPosition, width: signatureWidth, font: bodyFont)
            yPosition += 14

            if !mlcCase.doctorName.isEmpty {
                drawText("Dr. \(mlcCase.doctorName)", x: signatureX, y: yPosition, width: signatureWidth, font: bodyBoldFont)
                yPosition += 14
            }
            if !mlcCase.doctorDesignation.isEmpty {
                drawText(mlcCase.doctorDesignation, x: signatureX, y: yPosition, width: signatureWidth, font: bodyFont)
                yPosition += 14
            }
            if !mlcCase.doctorRegNo.isEmpty {
                drawText("Reg. No.: \(mlcCase.doctorRegNo)", x: signatureX, y: yPosition, width: signatureWidth, font: bodyFont)
                yPosition += 14
            }
            if !mlcCase.doctorHospital.isEmpty {
                drawText(mlcCase.doctorHospital, x: signatureX, y: yPosition, width: signatureWidth, font: bodyFont)
                yPosition += 14
            }

            yPosition += 20

            // Footer
            let footerText = "This certificate is issued at the request of the investigating officer / patient and is based on clinical examination. " +
                "It is subject to confirmation by further investigations if required."
            let footerRect = CGRect(x: marginLeft, y: pageHeight - marginBottom - 30, width: contentWidth, height: 30)
            let footerParagraph = NSMutableParagraphStyle()
            footerParagraph.alignment = .center
            let footerAttrs: [NSAttributedString.Key: Any] = [
                .font: smallFont,
                .foregroundColor: UIColor.darkGray,
                .paragraphStyle: footerParagraph
            ]
            (footerText as NSString).draw(in: footerRect, withAttributes: footerAttrs)
        }

        try data.write(to: fileURL)
        return fileURL
    }

    // MARK: - Drawing Helpers

    @discardableResult
    private func drawCenteredText(_ text: String, font: UIFont, y: CGFloat, context: UIGraphicsPDFRendererContext) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.black,
            .paragraphStyle: paragraph
        ]
        let size = (text as NSString).boundingRect(
            with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin,
            attributes: attrs,
            context: nil
        )
        let rect = CGRect(x: marginLeft, y: y, width: contentWidth, height: size.height)
        (text as NSString).draw(in: rect, withAttributes: attrs)
        return y + size.height
    }

    @discardableResult
    private func drawHorizontalLine(y: CGFloat, context: UIGraphicsPDFRendererContext) -> CGFloat {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: marginLeft, y: y))
        path.addLine(to: CGPoint(x: pageWidth - marginRight, y: y))
        path.lineWidth = 0.5
        UIColor.black.setStroke()
        path.stroke()
        return y + 4
    }

    @discardableResult
    private func drawSectionHeader(_ text: String, y: CGFloat, context: UIGraphicsPDFRendererContext) -> CGFloat {
        // Background bar
        let barRect = CGRect(x: marginLeft, y: y, width: contentWidth, height: 16)
        UIColor(white: 0.9, alpha: 1.0).setFill()
        UIBezierPath(rect: barRect).fill()

        // Section title
        let attrs: [NSAttributedString.Key: Any] = [
            .font: sectionFont,
            .foregroundColor: UIColor.black
        ]
        let textRect = CGRect(x: marginLeft + 6, y: y + 1, width: contentWidth - 12, height: 14)
        (text as NSString).draw(in: textRect, withAttributes: attrs)

        return y + 20
    }

    @discardableResult
    private func drawRow(_ label: String, value: String, y: CGFloat) -> CGFloat {
        let labelWidth: CGFloat = 170
        let valueWidth = contentWidth - labelWidth - 8

        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: bodyBoldFont,
            .foregroundColor: UIColor.black
        ]
        let valueAttrs: [NSAttributedString.Key: Any] = [
            .font: bodyFont,
            .foregroundColor: UIColor.black
        ]

        let valueSize = (value as NSString).boundingRect(
            with: CGSize(width: valueWidth, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin,
            attributes: valueAttrs,
            context: nil
        )

        let rowHeight = max(14, valueSize.height + 2)

        let labelRect = CGRect(x: marginLeft, y: y, width: labelWidth, height: rowHeight)
        (label as NSString).draw(in: labelRect, withAttributes: labelAttrs)

        let valueRect = CGRect(x: marginLeft + labelWidth + 8, y: y, width: valueWidth, height: rowHeight)
        (value as NSString).draw(in: valueRect, withAttributes: valueAttrs)

        return y + rowHeight + 2
    }

    @discardableResult
    private func drawWrappedText(_ text: String, y: CGFloat) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: bodyFont,
            .foregroundColor: UIColor.black
        ]
        let indentedWidth = contentWidth - 16
        let size = (text as NSString).boundingRect(
            with: CGSize(width: indentedWidth, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin,
            attributes: attrs,
            context: nil
        )
        let rect = CGRect(x: marginLeft + 16, y: y, width: indentedWidth, height: size.height)
        (text as NSString).draw(in: rect, withAttributes: attrs)
        return y + size.height + 4
    }

    @discardableResult
    private func drawText(_ text: String, x: CGFloat, y: CGFloat, width: CGFloat, font: UIFont) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.black
        ]
        let size = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin,
            attributes: attrs,
            context: nil
        )
        let rect = CGRect(x: x, y: y, width: width, height: size.height)
        (text as NSString).draw(in: rect, withAttributes: attrs)
        return y + size.height
    }

    private func calculateFitSize(originalSize: CGSize, maxWidth: CGFloat, maxHeight: CGFloat) -> CGSize {
        guard originalSize.width > 0, originalSize.height > 0 else {
            return CGSize(width: maxWidth, height: maxHeight)
        }
        let widthRatio = maxWidth / originalSize.width
        let heightRatio = maxHeight / originalSize.height
        let scale = min(widthRatio, heightRatio)
        return CGSize(
            width: originalSize.width * scale,
            height: originalSize.height * scale
        )
    }
}
