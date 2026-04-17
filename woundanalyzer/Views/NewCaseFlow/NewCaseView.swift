import SwiftUI
import SwiftData
import PhotosUI
import UIKit

// MARK: - NewCaseView (Multi-Step Flow)

struct NewCaseView: View {
    @Environment(\.modelContext) private var modelContext
    var onCancel: (() -> Void)?
    @State private var mlcCase: MLCCase?
    @State private var currentStep = 0
    @State private var analysisResult: WoundAnalysis?
    @State private var isAnalyzing = false
    @State private var analysisError: String?

    // Image state
    @State private var selectedImage: UIImage?
    @State private var photosPickerItem: PhotosPickerItem?
    @State private var showCamera = false

    // PDF / share
    @State private var showShareSheet = false
    @State private var pdfData: Data?

    private let totalSteps = 4
    private let stepTitles = ["Patient", "Capture", "Analysis", "Preview"]
    private let stepIcons = ["person.fill", "camera.fill", "brain.fill", "doc.text.fill"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let activeCase = mlcCase {
                    // Step indicator
                    stepIndicator
                        .padding(.top, 8)
                        .padding(.bottom, 4)

                    // Step content
                    TabView(selection: $currentStep) {
                        // Step 1: Patient Info
                        PatientInfoStep(mlcCase: activeCase)
                            .tag(0)

                        // Step 2: Wound Capture
                        WoundCaptureStep(
                            mlcCase: activeCase,
                            selectedImage: $selectedImage,
                            photosPickerItem: $photosPickerItem,
                            showCamera: $showCamera,
                            isAnalyzing: $isAnalyzing,
                            onAnalyze: { analyzeWound(activeCase) }
                        )
                        .tag(1)

                        // Step 3: Analysis Results
                        AnalysisResultsStep(
                            mlcCase: activeCase,
                            analysis: $analysisResult,
                            isAnalyzing: isAnalyzing,
                            analysisError: analysisError,
                            selectedImage: selectedImage
                        )
                        .tag(2)

                        // Step 4: MLC Preview
                        MLCPreviewStep(
                            mlcCase: activeCase,
                            selectedImage: selectedImage,
                            onGeneratePDF: { generatePDF(for: activeCase) }
                        )
                        .tag(3)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .animation(.easeInOut(duration: 0.3), value: currentStep)

                    // Navigation bar
                    navigationBar
                } else {
                    loadingState
                }
            }
            .background(Color.mlcBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        onCancel?()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                            Text("Close")
                                .font(.system(size: 15, weight: .medium))
                        }
                        .foregroundColor(.mlcTextSecondary)
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text(currentStep < totalSteps ? stepTitles[currentStep] : "")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.mlcNavy)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.mlcBlue)
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraView(image: $selectedImage)
            }
            .sheet(isPresented: $showShareSheet) {
                if let data = pdfData {
                    ShareSheet(activityItems: [data])
                }
            }
            .onChange(of: photosPickerItem) { _, newItem in
                loadPhoto(from: newItem)
            }
            .onAppear {
                if mlcCase == nil {
                    let newCase = MLCCase()
                    modelContext.insert(newCase)
                    mlcCase = newCase
                }
            }
        }
    }

    // MARK: - Step Indicator

    private var stepIndicator: some View {
        HStack(spacing: 0) {
            ForEach(0..<totalSteps, id: \.self) { step in
                HStack(spacing: 0) {
                    // Step circle
                    ZStack {
                        Circle()
                            .fill(stepCircleColor(for: step))
                            .frame(width: 32, height: 32)

                        if step < currentStep {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                        } else {
                            Image(systemName: stepIcons[step])
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(step == currentStep ? .white : .mlcTextSecondary)
                        }
                    }

                    // Connector line
                    if step < totalSteps - 1 {
                        Rectangle()
                            .fill(step < currentStep ? Color.mlcBlue : Color.mlcTextSecondary.opacity(0.2))
                            .frame(height: 2)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.horizontal, 28)
    }

    private func stepCircleColor(for step: Int) -> some ShapeStyle {
        if step < currentStep {
            return AnyShapeStyle(Color.mlcGreen)
        } else if step == currentStep {
            return AnyShapeStyle(LinearGradient.mlcPrimary)
        } else {
            return AnyShapeStyle(Color.mlcTextSecondary.opacity(0.15))
        }
    }

    // MARK: - Navigation Bar

    private var navigationBar: some View {
        HStack(spacing: 14) {
            // Back button
            if currentStep > 0 {
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    withAnimation(.spring(response: 0.35)) {
                        currentStep -= 1
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                        Text("Back")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundColor(.mlcBlue)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(Color.mlcLightBlue)
                    )
                }
            }

            Spacer()

            // Next / Finish button
            if currentStep < totalSteps - 1 {
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    withAnimation(.spring(response: 0.35)) {
                        currentStep += 1
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(nextButtonTitle)
                            .font(.system(size: 15, weight: .semibold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(canAdvance ? LinearGradient.mlcPrimary : LinearGradient(colors: [.gray.opacity(0.4)], startPoint: .leading, endPoint: .trailing))
                    )
                    .shadow(color: canAdvance ? Color.mlcBlue.opacity(0.25) : .clear, radius: 6, x: 0, y: 3)
                }
                .disabled(!canAdvance)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: -4)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var nextButtonTitle: String {
        switch currentStep {
        case 0: return "Capture"
        case 1: return "Results"
        case 2: return "Preview"
        default: return "Next"
        }
    }

    private var canAdvance: Bool {
        guard let mlcCase else { return false }
        switch currentStep {
        case 0:
            return !mlcCase.patientName.trimmingCharacters(in: .whitespaces).isEmpty && mlcCase.patientAge > 0
        case 1:
            return selectedImage != nil
        case 2:
            return analysisResult != nil
        default:
            return true
        }
    }

    // MARK: - Loading State

    private var loadingState: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(LinearGradient.mlcPrimary)
            Text("Preparing New Case...")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.mlcTextSecondary)
            ProgressView()
                .tint(.mlcBlue)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.mlcBackground)
    }

    // MARK: - Photo Loading

    private func loadPhoto(from item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                await MainActor.run {
                    selectedImage = uiImage
                    mlcCase?.woundImageData = uiImage.jpegData(compressionQuality: 0.85)
                }
            }
        }
    }

    // MARK: - Analyze Wound

    private func analyzeWound(_ mlcCase: MLCCase) {
        guard let image = selectedImage,
              let jpegData = image.jpegData(compressionQuality: 0.8) else { return }

        isAnalyzing = true
        analysisError = nil

        // Move to analysis step
        withAnimation(.spring(response: 0.35)) {
            currentStep = 2
        }

        Task {
            do {
                let result = try await GeminiService.shared.analyzeWound(imageData: jpegData)

                await MainActor.run {
                    analysisResult = result
                    isAnalyzing = false

                    // Populate the case
                    mlcCase.woundType = result.woundType
                    mlcCase.woundLocation = result.anatomicalLocation
                    mlcCase.woundDescription = result.detailedDescription
                    mlcCase.woundMargins = result.edgesDescription
                    mlcCase.woundSurroundingArea = result.surroundingArea
                    mlcCase.woundBleeding = result.bleedingStatus
                    mlcCase.probableWeapon = result.probableWeapon
                    mlcCase.ageOfInjury = result.ageOfWound
                    mlcCase.ipcClassification = result.ipcClassification
                    mlcCase.ipcReasoning = result.ipcReasoning
                    mlcCase.status = .completed

                    let notification = UINotificationFeedbackGenerator()
                    notification.notificationOccurred(.success)
                }
            } catch {
                await MainActor.run {
                    isAnalyzing = false
                    analysisError = error.localizedDescription

                    let notification = UINotificationFeedbackGenerator()
                    notification.notificationOccurred(.error)
                }
            }
        }
    }

    // MARK: - Generate PDF

    private func generatePDF(for mlcCase: MLCCase) {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4
        let margin: CGFloat = 50

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let data = renderer.pdfData { context in
            context.beginPage()

            let titleFont = UIFont.boldSystemFont(ofSize: 20)
            let headingFont = UIFont.boldSystemFont(ofSize: 14)
            let bodyFont = UIFont.systemFont(ofSize: 12)
            let smallFont = UIFont.systemFont(ofSize: 10)

            let titleColor = UIColor(Color.mlcNavy)
            let bodyColor = UIColor.darkGray

            var y = margin

            // Title
            let title = "MEDICO-LEGAL CERTIFICATE"
            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: titleFont,
                .foregroundColor: titleColor
            ]
            let titleSize = (title as NSString).size(withAttributes: titleAttr)
            (title as NSString).draw(
                at: CGPoint(x: (pageRect.width - titleSize.width) / 2, y: y),
                withAttributes: titleAttr
            )
            y += titleSize.height + 8

            // Serial and date line
            let serialLine = "Serial No: \(mlcCase.serialNo)    |    Date: \(mlcCase.createdAt.formatted(date: .abbreviated, time: .shortened))"
            let serialAttr: [NSAttributedString.Key: Any] = [.font: smallFont, .foregroundColor: UIColor.gray]
            let serialSize = (serialLine as NSString).size(withAttributes: serialAttr)
            (serialLine as NSString).draw(
                at: CGPoint(x: (pageRect.width - serialSize.width) / 2, y: y),
                withAttributes: serialAttr
            )
            y += serialSize.height + 20

            // Divider
            let dividerPath = UIBezierPath()
            dividerPath.move(to: CGPoint(x: margin, y: y))
            dividerPath.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
            UIColor.lightGray.setStroke()
            dividerPath.lineWidth = 0.5
            dividerPath.stroke()
            y += 16

            func drawSection(title: String, fields: [(String, String)]) {
                // Section heading
                let headAttr: [NSAttributedString.Key: Any] = [
                    .font: headingFont,
                    .foregroundColor: titleColor
                ]
                (title as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: headAttr)
                y += 22

                let fieldLabelAttr: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 11),
                    .foregroundColor: UIColor.darkGray
                ]
                let fieldValueAttr: [NSAttributedString.Key: Any] = [
                    .font: bodyFont,
                    .foregroundColor: bodyColor
                ]

                for (label, value) in fields {
                    let labelText = "\(label): "
                    let fullText = "\(labelText)\(value)"
                    let textWidth = pageRect.width - 2 * margin

                    let attributedStr = NSMutableAttributedString(string: fullText)
                    attributedStr.addAttributes(fieldLabelAttr, range: NSRange(location: 0, length: labelText.count))
                    attributedStr.addAttributes(fieldValueAttr, range: NSRange(location: labelText.count, length: value.count))

                    let textRect = CGRect(x: margin, y: y, width: textWidth, height: 200)
                    let boundingRect = attributedStr.boundingRect(with: CGSize(width: textWidth, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil)

                    // Check page break
                    if y + boundingRect.height > pageRect.height - margin {
                        context.beginPage()
                        y = margin
                    }

                    attributedStr.draw(in: textRect)
                    y += boundingRect.height + 6
                }
                y += 10
            }

            drawSection(title: "PATIENT INFORMATION", fields: [
                ("Name", mlcCase.patientName),
                ("Age / Sex", "\(mlcCase.patientAge) years / \(mlcCase.patientSex)"),
                ("Address", mlcCase.patientAddress),
                ("Identification Mark 1", mlcCase.idMark1),
                ("Identification Mark 2", mlcCase.idMark2)
            ])

            drawSection(title: "BROUGHT BY", fields: [
                ("Name", mlcCase.broughtByName),
                ("Relation", mlcCase.broughtByRelation),
                ("Address", mlcCase.broughtByAddress)
            ])

            drawSection(title: "HISTORY", fields: [
                ("History", mlcCase.history),
                ("General Condition", mlcCase.generalCondition)
            ])

            drawSection(title: "WOUND FINDINGS", fields: [
                ("Type of Wound", mlcCase.woundType),
                ("Location", mlcCase.woundLocation),
                ("Description", mlcCase.woundDescription),
                ("Margins / Edges", mlcCase.woundMargins),
                ("Surrounding Area", mlcCase.woundSurroundingArea),
                ("Bleeding", mlcCase.woundBleeding)
            ])

            drawSection(title: "OPINION", fields: [
                ("Probable Weapon", mlcCase.probableWeapon),
                ("Age of Injury", mlcCase.ageOfInjury),
                ("IPC Classification", mlcCase.ipcClassification),
                ("IPC Reasoning", mlcCase.ipcReasoning)
            ])

            // Doctor signature area
            y += 30
            if y + 80 > pageRect.height - margin {
                context.beginPage()
                y = margin
            }

            let sigFields = [
                "Dr. \(mlcCase.doctorName.isEmpty ? "________________" : mlcCase.doctorName)",
                mlcCase.doctorDesignation.isEmpty ? "Designation: ________________" : mlcCase.doctorDesignation,
                mlcCase.doctorRegNo.isEmpty ? "Reg. No: ________________" : "Reg. No: \(mlcCase.doctorRegNo)",
                mlcCase.doctorHospital.isEmpty ? "Hospital: ________________" : mlcCase.doctorHospital
            ]

            let sigAttr: [NSAttributedString.Key: Any] = [.font: bodyFont, .foregroundColor: bodyColor]
            for line in sigFields {
                (line as NSString).draw(at: CGPoint(x: pageRect.width - margin - 250, y: y), withAttributes: sigAttr)
                y += 18
            }
        }

        self.pdfData = data
        self.showShareSheet = true
    }
}

// MARK: - Step 1: Patient Information

struct PatientInfoStep: View {
    @Bindable var mlcCase: MLCCase
    @State private var ageText = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Patient Details
                VStack(alignment: .leading, spacing: 16) {
                    SectionHeader(title: "Patient Details", icon: "person.text.rectangle")

                    VStack(spacing: 14) {
                        FormField(icon: "person.fill", label: "Full Name", text: $mlcCase.patientName, placeholder: "Enter patient's full name")

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Age")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.mlcTextSecondary)
                                HStack(spacing: 8) {
                                    Image(systemName: "number")
                                        .font(.system(size: 14))
                                        .foregroundColor(.mlcBlue)
                                        .frame(width: 20)
                                    TextField("Age", text: $ageText)
                                        .keyboardType(.numberPad)
                                        .font(.system(size: 16))
                                        .onChange(of: ageText) { _, newValue in
                                            mlcCase.patientAge = Int(newValue) ?? 0
                                        }
                                }
                                Divider()
                            }
                            .frame(maxWidth: 100)

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Sex")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.mlcTextSecondary)
                                Picker("Sex", selection: $mlcCase.patientSex) {
                                    Text("Male").tag("Male")
                                    Text("Female").tag("Female")
                                    Text("Other").tag("Other")
                                }
                                .pickerStyle(.segmented)
                            }
                        }

                        FormField(icon: "house.fill", label: "Address", text: $mlcCase.patientAddress, placeholder: "Enter complete address", axis: .vertical)

                        FormField(icon: "person.fill.viewfinder", label: "Identification Mark 1", text: $mlcCase.idMark1, placeholder: "e.g., Mole on left cheek")

                        FormField(icon: "person.fill.viewfinder", label: "Identification Mark 2", text: $mlcCase.idMark2, placeholder: "e.g., Scar on right forearm")
                    }
                }
                .cardStyle()
                .padding(.horizontal, 20)

                // Brought By
                VStack(alignment: .leading, spacing: 16) {
                    SectionHeader(title: "Brought By", icon: "person.2.fill")

                    VStack(spacing: 14) {
                        FormField(icon: "person.fill", label: "Name", text: $mlcCase.broughtByName, placeholder: "Name of the person")
                        FormField(icon: "heart.fill", label: "Relation to Patient", text: $mlcCase.broughtByRelation, placeholder: "e.g., Father, Spouse, Friend")
                        FormField(icon: "house.fill", label: "Address", text: $mlcCase.broughtByAddress, placeholder: "Enter complete address", axis: .vertical)
                    }
                }
                .cardStyle()
                .padding(.horizontal, 20)

                // Clinical History
                VStack(alignment: .leading, spacing: 16) {
                    SectionHeader(title: "Clinical History", icon: "stethoscope")

                    VStack(alignment: .leading, spacing: 6) {
                        Text("History of Present Illness / Injury")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.mlcTextSecondary)

                        TextEditor(text: $mlcCase.history)
                            .font(.system(size: 16))
                            .frame(minHeight: 100)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.mlcLightBlue.opacity(0.5))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.mlcBlue.opacity(0.2), lineWidth: 1)
                            )
                            .overlay(alignment: .topLeading) {
                                if mlcCase.history.isEmpty {
                                    Text("Describe how the injury occurred...")
                                        .font(.system(size: 16))
                                        .foregroundColor(.mlcTextSecondary.opacity(0.5))
                                        .padding(.horizontal, 16)
                                        .padding(.top, 20)
                                        .allowsHitTesting(false)
                                }
                            }
                    }
                }
                .cardStyle()
                .padding(.horizontal, 20)

                Spacer(minLength: 80)
            }
            .padding(.top, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if mlcCase.patientAge > 0 { ageText = "\(mlcCase.patientAge)" }
        }
    }
}

// MARK: - Step 2: Wound Capture

struct WoundCaptureStep: View {
    @Bindable var mlcCase: MLCCase
    @Binding var selectedImage: UIImage?
    @Binding var photosPickerItem: PhotosPickerItem?
    @Binding var showCamera: Bool
    @Binding var isAnalyzing: Bool
    var onAnalyze: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Image area
                imageArea
                    .padding(.horizontal, 20)

                // Action buttons
                HStack(spacing: 14) {
                    Button {
                        let impact = UIImpactFeedbackGenerator(style: .medium)
                        impact.impactOccurred()
                        showCamera = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Take Photo")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(LinearGradient.mlcPrimary)
                        .cornerRadius(12)
                        .shadow(color: Color.mlcBlue.opacity(0.25), radius: 6, x: 0, y: 3)
                    }

                    PhotosPicker(selection: $photosPickerItem, matching: .images) {
                        HStack(spacing: 8) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Gallery")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundColor(.mlcBlue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.mlcBlue, lineWidth: 1.5)
                                .background(Color.mlcLightBlue.cornerRadius(12))
                        )
                    }
                }
                .padding(.horizontal, 20)

                // Quality indicators
                if let image = selectedImage {
                    imageQualityCard(image: image)
                        .padding(.horizontal, 20)
                }

                // Analyze button
                if selectedImage != nil {
                    Button {
                        onAnalyze()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "brain")
                                .font(.system(size: 18, weight: .semibold))
                            Text("Analyze with AI")
                                .font(.system(size: 17, weight: .bold))
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.system(size: 16))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [Color.mlcGreen, Color(red: 0.15, green: 0.55, blue: 0.35)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: Color.mlcGreen.opacity(0.35), radius: 10, x: 0, y: 4)
                    }
                    .disabled(isAnalyzing)
                    .buttonStyle(ScaleButtonStyle())
                    .padding(.horizontal, 20)
                }

                Spacer(minLength: 80)
            }
            .padding(.top, 12)
        }
    }

    // MARK: - Image Area

    private var imageArea: some View {
        Group {
            if let image = selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 280)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .overlay(alignment: .topTrailing) {
                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                selectedImage = nil
                                photosPickerItem = nil
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(.white, .black.opacity(0.5))
                                .padding(10)
                        }
                    }
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
            } else {
                // Placeholder
                VStack(spacing: 18) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 52, weight: .ultraLight))
                        .foregroundStyle(LinearGradient.mlcPrimary)

                    Text("Capture Wound Image")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.mlcNavy)

                    Text("Take a clear, well-lit photograph\nof the wound for AI analysis")
                        .font(.system(size: 14))
                        .foregroundColor(.mlcTextSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 260)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.mlcLightBlue.opacity(0.4))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            style: StrokeStyle(lineWidth: 2, dash: [10, 6])
                        )
                        .foregroundColor(.mlcBlue.opacity(0.3))
                )
            }
        }
        .animation(.spring(response: 0.4), value: selectedImage != nil)
    }

    private func imageQualityCard(image: UIImage) -> some View {
        HStack(spacing: 16) {
            qualityMetric(
                icon: "ruler",
                label: "Resolution",
                value: "\(Int(image.size.width))x\(Int(image.size.height))"
            )

            Divider().frame(height: 30)

            qualityMetric(
                icon: "doc.fill",
                label: "Size",
                value: formatBytes(image.jpegData(compressionQuality: 0.85)?.count ?? 0)
            )

            Divider().frame(height: 30)

            qualityMetric(
                icon: "checkmark.circle.fill",
                label: "Quality",
                value: image.size.width >= 1000 ? "Good" : "Low",
                valueColor: image.size.width >= 1000 ? .mlcGreen : .mlcAmber
            )
        }
        .cardStyle()
    }

    private func qualityMetric(icon: String, label: String, value: String, valueColor: Color = .mlcNavy) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.mlcBlue)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(valueColor)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.mlcTextSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func formatBytes(_ bytes: Int) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        if bytes < 1024 * 1024 { return "\(bytes / 1024) KB" }
        return String(format: "%.1f MB", Double(bytes) / (1024 * 1024))
    }
}

// MARK: - Step 3: Analysis Results

struct AnalysisResultsStep: View {
    @Bindable var mlcCase: MLCCase
    @Binding var analysis: WoundAnalysis?
    let isAnalyzing: Bool
    let analysisError: String?
    let selectedImage: UIImage?

    @State private var editingField: EditableField?

    enum EditableField: String, Identifiable {
        case woundType, location, edges, bleeding, weapon, age, description, ipc

        var id: String { rawValue }

        var title: String {
            switch self {
            case .woundType: return "Wound Type"
            case .location: return "Anatomical Location"
            case .edges: return "Edges / Margins"
            case .bleeding: return "Bleeding Status"
            case .weapon: return "Probable Weapon"
            case .age: return "Age of Wound"
            case .description: return "Detailed Description"
            case .ipc: return "IPC Classification"
            }
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                if isAnalyzing {
                    shimmerLoadingState
                } else if let error = analysisError {
                    errorState(error)
                } else if let result = analysis {
                    analysisContent(result)
                } else {
                    waitingState
                }

                Spacer(minLength: 80)
            }
            .padding(.top, 12)
        }
        .sheet(item: $editingField) { field in
            EditFieldSheet(
                field: field,
                mlcCase: mlcCase,
                analysis: $analysis
            )
        }
    }

    // MARK: - Analysis Content

    @ViewBuilder
    private func analysisContent(_ result: WoundAnalysis) -> some View {
        // Wound image
        if let image = selectedImage {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(height: 180)
                .frame(maxWidth: .infinity)
                .clipped()
                .cornerRadius(14)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                .padding(.horizontal, 20)
        }

        // Metric grid
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12)
        ], spacing: 12) {
            metricCard(
                icon: "bandage.fill",
                title: "Wound Type",
                value: result.woundType,
                badge: result.woundTypeConfidence,
                badgeColor: confidenceColor(result.woundTypeConfidence),
                field: .woundType
            )

            metricCard(
                icon: "figure.stand",
                title: "Location",
                value: result.anatomicalLocation,
                field: .location
            )

            metricCard(
                icon: "circle.lefthalf.filled",
                title: "Edges",
                value: result.edgesDescription,
                field: .edges
            )

            metricCard(
                icon: "drop.fill",
                title: "Bleeding",
                value: result.bleedingStatus,
                field: .bleeding
            )

            metricCard(
                icon: "hammer.fill",
                title: "Weapon",
                value: result.probableWeapon,
                field: .weapon
            )

            metricCard(
                icon: "clock.fill",
                title: "Age",
                value: result.ageOfWound,
                field: .age
            )
        }
        .padding(.horizontal, 20)

        // Detailed Description card
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Detailed Description", icon: "doc.text.fill")
                Spacer()
                editButton(.description)
            }

            Text(result.detailedDescription)
                .font(.system(size: 14))
                .foregroundColor(.mlcNavy.opacity(0.85))
                .lineSpacing(3)
        }
        .padding(16)
        .background(
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color.mlcAmber)
                    .frame(width: 4)
                Color.white
            }
        )
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
        .padding(.horizontal, 20)

        // IPC Classification card
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "IPC Classification", icon: "scale.3d")
                Spacer()
                editButton(.ipc)
            }

            Text(result.ipcClassification)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.mlcRed)

            Text(result.ipcReasoning)
                .font(.system(size: 14))
                .foregroundColor(.mlcNavy.opacity(0.85))
                .lineSpacing(3)
        }
        .padding(16)
        .background(
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color.mlcRed)
                    .frame(width: 4)
                Color.white
            }
        )
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
        .padding(.horizontal, 20)
    }

    private func metricCard(icon: String, title: String, value: String, badge: String? = nil, badgeColor: Color = .mlcGreen, field: EditableField) -> some View {
        Button {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            editingField = field
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.mlcBlue)
                    Spacer()
                    if let badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(badgeColor)
                            .cornerRadius(4)
                    }
                    Image(systemName: "pencil")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.mlcTextSecondary.opacity(0.5))
                }

                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.mlcTextSecondary)

                Text(value)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.mlcNavy)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            .cardStyle(padding: 12)
        }
        .buttonStyle(.plain)
    }

    private func editButton(_ field: EditableField) -> some View {
        Button {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            editingField = field
        } label: {
            Image(systemName: "pencil.circle.fill")
                .font(.system(size: 20))
                .foregroundColor(.mlcBlue.opacity(0.6))
        }
    }

    private func confidenceColor(_ confidence: String) -> Color {
        switch confidence.lowercased() {
        case "high": return .mlcGreen
        case "medium": return .mlcAmber
        default: return .mlcRed
        }
    }

    // MARK: - Shimmer Loading

    private var shimmerLoadingState: some View {
        VStack(spacing: 18) {
            // Animated brain icon
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.mlcLightBlue)
                        .frame(width: 80, height: 80)

                    Image(systemName: "brain")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(LinearGradient.mlcPrimary)
                        .symbolEffect(.pulse)
                }

                Text("Analyzing Wound...")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.mlcNavy)

                Text("AI is examining the wound photograph")
                    .font(.system(size: 14))
                    .foregroundColor(.mlcTextSecondary)

                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.mlcBlue)
                    .scaleEffect(1.2)
                    .padding(.top, 8)
            }
            .padding(.vertical, 30)

            // Shimmer placeholders
            ForEach(0..<3, id: \.self) { _ in
                ShimmerBlock()
                    .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Error State

    private func errorState(_ error: String) -> some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.mlcRed.opacity(0.1))
                    .frame(width: 80, height: 80)

                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(.mlcRed)
            }

            Text("Analysis Failed")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.mlcNavy)

            Text(error)
                .font(.system(size: 14))
                .foregroundColor(.mlcTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding(.vertical, 40)
    }

    // MARK: - Waiting State

    private var waitingState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.mlcLightBlue)
                    .frame(width: 80, height: 80)

                Image(systemName: "wand.and.stars")
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(LinearGradient.mlcPrimary)
            }

            Text("Ready to Analyze")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.mlcNavy)

            Text("Go back to capture a wound image\nand tap 'Analyze with AI'")
                .font(.system(size: 14))
                .foregroundColor(.mlcTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
        }
        .padding(.vertical, 60)
    }
}

// MARK: - Edit Field Sheet

struct EditFieldSheet: View {
    let field: AnalysisResultsStep.EditableField
    @Bindable var mlcCase: MLCCase
    @Binding var analysis: WoundAnalysis?
    @Environment(\.dismiss) private var dismiss
    @State private var editText = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Edit \(field.title)")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.mlcNavy)
                    .padding(.top)

                TextEditor(text: $editText)
                    .font(.system(size: 16))
                    .padding(12)
                    .frame(minHeight: 150)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.mlcLightBlue.opacity(0.4))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.mlcBlue.opacity(0.2), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)

                Spacer()
            }
            .background(Color.mlcBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveEdit()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear { loadCurrentValue() }
    }

    private func loadCurrentValue() {
        guard let result = analysis else { return }
        switch field {
        case .woundType: editText = result.woundType
        case .location: editText = result.anatomicalLocation
        case .edges: editText = result.edgesDescription
        case .bleeding: editText = result.bleedingStatus
        case .weapon: editText = result.probableWeapon
        case .age: editText = result.ageOfWound
        case .description: editText = result.detailedDescription
        case .ipc: editText = result.ipcClassification
        }
    }

    private func saveEdit() {
        switch field {
        case .woundType:
            analysis?.woundType = editText
            mlcCase.woundType = editText
        case .location:
            analysis?.anatomicalLocation = editText
            mlcCase.woundLocation = editText
        case .edges:
            analysis?.edgesDescription = editText
            mlcCase.woundMargins = editText
        case .bleeding:
            analysis?.bleedingStatus = editText
            mlcCase.woundBleeding = editText
        case .weapon:
            analysis?.probableWeapon = editText
            mlcCase.probableWeapon = editText
        case .age:
            analysis?.ageOfWound = editText
            mlcCase.ageOfInjury = editText
        case .description:
            analysis?.detailedDescription = editText
            mlcCase.woundDescription = editText
        case .ipc:
            analysis?.ipcClassification = editText
            mlcCase.ipcClassification = editText
        }
    }
}

// MARK: - Step 4: MLC Preview

struct MLCPreviewStep: View {
    let mlcCase: MLCCase
    let selectedImage: UIImage?
    var onGeneratePDF: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // Certificate header
                certificateHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                // Content sections
                VStack(spacing: 16) {
                    previewSection(title: "Patient Information", icon: "person.fill", fields: [
                        ("Name", mlcCase.patientName),
                        ("Age / Sex", "\(mlcCase.patientAge) years / \(mlcCase.patientSex)"),
                        ("Address", mlcCase.patientAddress),
                        ("ID Mark 1", mlcCase.idMark1),
                        ("ID Mark 2", mlcCase.idMark2)
                    ])

                    previewSection(title: "Brought By", icon: "person.2.fill", fields: [
                        ("Name", mlcCase.broughtByName),
                        ("Relation", mlcCase.broughtByRelation),
                        ("Address", mlcCase.broughtByAddress)
                    ])

                    previewSection(title: "History & Condition", icon: "stethoscope", fields: [
                        ("History", mlcCase.history),
                        ("General Condition", mlcCase.generalCondition)
                    ])

                    // Wound image
                    if let image = selectedImage {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Wound Photograph", icon: "camera.fill")
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 180)
                                .cornerRadius(10)
                                .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
                        }
                        .cardStyle()
                        .padding(.horizontal, 20)
                    }

                    previewSection(title: "Wound Findings", icon: "bandage.fill", fields: [
                        ("Type", mlcCase.woundType),
                        ("Location", mlcCase.woundLocation),
                        ("Description", mlcCase.woundDescription),
                        ("Margins", mlcCase.woundMargins),
                        ("Surrounding Area", mlcCase.woundSurroundingArea),
                        ("Bleeding", mlcCase.woundBleeding)
                    ])

                    previewSection(title: "Opinion", icon: "scale.3d", fields: [
                        ("Probable Weapon", mlcCase.probableWeapon),
                        ("Age of Injury", mlcCase.ageOfInjury),
                        ("IPC Classification", mlcCase.ipcClassification),
                        ("IPC Reasoning", mlcCase.ipcReasoning)
                    ])

                    // Generate PDF button
                    Button {
                        onGeneratePDF()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.richtext")
                                .font(.system(size: 18, weight: .semibold))
                            Text("Generate PDF & Share")
                                .font(.system(size: 17, weight: .bold))
                            Spacer()
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [Color.mlcGreen, Color(red: 0.15, green: 0.55, blue: 0.35)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: Color.mlcGreen.opacity(0.35), radius: 10, x: 0, y: 4)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .padding(.horizontal, 20)
                }
                .padding(.top, 16)

                Spacer(minLength: 100)
            }
        }
    }

    // MARK: - Certificate Header

    private var certificateHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Spacer()
                VStack(spacing: 6) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.mlcNavy)

                    Text("MEDICO-LEGAL CERTIFICATE")
                        .font(.system(size: 18, weight: .heavy, design: .serif))
                        .foregroundColor(.mlcNavy)
                        .tracking(1.5)

                    Rectangle()
                        .fill(Color.mlcNavy)
                        .frame(width: 60, height: 2)

                    Text("Serial No: \(mlcCase.serialNo)")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(.mlcTextSecondary)

                    Text("Date: \(mlcCase.createdAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.system(size: 11))
                        .foregroundColor(.mlcTextSecondary)
                }
                Spacer()
            }
            .padding(.vertical, 20)
        }
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.mlcNavy.opacity(0.15), lineWidth: 1)
        )
    }

    private func previewSection(title: String, icon: String, fields: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title, icon: icon)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(fields, id: \.0) { label, value in
                    if !value.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Text(label + ":")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.mlcTextSecondary)
                                .frame(width: 100, alignment: .trailing)

                            Text(value)
                                .font(.system(size: 14))
                                .foregroundColor(.mlcNavy)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
        .cardStyle()
        .padding(.horizontal, 20)
    }
}

// MARK: - Shimmer Block

struct ShimmerBlock: View {
    @State private var shimmer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.mlcTextSecondary.opacity(0.08))
                .frame(height: 16)
                .frame(maxWidth: .infinity)
                .overlay(
                    GeometryReader { geo in
                        LinearGradient(
                            colors: [.clear, .white.opacity(0.3), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width * 0.4)
                        .offset(x: shimmer ? geo.size.width : -geo.size.width * 0.4)
                    }
                )
                .clipped()

            RoundedRectangle(cornerRadius: 6)
                .fill(Color.mlcTextSecondary.opacity(0.06))
                .frame(height: 12)
                .frame(maxWidth: 200)

            RoundedRectangle(cornerRadius: 6)
                .fill(Color.mlcTextSecondary.opacity(0.05))
                .frame(height: 12)
                .frame(maxWidth: 260)
        }
        .cardStyle()
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                shimmer = true
            }
        }
    }
}

// MARK: - Camera View (UIImagePickerController wrapper)

struct CameraView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraView

        init(_ parent: CameraView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.image = uiImage
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Preview

#Preview {
    NewCaseView()
        .modelContainer(for: MLCCase.self, inMemory: true)
}
