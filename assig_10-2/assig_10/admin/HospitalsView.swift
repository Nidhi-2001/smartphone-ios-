//
//  HospitalsView.swift
//  assig_10
//
//  Created by Nidhi on 11/16/25.
//
import SwiftUI
import CoreData
import UIKit

struct HospitalsView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Hospital.name, ascending: true)]
    ) private var hospitals: FetchedResults<Hospital>

    @State private var search = ""
    @State private var showAddHospital = false
    @State private var deleteError: String? = nil
    
    @State private var refreshID = UUID()
    

    var filtered: [Hospital] {
        if search.isEmpty { return Array(hospitals) }
        return hospitals.filter {
            $0.name?.localizedCaseInsensitiveContains(search) == true ||
            $0.address?.localizedCaseInsensitiveContains(search) == true
        }
    }

    var body: some View {
        NavigationView {
            VStack {
                TextField("Search name or address", text: $search)
                    .textFieldStyle(.roundedBorder)
                    .padding()

                List {
                    ForEach(filtered) { hospital in
                        NavigationLink {
                            HospitalDetail(hospitalID: hospital.id, parentRefreshID: $refreshID)
                        } label: {
                            HospitalRow(hospital: hospital)
                        }
                    }
                    .onDelete(perform: deleteHospitals)
                }
                .id(refreshID)
            }
            .navigationTitle("Hospitals")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddHospital = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddHospital) {
                AddEditHospitalView(onSave: {
                    refreshID = UUID()
                })
            }
            .alert("Delete Error", isPresented: Binding(get: { deleteError != nil }, set: { _ in deleteError = nil })) {
                Button("OK") { }
            } message: {
                Text(deleteError ?? "")
            }
        }
    }

    private func deleteHospitals(at offsets: IndexSet) {
        for index in offsets {
            let hospital = filtered[index]
            let deptFetch: NSFetchRequest<Department> = Department.fetchRequest()
            deptFetch.predicate = NSPredicate(format: "hospital_id == %lld", hospital.id)
            if let count = try? context.count(for: deptFetch), count > 0 {
                deleteError = "Cannot delete \(hospital.name ?? "hospital") because it is linked to existing departments."
                continue
            }
            context.delete(hospital)
        }
        do {
            try context.save()
        } catch {
            deleteError = "Failed to delete: \(error.localizedDescription)"
        }
    }
}

// MARK: - HOSPITAL ROW (with API image fallback to local)
struct HospitalRow: View {
    let hospital: Hospital
    @State private var apiImage: UIImage? = nil
    @State private var isLoading = true

    var body: some View {
        HStack {
            Group {
                if let localData = hospital.image_data as? Data, let localImg = UIImage(data: localData) {
                    Image(uiImage: localImg)
                        .resizable()
                        .scaledToFill()
                } else if let apiImg = apiImage {
                    Image(uiImage: apiImg)
                        .resizable()
                        .scaledToFill()
                } else if isLoading {
                    ProgressView()
                } else {
                    Image(systemName: "building.2")
                        .font(.system(size: 30))
                        .foregroundColor(.gray)
                }
            }
            .frame(width: 50, height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading) {
                Text(hospital.name ?? "")
                    .font(.headline)
                Text(hospital.address ?? "")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: hospital.has_emergency ? "cross.circle.fill" : "building.2.fill")
                .foregroundColor(hospital.has_emergency ? .red : .gray)
        }
        .onAppear {
            if hospital.image_data == nil {
                loadAPIImage()
            } else {
                isLoading = false
            }
        }
        // Force reload of the image on data change
        .id(hospital.image_data)
    }

    private func loadAPIImage() {
        guard let urlString = hospital.image_url, let url = URL(string: urlString) else {
            isLoading = false
            return
        }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            if let data = data, let uiImage = UIImage(data: data) {
                let resized = uiImage.resized(to: CGSize(width: 100, height: 100))
                DispatchQueue.main.async {
                    self.apiImage = resized
                    self.isLoading = false
                }
            } else {
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            }
        }.resume()
    }
}

// MARK: - HOSPITAL DETAIL (DISPLAY ONLY for image)
struct HospitalDetail: View {
    @Environment(\.managedObjectContext) private var context

    let hospitalID: Int64

    @FetchRequest private var result: FetchedResults<Hospital>
    private var hospital: Hospital? { result.first }

    @State private var showEdit = false
    
    @State private var apiImage: UIImage? = nil
    @State private var isLoading = true
    
    @Binding var parentRefreshID: UUID

    init(hospitalID: Int64, parentRefreshID: Binding<UUID>) {
        self.hospitalID = hospitalID
        self._parentRefreshID = parentRefreshID
        self._result = FetchRequest(
            entity: Hospital.entity(),
            sortDescriptors: [],
            predicate: NSPredicate(format: "id == %lld", hospitalID)
        )
    }

    var body: some View {
        Group {
            if let hospital = hospital {
                Form {
                    Section("Image") {
                        HStack {
                            Spacer()
                            Group {
                                if let localData = hospital.image_data as? Data, let localImg = UIImage(data: localData) {
                                    Image(uiImage: localImg)
                                        .resizable()
                                        .scaledToFit()
                                } else if let apiImg = apiImage {
                                    Image(uiImage: apiImg)
                                        .resizable()
                                        .scaledToFit()
                                } else if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle())
                                } else {
                                    Image(systemName: "building.2")
                                        .font(.system(size: 80))
                                        .foregroundColor(.gray)
                                }
                            }
                            .frame(height: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            Spacer()
                        }

                        // Removed: "Edit Picture" Button and ActionSheet
                    }

                    Section("Info") {
                        LabeledContent("Name", value: hospital.name ?? "")
                        LabeledContent("Address", value: hospital.address ?? "")
                        LabeledContent("Emergency", value: hospital.has_emergency ? "Yes" : "No")
                    }
                }
                .navigationTitle(hospital.name ?? "Hospital")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Edit") { showEdit = true }
                    }
                }
                .sheet(isPresented: $showEdit) {
                    AddEditHospitalView(hospitalID: hospitalID, onSave: {
                        parentRefreshID = UUID()
                    })
                }
                .onAppear {
                    if hospital.image_data == nil {
                        loadAPIImage()
                    } else {
                        isLoading = false
                    }
                }
            } else {
                ContentUnavailableView("Not found", systemImage: "building.2")
            }
        }
        .id(parentRefreshID)
    }

    
    private func loadAPIImage() {
        guard let urlString = hospital?.image_url, let url = URL(string: urlString) else {
            isLoading = false
            return
        }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            if let data = data, let uiImage = UIImage(data: data) {
                let resized = uiImage.resized(to: CGSize(width: 300, height: 300))
                DispatchQueue.main.async {
                    self.apiImage = resized
                    self.isLoading = false
                }
            } else {
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            }
        }.resume()
    }
}


// MARK: - UIImage Extension for Resizing
extension UIImage {
    func resized(to size: CGSize) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(size, false, 0.0)
        self.draw(in: CGRect(origin: .zero, size: size))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return newImage
    }
}

// MARK: - ADD/EDIT HOSPITAL VIEW (with UNIQUE NAME validation)
struct AddEditHospitalView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var address = ""
    @State private var hasEmergency = false
    @State private var selectedImage: UIImage? = nil
    @State private var showImagePicker = false
    @State private var sourceType: UIImagePickerController.SourceType = .photoLibrary
    @State private var showSourceSelector = false

    // New: Alert for duplicate name
    @State private var showDuplicateAlert = false
    @State private var duplicateErrorMessage = ""

    let hospitalID: Int64?
    private var isEditing: Bool { hospitalID != nil }
    let onSave: (() -> Void)?

    @FetchRequest private var result: FetchedResults<Hospital>
    private var hospital: Hospital? { result.first }

    init(hospitalID: Int64? = nil, onSave: (() -> Void)? = nil) {
        self.hospitalID = hospitalID
        self.onSave = onSave
        if let id = hospitalID {
            self._result = FetchRequest(
                entity: Hospital.entity(),
                sortDescriptors: [],
                predicate: NSPredicate(format: "id == %lld", id)
            )
        } else {
            self._result = FetchRequest(entity: Hospital.entity(), sortDescriptors: [], predicate: NSPredicate(value: false))
        }
    }

    var body: some View {
        NavigationView {
            Form {
                // ... your existing image section ...

                TextField("Name", text: $name)
                    .autocapitalization(.words)

                if isEditing {
                    LabeledContent("Address", value: address)
                    LabeledContent("Has Emergency", value: hasEmergency ? "Yes" : "No")
                } else {
                    TextField("Address", text: $address)
                    Toggle("Has Emergency", isOn: $hasEmergency)
                }
            }
            .navigationTitle(isEditing ? "Edit Hospital" : "Add Hospital")
            .onAppear {
                if let h = hospital {
                    name = h.name ?? ""
                    address = h.address ?? ""
                    hasEmergency = h.has_emergency
                    if let imageData = h.image_data as? Data {
                        selectedImage = UIImage(data: imageData)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if validateUniqueName() {
                            save()
                            onSave?()
                            dismiss()
                        } else {
                            showDuplicateAlert = true
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || (!isEditing && address.isEmpty))
                }
            }
            .alert("Duplicate Hospital Name", isPresented: $showDuplicateAlert) {
                Button("OK") { }
            } message: {
                Text(duplicateErrorMessage)
            }
            // ... your image picker sheets ...
        }
    }

    // MARK: - UNIQUE NAME VALIDATION
    private func validateUniqueName() -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return true }

        let request = Hospital.fetchRequest()
        request.predicate = NSPredicate(
            format: "name ==[c] %@ AND self != %@", trimmedName, hospital ?? NSNull()
        )

        let matchingCount = (try? context.count(for: request)) ?? 0

        if matchingCount > 0 {
            duplicateErrorMessage = "A hospital named \"\(trimmedName)\" already exists. Hospital names must be unique."
            return false
        }
        return true
    }

    // MARK: - SAVE (unchanged except name trimming)
    private func save() {
        let h = hospital ?? Hospital(context: context)
        h.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !isEditing {
            h.address = address
            h.has_emergency = hasEmergency
        }
        
        if h.id == 0 {
            h.id = Int64((try? context.count(for: Hospital.fetchRequest())) ?? 0) + 1
        }
        
        if let img = selectedImage, let data = img.jpegData(compressionQuality: 0.8) {
            h.image_data = data as NSData
        } else if selectedImage == nil {
            h.image_data = nil
        }
        
        try? context.save()
        try? context.refresh(h, mergeChanges: true)
    }
}
