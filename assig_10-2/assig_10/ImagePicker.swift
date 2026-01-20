// MARK: - UIImagePickerController SwiftUI Wrapper

import Foundation
import SwiftUI
import UIKit
struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    let sourceType: UIImagePickerController.SourceType
    let hospitalID: Int64? 
    
    @Binding var selectedImage: UIImage?

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                let resized = image.resized(to: CGSize(width: 300, height: 300))
                parent.selectedImage = resized
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
}
