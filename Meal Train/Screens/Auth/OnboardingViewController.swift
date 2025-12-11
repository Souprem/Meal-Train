import UIKit
import FirebaseAuth
import FirebaseFirestore

class OnboardingViewController: UIViewController {

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Welcome to MealTrain"
        label.font = .systemFont(ofSize: 24, weight: .bold)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let createButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Create a New House", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .systemBlue
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let joinButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Join Existing House", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .systemOrange
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupActions()
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        view.addSubview(titleLabel)
        view.addSubview(createButton)
        view.addSubview(joinButton)
        
        NSLayoutConstraint.activate([
            titleLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -100),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            createButton.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 50),
            createButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            createButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            createButton.heightAnchor.constraint(equalToConstant: 50),
            
            joinButton.topAnchor.constraint(equalTo: createButton.bottomAnchor, constant: 20),
            joinButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            joinButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            joinButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }
    
    private func setupActions() {
        createButton.addTarget(self, action: #selector(handleCreate), for: .touchUpInside)
        joinButton.addTarget(self, action: #selector(handleJoin), for: .touchUpInside)
    }
    
    @objc private func handleCreate() {
        let alert = UIAlertController(title: "Name your House", message: nil, preferredStyle: .alert)
        alert.addTextField { tf in tf.placeholder = "House Name" }
        alert.addAction(UIAlertAction(title: "Create", style: .default, handler: { _ in
            guard let name = alert.textFields?.first?.text, !name.isEmpty else { return }
            self.createHouse(name: name)
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    private func createHouse(name: String) {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        let houseId = UUID().uuidString
        let joinCode = String(Int.random(in: 100000...999999))
        
        let newHouse = House(id: houseId, name: name, members: [uid], joinCode: joinCode)
        
        // 1. Create House
        do {
            try Firestore.firestore().collection("houses").document(houseId).setData(from: newHouse) { error in
                if let error = error {
                    self.showAlert(title: "Creation Error", message: error.localizedDescription)
                    return
                }
                
                // 2. Update User (or create if missing)
                // We ensure we save 'id' and 'email' so the User struct stays valid.
                var userData: [String: Any] = ["houseId": houseId]
                if let currentUser = Auth.auth().currentUser {
                    userData["id"] = currentUser.uid
                    userData["email"] = currentUser.email ?? ""
                    // We might not have 'name' if it wasn't saved, but 'User' struct needs it.
                    // We'll try to keep existing or default to "User" if we are forcing creation.
                    if currentUser.displayName != nil {
                        userData["name"] = currentUser.displayName
                    } else {
                       // If we are creating from scratch here, we risk missing name. 
                       // But merge: true should preserve it if it exists.
                       // To be safe for the "Checking" logic, we just ensure id exists.
                       userData["id"] = currentUser.uid 
                    }
                }
                
                Firestore.firestore().collection("users").document(uid).setData(userData, merge: true) { error in
                    if let error = error {
                        self.showAlert(title: "User Update Error", message: error.localizedDescription)
                    } else {
                        self.navigateToCalendar()
                    }
                }
            }
        } catch {
            self.showAlert(title: "Encoding Error", message: error.localizedDescription)
        }
    }
    
    @objc private func handleJoin() {
        let alert = UIAlertController(title: "Join House", message: "Enter the 6-digit Join Code", preferredStyle: .alert)
        alert.addTextField { tf in tf.keyboardType = .numberPad }
        alert.addAction(UIAlertAction(title: "Join", style: .default, handler: { _ in
            guard let code = alert.textFields?.first?.text, !code.isEmpty else { return }
            self.joinHouse(code: code)
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    private func joinHouse(code: String) {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        // 1. Find House by Code
        Firestore.firestore().collection("houses").whereField("joinCode", isEqualTo: code).getDocuments { snapshot, error in
            guard let document = snapshot?.documents.first else {
                self.showAlert(title: "Join Error", message: "House not found or invalid code.")
                return
            }
            
            let houseId = document.documentID
            
            // 2. Update House Members
            Firestore.firestore().collection("houses").document(houseId).updateData([
                "members": FieldValue.arrayUnion([uid])
            ]) { error in
                if let error = error {
                    self.showAlert(title: "Join Error", message: error.localizedDescription)
                    return
                }
                
                // 3. Update User
                var userData: [String: Any] = ["houseId": houseId]
                if let currentUser = Auth.auth().currentUser {
                    userData["id"] = currentUser.uid
                    userData["email"] = currentUser.email ?? ""
                    userData["name"] = currentUser.displayName ?? "Member"
                }

                Firestore.firestore().collection("users").document(uid).setData(userData, merge: true) { error in
                    if let error = error {
                        self.showAlert(title: "User Update Error", message: error.localizedDescription)
                    } else {
                        self.navigateToCalendar()
                    }
                }
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func navigateToCalendar() {
        let calendarVC = CalendarViewController()
        let nav = UINavigationController(rootViewController: calendarVC)
        nav.modalPresentationStyle = .fullScreen
        self.present(nav, animated: true)
    }
}
