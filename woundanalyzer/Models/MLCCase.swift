import Foundation
import SwiftData

// MARK: - Case Status

enum CaseStatus: String, Codable, CaseIterable {
    case draft = "draft"
    case analyzed = "analyzed"
    case completed = "completed"

    var displayName: String {
        rawValue.capitalized
    }
}

// MARK: - MLCCase (SwiftData Model)

@Model
final class MLCCase {
    var id: UUID
    var createdAt: Date
    var serialNumber: String

    // Patient
    var patientName: String
    var patientAge: Int
    var patientSex: String
    var patientAddress: String
    var identificationMark1: String
    var identificationMark2: String

    // Brought By
    var broughtByName: String
    var broughtByRelation: String
    var broughtByAddress: String

    // Clinical
    var history: String
    var generalCondition: String

    // Wound (single-wound convenience fields; multi-wound via WoundEntry)
    var woundType: String
    var woundDimensions: String
    var woundLocation: String
    var woundDirection: String
    var woundMargins: String
    var woundSurroundingArea: String
    var woundBleeding: String
    var woundDescription: String

    // Opinion
    var probableWeapon: String
    var ageOfInjury: String
    var ipcClassification: String
    var ipcReasoning: String

    // Doctor (snapshot at time of case creation)
    var doctorName: String
    var doctorDesignation: String
    var doctorRegNo: String
    var doctorHospital: String

    // Image data (stored externally for large blobs)
    @Attribute(.externalStorage) var woundImageData: Data?

    // Status
    var statusRawValue: String

    var status: CaseStatus {
        get { CaseStatus(rawValue: statusRawValue) ?? .draft }
        set { statusRawValue = newValue.rawValue }
    }

    // MARK: - Backward-compatible aliases

    var serialNo: String {
        get { serialNumber }
        set { serialNumber = newValue }
    }

    var idMark1: String {
        get { identificationMark1 }
        set { identificationMark1 = newValue }
    }

    var idMark2: String {
        get { identificationMark2 }
        set { identificationMark2 = newValue }
    }

    // MARK: - Init

    init() {
        self.id = UUID()
        self.createdAt = Date()
        self.serialNumber = "MLC-\(Date().formatted(.dateTime.year().month().day()))-\(Int.random(in: 1000...9999))"
        self.statusRawValue = CaseStatus.draft.rawValue
        self.patientName = ""
        self.patientAge = 0
        self.patientSex = "Male"
        self.patientAddress = ""
        self.identificationMark1 = ""
        self.identificationMark2 = ""
        self.broughtByName = ""
        self.broughtByRelation = ""
        self.broughtByAddress = ""
        self.history = ""
        self.generalCondition = "Patient is conscious, oriented, and cooperative."
        self.woundType = ""
        self.woundDimensions = ""
        self.woundLocation = ""
        self.woundDirection = ""
        self.woundMargins = ""
        self.woundSurroundingArea = ""
        self.woundBleeding = ""
        self.woundDescription = ""
        self.probableWeapon = ""
        self.ageOfInjury = ""
        self.ipcClassification = ""
        self.ipcReasoning = ""
        self.doctorName = ""
        self.doctorDesignation = ""
        self.doctorRegNo = ""
        self.doctorHospital = ""
        self.woundImageData = nil
    }
}

// MARK: - WoundEntry (SwiftData Model)

@Model
final class WoundEntry {
    var id: UUID
    var caseID: UUID
    var woundNumber: Int
    var woundType: String
    var dimensions: String
    var anatomicalLocation: String
    var direction: String
    var margins: String
    var surroundingArea: String
    var bleeding: String
    var opinion: String
    var weaponType: String
    var ageOfWound: String
    var ipcClassification: String
    var ipcReasoning: String

    init(caseID: UUID, woundNumber: Int = 1) {
        self.id = UUID()
        self.caseID = caseID
        self.woundNumber = woundNumber
        self.woundType = ""
        self.dimensions = ""
        self.anatomicalLocation = ""
        self.direction = ""
        self.margins = ""
        self.surroundingArea = ""
        self.bleeding = ""
        self.opinion = ""
        self.weaponType = ""
        self.ageOfWound = ""
        self.ipcClassification = ""
        self.ipcReasoning = ""
    }
}

// MARK: - AnalysisResult (Codable struct for Gemini response)

struct AnalysisResult: Codable, Equatable {
    var woundType: String
    var woundTypeConfidence: String
    var anatomicalLocation: String
    var detailedDescription: String
    var edgesDescription: String
    var surroundingArea: String
    var bleedingStatus: String
    var probableWeapon: String
    var ageOfWound: String
    var ipcClassification: String
    var ipcReasoning: String
    var clinicalNotes: String

    enum CodingKeys: String, CodingKey {
        case woundType = "wound_type"
        case woundTypeConfidence = "wound_type_confidence"
        case anatomicalLocation = "anatomical_location"
        case detailedDescription = "detailed_description"
        case edgesDescription = "edges_description"
        case surroundingArea = "surrounding_area"
        case bleedingStatus = "bleeding_status"
        case probableWeapon = "probable_weapon"
        case ageOfWound = "age_of_wound"
        case ipcClassification = "ipc_classification"
        case ipcReasoning = "ipc_reasoning"
        case clinicalNotes = "clinical_notes"
    }

    static let empty = AnalysisResult(
        woundType: "",
        woundTypeConfidence: "",
        anatomicalLocation: "",
        detailedDescription: "",
        edgesDescription: "",
        surroundingArea: "",
        bleedingStatus: "",
        probableWeapon: "",
        ageOfWound: "",
        ipcClassification: "",
        ipcReasoning: "",
        clinicalNotes: ""
    )
}

// MARK: - DoctorInfo (UserDefaults-backed)

struct DoctorInfo: Codable, Equatable {
    var name: String
    var designation: String
    var registrationNo: String
    var hospital: String

    static let empty = DoctorInfo(name: "", designation: "", registrationNo: "", hospital: "")

    // MARK: - UserDefaults persistence

    private static let storageKey = "doctor_info"

    static func load() -> DoctorInfo {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let info = try? JSONDecoder().decode(DoctorInfo.self, from: data) else {
            return .empty
        }
        return info
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: DoctorInfo.storageKey)
        }
    }
}
