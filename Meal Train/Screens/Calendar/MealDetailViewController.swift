import UIKit
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import PhotosUI

class MealDetailViewController: UIViewController {
    
    var date: Date?
    var houseId: String? // Passed from Calendar
    
    private var currentMeal: Meal?
    
    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 22, weight: .bold)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let statusLabel: UILabel = {
        let label = UILabel()
        label.text = "Status: Open"
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let recipeLabel: UILabel = {
        let label = UILabel()
        label.text = ""
        label.font = .systemFont(ofSize: 18, weight: .regular)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let volunteerButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Volunteer to Cook", for: .normal)
        button.backgroundColor = .systemBlue
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let cookNameLabel: UILabel = {
        let label = UILabel()
        label.text = ""
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.textAlignment = .center
        label.textColor = .systemGreen
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let mealImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.backgroundColor = .systemGray6
        iv.layer.cornerRadius = 12
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()
    
    private let uploadButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Upload Photo", for: .normal)
        button.setImage(UIImage(systemName: "camera.fill"), for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let imagePicker = UIImagePickerController()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        
        setupUI()
        configureData()
        fetchMeal()
        
        imagePicker.delegate = self
    }
    
    private func setupUI() {
        view.addSubview(dateLabel)
        view.addSubview(statusLabel)
        view.addSubview(cookNameLabel)
        view.addSubview(mealImageView) // Added Image View
        view.addSubview(uploadButton) // Added Upload Button
        view.addSubview(recipeLabel)
        view.addSubview(volunteerButton)
        
        NSLayoutConstraint.activate([
            dateLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            dateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            statusLabel.topAnchor.constraint(equalTo: dateLabel.bottomAnchor, constant: 10),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            cookNameLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 5),
            cookNameLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            mealImageView.topAnchor.constraint(equalTo: cookNameLabel.bottomAnchor, constant: 20),
            mealImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            mealImageView.widthAnchor.constraint(equalToConstant: 200),
            mealImageView.heightAnchor.constraint(equalToConstant: 200),
            
            uploadButton.topAnchor.constraint(equalTo: mealImageView.bottomAnchor, constant: 10),
            uploadButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            recipeLabel.topAnchor.constraint(equalTo: uploadButton.bottomAnchor, constant: 10), 
            recipeLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            recipeLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            recipeLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            volunteerButton.topAnchor.constraint(equalTo: recipeLabel.bottomAnchor, constant: 30),
            volunteerButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            volunteerButton.widthAnchor.constraint(equalToConstant: 200),
            volunteerButton.heightAnchor.constraint(equalToConstant: 50)
        ])
        
        volunteerButton.addTarget(self, action: #selector(handleVolunteer), for: .touchUpInside)
        uploadButton.addTarget(self, action: #selector(handleUploadPhoto), for: .touchUpInside)
    }
    
    private func configureData() {
        guard let date = date else { return }
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        dateLabel.text = formatter.string(from: date)
    }
    
    private func fetchMeal() {
        guard let houseId = houseId, let date = date else { return }
        let startOfDay = Calendar.current.startOfDay(for: date)
        
        Firestore.firestore().collection("meals")
            .whereField("houseId", isEqualTo: houseId)
            .whereField("date", isEqualTo: startOfDay)
            .getDocuments { [weak self] snapshot, error in
                guard let self = self else { return }
                if let doc = snapshot?.documents.first {
                    self.currentMeal = try? doc.data(as: Meal.self)
                    self.fetchCookDetails() // Fetch extra details
                } else {
                    self.currentMeal = nil
                    self.updateUIWithError(nil)
                }
            }
    }
    
    private func fetchCookDetails() {
        guard let meal = currentMeal, let cookId = meal.cookId else {
            updateUIWithError(nil)
            return
        }
        
        Firestore.firestore().collection("users").document(cookId).getDocument { [weak self] doc, error in
            if let doc = doc, doc.exists, let data = doc.data(), let name = data["name"] as? String {
                 self?.updateUIWithError(nil, cookName: name)
            } else {
                 self?.updateUIWithError(nil)
            }
        }
    }
    
    private func updateUIWithError(_ error: Error?, cookName: String? = nil) {
        if let meal = currentMeal, let cookId = meal.cookId {
            
            // Show Recipe if available
            if let recipe = meal.recipeTitle, !recipe.isEmpty {
                recipeLabel.text = "Menu: \(recipe)"
            } else {
                recipeLabel.text = "Menu: TBD"
            }
            
            // Load Image
            if let imageUrl = meal.imageUrl, let url = URL(string: imageUrl) {
                // Simple Image Loading
                DispatchQueue.global().async {
                    if let data = try? Data(contentsOf: url) {
                        DispatchQueue.main.async {
                            self.mealImageView.image = UIImage(data: data)
                        }
                    }
                }
            } else {
                mealImageView.image = nil
            }
            
            if cookId == Auth.auth().currentUser?.uid {
                statusLabel.text = "Status: You are cooking!"
                cookNameLabel.text = "Chef: You"
                volunteerButton.setTitle("Cancel", for: .normal)
                volunteerButton.backgroundColor = .systemRed
                volunteerButton.isEnabled = true
                uploadButton.isHidden = false // Cook can upload
            } else {
                statusLabel.text = "Status: Booked"
                if let name = cookName {
                    cookNameLabel.text = "Chef: \(name)"
                } else {
                    cookNameLabel.text = "Chef: Loading..."
                }
                volunteerButton.setTitle("Taken", for: .normal)
                volunteerButton.backgroundColor = .systemGray
                volunteerButton.isEnabled = false
                uploadButton.isHidden = true // Others cannot upload
            }
        } else {
            statusLabel.text = "Status: Open"
            cookNameLabel.text = ""
            recipeLabel.text = "" // Clear recipe if open
            mealImageView.image = nil
            uploadButton.isHidden = true
            volunteerButton.setTitle("Volunteer to Cook", for: .normal)
            volunteerButton.backgroundColor = .systemBlue
            volunteerButton.isEnabled = true
        }
    }
    
    @objc private func handleUploadPhoto() {
        let alert = UIAlertController(title: "Upload Photo", message: "Choose a source", preferredStyle: .actionSheet)
        
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            alert.addAction(UIAlertAction(title: "Camera", style: .default, handler: { _ in
                self.openCamera()
            }))
        }
        
        alert.addAction(UIAlertAction(title: "Photo Library", style: .default, handler: { _ in
            self.openGallery()
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        // iPad Popover Fix
        if let popover = alert.popoverPresentationController {
            popover.sourceView = uploadButton
            popover.sourceRect = uploadButton.bounds
        }
        
        present(alert, animated: true)
    }
    
    private func openCamera() {
        imagePicker.sourceType = .camera
        present(imagePicker, animated: true)
    }
    
    private func openGallery() {
        var existingConfig = PHPickerConfiguration()
        existingConfig.filter = .images
        existingConfig.selectionLimit = 1
        
        let picker = PHPickerViewController(configuration: existingConfig)
        picker.delegate = self
        present(picker, animated: true)
    }
    
    @objc private func handleVolunteer() {
        guard let houseId = houseId, let date = date, let uid = Auth.auth().currentUser?.uid else { return }
        let startOfDay = Calendar.current.startOfDay(for: date)
        
        if let meal = currentMeal, meal.cookId == uid {
            // Cancel Cooking
             let alert = UIAlertController(title: "Cancel Meal?", message: "Are you sure you want to stop cooking for this day?", preferredStyle: .alert)
             alert.addAction(UIAlertAction(title: "Yes, Cancel", style: .destructive, handler: { _ in
                 Firestore.firestore().collection("meals").document(meal.id).delete { [weak self] error in
                     if error == nil {
                         self?.currentMeal = nil
                         self?.updateUIWithError(nil)
                     }
                 }
             }))
             alert.addAction(UIAlertAction(title: "No", style: .cancel))
             present(alert, animated: true)
        } else {
            // Volunteer with Recipe Prompt
            let alert = UIAlertController(title: "Volunteer", message: "What are you cooking?", preferredStyle: .alert)
            alert.addTextField { tf in
                tf.placeholder = "Dish Name (e.g. Tacos)"
            }
            
            alert.addAction(UIAlertAction(title: "Cook!", style: .default, handler: { _ in
                let recipe = alert.textFields?.first?.text
                
                let id = UUID().uuidString
                let newMeal = Meal(id: id, houseId: houseId, date: startOfDay, cookId: uid, recipeTitle: recipe, cost: nil, description: nil)
                
                do {
                    try Firestore.firestore().collection("meals").document(id).setData(from: newMeal) { [weak self] error in
                        if error == nil {
                            self?.currentMeal = newMeal
                            self?.updateUIWithError(nil)
                        }
                    }
                } catch {
                    print("Error encoding meal: \(error)")
                }
            }))
            
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        }
    }
}

extension MealDetailViewController: PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        
        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else { return }
        
        provider.loadObject(ofClass: UIImage.self) { [weak self] image, error in
            guard let self = self, let image = image as? UIImage else { return }
            
            DispatchQueue.main.async {
                self.mealImageView.image = image // Show locally first
                self.uploadImage(image)
            }
        }
    }
    
    private func uploadImage(_ image: UIImage) {
        guard let mealId = currentMeal?.id else { return }
        
        // 1. Convert to data
        guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
        
        // 2. Reference Storage
        let storageRef = Storage.storage().reference().child("meal_images/\(mealId).jpg")
        
        // 3. Upload
        storageRef.putData(imageData, metadata: nil) { metadata, error in
            if let error = error {
                print("Upload error: \(error)")
                return
            }
            
            // 4. Get URL
            storageRef.downloadURL { url, error in
                guard let url = url else { return }
                self.saveImageUrl(url.absoluteString)
            }
        }
    }
    
    private func saveImageUrl(_ urlString: String) {
        guard let mealId = currentMeal?.id else { return }
        
        Firestore.firestore().collection("meals").document(mealId).updateData([
            "imageUrl": urlString
        ]) { error in
            if let error = error {
                print("Error saving image URL: \(error)")
            } else {
                print("Image URL saved!")
            }
        }
    }
    // MARK: - UIImagePickerControllerDelegate
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)
        
        if let image = info[.originalImage] as? UIImage {
            DispatchQueue.main.async {
                self.mealImageView.image = image
                self.uploadImage(image)
            }
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
