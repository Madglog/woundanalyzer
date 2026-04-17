import SwiftUI

struct SettingsView: View {
    // Doctor profile (persisted via DoctorInfo struct)
    @State private var doctorInfo = DoctorInfo.load()

    // API configuration
    @State private var apiKeyText: String = GeminiService.shared.apiKey ?? ""
    @State private var testingConnection = false
    @State private var connectionResult: ConnectionTestResult?

    enum ConnectionTestResult {
        case success
        case failure(String)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    doctorProfileSection
                    apiConfigSection
                    aboutSection
                    Spacer(minLength: 100)
                }
                .padding(.top, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.mlcBackground)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.mlcBlue)
                }
            }
        }
    }

    // MARK: - Doctor Profile Section

    private var doctorProfileSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Doctor Profile", icon: "person.crop.circle.fill")

            VStack(spacing: 18) {
                // Avatar area
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient.mlcPrimary)
                            .frame(width: 60, height: 60)

                        Text(doctorInitials)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(doctorInfo.name.isEmpty ? "Dr. Your Name" : "Dr. \(doctorInfo.name)")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.mlcNavy)

                        Text(doctorInfo.designation.isEmpty ? "Add your designation" : doctorInfo.designation)
                            .font(.system(size: 13))
                            .foregroundColor(.mlcTextSecondary)
                    }

                    Spacer()
                }
                .padding(.bottom, 4)

                Divider()

                SettingsTextField(
                    icon: "person.fill",
                    label: "Full Name",
                    placeholder: "Enter your name",
                    text: $doctorInfo.name,
                    onCommit: saveDoctorInfo
                )

                SettingsTextField(
                    icon: "stethoscope",
                    label: "Designation",
                    placeholder: "e.g., Assistant Professor, Forensic Medicine",
                    text: $doctorInfo.designation,
                    onCommit: saveDoctorInfo
                )

                SettingsTextField(
                    icon: "number.circle.fill",
                    label: "Registration Number",
                    placeholder: "Medical Council Reg. No.",
                    text: $doctorInfo.registrationNo,
                    onCommit: saveDoctorInfo
                )

                SettingsTextField(
                    icon: "building.2.fill",
                    label: "Hospital / Institution",
                    placeholder: "e.g., District Hospital, Shimla",
                    text: $doctorInfo.hospital,
                    onCommit: saveDoctorInfo
                )
            }
        }
        .cardStyle()
        .padding(.horizontal, 20)
        .onChange(of: doctorInfo) { _, newValue in
            newValue.save()
        }
    }

    private var doctorInitials: String {
        let parts = doctorInfo.name.split(separator: " ")
        if parts.isEmpty { return "Dr" }
        let initials = parts.prefix(2).compactMap { $0.first }.map { String($0).uppercased() }
        return initials.joined()
    }

    private func saveDoctorInfo() {
        doctorInfo.save()
    }

    // MARK: - API Configuration Section

    private var apiConfigSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "API Configuration", icon: "key.fill")

            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Gemini API Key")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.mlcTextSecondary)

                    HStack(spacing: 10) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.mlcBlue)
                            .frame(width: 20)

                        SecureField("Enter your Gemini API key", text: $apiKeyText)
                            .font(.system(size: 15))
                            .textFieldStyle(.plain)
                            .onChange(of: apiKeyText) { _, newValue in
                                GeminiService.shared.apiKey = newValue.isEmpty ? nil : newValue
                            }
                    }

                    Divider()

                    Text("Get your key at ai.google.dev")
                        .font(.system(size: 11))
                        .foregroundColor(.mlcTextSecondary)
                }

                // Status indicator
                HStack(spacing: 8) {
                    Circle()
                        .fill(GeminiService.shared.isConfigured ? Color.mlcGreen : Color.mlcRed.opacity(0.5))
                        .frame(width: 8, height: 8)
                    Text(GeminiService.shared.isConfigured ? "API key configured" : "No API key set")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(GeminiService.shared.isConfigured ? .mlcGreen : .mlcTextSecondary)
                    Spacer()
                }

                // Connection test button
                Button {
                    testConnection()
                } label: {
                    HStack(spacing: 10) {
                        if testingConnection {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 15, weight: .semibold))
                        }

                        Text(testingConnection ? "Testing..." : "Test Connection")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(apiKeyText.isEmpty
                                  ? AnyShapeStyle(Color.gray.opacity(0.4))
                                  : AnyShapeStyle(LinearGradient.mlcPrimary))
                    )
                }
                .disabled(apiKeyText.isEmpty || testingConnection)
                .buttonStyle(ScaleButtonStyle())

                // Result banner
                if let result = connectionResult {
                    connectionResultBanner(result)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .opacity
                        ))
                }
            }
        }
        .cardStyle()
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private func connectionResultBanner(_ result: ConnectionTestResult) -> some View {
        switch result {
        case .success:
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.mlcGreen)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connection Successful")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.mlcGreen)
                    Text("Gemini API is responding correctly")
                        .font(.system(size: 12))
                        .foregroundColor(.mlcTextSecondary)
                }
                Spacer()
            }
            .padding(12)
            .background(Color.mlcGreen.opacity(0.08))
            .cornerRadius(10)

        case .failure(let message):
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.mlcRed)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connection Failed")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.mlcRed)
                    Text(message)
                        .font(.system(size: 12))
                        .foregroundColor(.mlcTextSecondary)
                        .lineLimit(2)
                }
                Spacer()
            }
            .padding(12)
            .background(Color.mlcRed.opacity(0.08))
            .cornerRadius(10)
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "About", icon: "info.circle.fill")

            VStack(spacing: 0) {
                aboutRow(icon: "app.badge.fill", label: "App Name", value: "MLC Wound Analyzer")
                Divider().padding(.leading, 44)
                aboutRow(icon: "gearshape.2.fill", label: "Version", value: "1.0.0 (Build 1)")
                Divider().padding(.leading, 44)
                aboutRow(icon: "cpu.fill", label: "AI Engine", value: "Google Gemini 2.5 Flash")
                Divider().padding(.leading, 44)
                aboutRow(icon: "swift", label: "Platform", value: "iOS 17+ / SwiftUI")
                Divider().padding(.leading, 44)
                aboutRow(icon: "person.crop.circle.fill", label: "Developer", value: "Madhav Dogra")
            }

            // Disclaimer
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.mlcAmber)
                    Text("Disclaimer")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.mlcAmber)
                }

                Text("This app is an assistive tool only. AI-generated wound analysis must be verified by a qualified medical professional. The developer is not responsible for clinical decisions made using this app.")
                    .font(.system(size: 12))
                    .foregroundColor(.mlcTextSecondary)
                    .lineSpacing(2)
            }
            .padding(12)
            .background(Color.mlcAmber.opacity(0.06))
            .cornerRadius(10)
        }
        .cardStyle()
        .padding(.horizontal, 20)
    }

    private func aboutRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.mlcBlue)
                .frame(width: 24)

            Text(label)
                .font(.system(size: 15))
                .foregroundColor(.mlcNavy)

            Spacer()

            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.mlcTextSecondary)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Test Connection

    private func testConnection() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        withAnimation { connectionResult = nil }
        testingConnection = true

        Task {
            do {
                guard let key = GeminiService.shared.apiKey, !key.isEmpty else {
                    throw URLError(.userAuthenticationRequired)
                }
                let urlString = "https://generativelanguage.googleapis.com/v1beta/models?key=\(key)"
                guard let url = URL(string: urlString) else {
                    throw URLError(.badURL)
                }
                let (_, response) = try await URLSession.shared.data(from: url)
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }

                await MainActor.run {
                    testingConnection = false
                    let notification = UINotificationFeedbackGenerator()
                    if httpResponse.statusCode == 200 {
                        notification.notificationOccurred(.success)
                        withAnimation(.spring(response: 0.4)) {
                            connectionResult = .success
                        }
                    } else {
                        notification.notificationOccurred(.error)
                        withAnimation(.spring(response: 0.4)) {
                            connectionResult = .failure("HTTP \(httpResponse.statusCode). Check your API key.")
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    testingConnection = false
                    let notification = UINotificationFeedbackGenerator()
                    notification.notificationOccurred(.error)
                    withAnimation(.spring(response: 0.4)) {
                        connectionResult = .failure(error.localizedDescription)
                    }
                }
            }
        }
    }
}

// MARK: - Settings Text Field

struct SettingsTextField: View {
    let icon: String
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var onCommit: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.mlcTextSecondary)

            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(.mlcBlue)
                    .frame(width: 20)

                TextField(placeholder, text: $text)
                    .font(.system(size: 15))
                    .textFieldStyle(.plain)
                    .onSubmit {
                        onCommit?()
                    }
            }

            Divider()
        }
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
