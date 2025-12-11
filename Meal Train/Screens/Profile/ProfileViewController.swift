import UIKit
import FirebaseAuth
import FirebaseFirestore

class ProfileViewController: UIViewController {

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.text = "User Name"
        label.font = .systemFont(ofSize: 24, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let emailLabel: UILabel = {
        let label = UILabel()
        label.text = "user@example.com"
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let statsLabel: UILabel = {
        let label = UILabel()
        label.text = "Statistics"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let houseMealsLabel: UILabel = {
        let label = UILabel()
        label.text = "Total House Meals: Loading..."
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let userMealsLabel: UILabel = {
        let label = UILabel()
        label.text = "Meals Cooked by Me: Loading..."
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let logoutButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Log Out", for: .normal)
        button.setTitleColor(.systemRed, for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Profile"
        setupUI()
        fetchUserData()
        
        logoutButton.addTarget(self, action: #selector(handleLogout), for: .touchUpInside)
    }
    
    private func fetchUserData() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { [weak self] document, error in
            guard let self = self else { return }
            if let document = document, document.exists {
                 let data = document.data()
                 let name = data?["name"] as? String ?? "User"
                 let email = data?["email"] as? String ?? ""
                 let houseId = data?["houseId"] as? String
                 
                 self.nameLabel.text = name
                 self.emailLabel.text = email
                 
                 if let houseId = houseId {
                     self.fetchStats(houseId: houseId, userId: uid)
                 }
            }
        }
    }
    
    private func fetchStats(houseId: String, userId: String) {
        Firestore.firestore().collection("meals")
            .whereField("houseId", isEqualTo: houseId)
            .getDocuments { [weak self] snapshot, error in
                guard let self = self, let docs = snapshot?.documents else { return }
                
                let totalMeals = docs.count
                let myMeals = docs.filter { ($0.data()["cookId"] as? String) == userId }.count
                
                DispatchQueue.main.async {
                    self.houseMealsLabel.text = "Total House Meals: \(totalMeals)"
                    self.userMealsLabel.text = "Meals Cooked by Me: \(myMeals)"
                }
            }
    }

    private func setupUI() {
        view.addSubview(nameLabel)
        view.addSubview(emailLabel)
        view.addSubview(houseMealsLabel)
        view.addSubview(userMealsLabel)
        view.addSubview(statsLabel)
        view.addSubview(logoutButton)
        
        NSLayoutConstraint.activate([
            nameLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            nameLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            emailLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 10),
            emailLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            statsLabel.topAnchor.constraint(equalTo: emailLabel.bottomAnchor, constant: 40),
            statsLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            houseMealsLabel.topAnchor.constraint(equalTo: statsLabel.bottomAnchor, constant: 10),
            houseMealsLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            userMealsLabel.topAnchor.constraint(equalTo: houseMealsLabel.bottomAnchor, constant: 10),
            userMealsLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            logoutButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
            logoutButton.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    @objc private func handleLogout() {
        do {
            try Auth.auth().signOut()
            print("Logged Out")
            
            // Reset to Login Screen
            if let windowScene = view.window?.windowScene,
               let sceneDelegate = windowScene.delegate as? SceneDelegate,
               let window = sceneDelegate.window {
                window.rootViewController = LoginViewController()
                UIView.transition(with: window, duration: 0.3, options: .transitionFlipFromLeft, animations: nil, completion: nil)
            }
        } catch {
            print("Error signing out: \(error)")
        }
    }
}
