import SwiftUI

struct CaseDetailView: View {
    let mlcCase: MLCCase
    @State private var showShareSheet = false
    @State private var pdfURL: URL?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                certificateHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                VStack(spacing: 16) {
                    detailSection(title: "Patient Information", icon: "person.fill", fields: [
                        ("Name", mlcCase.patientName),
                        ("Age / Sex", "\(mlcCase.patientAge) years / \(mlcCase.patientSex)"),
                        ("Address", mlcCase.patientAddress),
                        ("ID Mark 1", mlcCase.idMark1),
                        ("ID Mark 2", mlcCase.idMark2)
                    ])

                    detailSection(title: "Brought By", icon: "person.2.fill", fields: [
                        ("Name", mlcCase.broughtByName),
                        ("Relation", mlcCase.broughtByRelation),
                        ("Address", mlcCase.broughtByAddress)
                    ])

                    detailSection(title: "History & Condition", icon: "stethoscope", fields: [
                        ("History", mlcCase.history),
                        ("General Condition", mlcCase.generalCondition)
                    ])

                    if let imageData = mlcCase.woundImageData,
                       let uiImage = UIImage(data: imageData) {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Wound Photograph", icon: "camera.fill")
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .cornerRadius(10)
                                .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
                        }
                        .cardStyle()
                        .padding(.horizontal, 20)
                    }

                    detailSection(title: "Wound Findings", icon: "bandage.fill", fields: [
                        ("Type", mlcCase.woundType),
                        ("Location", mlcCase.woundLocation),
                        ("Description", mlcCase.woundDescription),
                        ("Margins", mlcCase.woundMargins),
                        ("Surrounding Area", mlcCase.woundSurroundingArea),
                        ("Bleeding", mlcCase.woundBleeding)
                    ])

                    detailSection(title: "Opinion", icon: "scale.3d", fields: [
                        ("Probable Weapon", mlcCase.probableWeapon),
                        ("Age of Injury", mlcCase.ageOfInjury),
                        ("IPC Classification", mlcCase.ipcClassification),
                        ("IPC Reasoning", mlcCase.ipcReasoning)
                    ])

                    detailSection(title: "Doctor", icon: "cross.case.fill", fields: [
                        ("Name", mlcCase.doctorName),
                        ("Designation", mlcCase.doctorDesignation),
                        ("Reg. No.", mlcCase.doctorRegNo),
                        ("Hospital", mlcCase.doctorHospital)
                    ])

                    // Export PDF button
                    Button {
                        do {
                            let url = try PDFService.shared.generatePDF(from: mlcCase)
                            pdfURL = url
                            showShareSheet = true
                        } catch {
                            print("PDF generation failed: \(error)")
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.richtext")
                                .font(.system(size: 18, weight: .semibold))
                            Text("Export PDF")
                                .font(.system(size: 17, weight: .bold))
                            Spacer()
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .background(LinearGradient.mlcPrimary)
                        .cornerRadius(14)
                        .shadow(color: Color.mlcBlue.opacity(0.3), radius: 10, x: 0, y: 4)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .padding(.horizontal, 20)
                }
                .padding(.top, 16)

                Spacer(minLength: 100)
            }
        }
        .background(Color.mlcBackground)
        .navigationTitle("Case Detail")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let url = pdfURL {
                ShareSheet(activityItems: [url])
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

                    // Status badge
                    HStack(spacing: 5) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                        Text(mlcCase.status.displayName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(statusColor)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.1))
                    .cornerRadius(8)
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

    private var statusColor: Color {
        switch mlcCase.status {
        case .completed: return .mlcGreen
        case .analyzed: return .mlcBlue
        case .draft: return .mlcAmber
        }
    }

    private func detailSection(title: String, icon: String, fields: [(String, String)]) -> some View {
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

            if fields.allSatisfy({ $0.1.isEmpty }) {
                Text("No data recorded")
                    .font(.system(size: 13))
                    .foregroundColor(.mlcTextSecondary.opacity(0.6))
                    .italic()
            }
        }
        .cardStyle()
        .padding(.horizontal, 20)
    }
}
