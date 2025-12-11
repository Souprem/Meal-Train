import UIKit
import FirebaseAuth
import FirebaseFirestore

class HouseSettingsViewController: UIViewController {

    var house: House?
    
    private var members: [User] = []
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "House Settings"
        label.font = .systemFont(ofSize: 28, weight: .bold)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let codeInstructionsLabel: UILabel = {
        let label = UILabel()
        label.text = "Invite others with this code:"
        label.font = .systemFont(ofSize: 18, weight: .medium)
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let codeLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 48, weight: .heavy) // Large, distinct
        label.textAlignment = .center
        label.textColor = .systemBlue
        label.isUserInteractionEnabled = true // Allow tap copy
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let copyButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Copy Code", for: .normal)
        button.setImage(UIImage(systemName: "doc.on.doc"), for: .normal) // iOS 13+ symbol
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let leaveButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Leave House", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .systemRed
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let membersLabel: UILabel = {
        let label = UILabel()
        label.text = "Members"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let tableView: UITableView = {
        let tv = UITableView()
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupUI()
        configureData()
        fetchMembers()
    }
    
    private func setupUI() {
        view.addSubview(titleLabel)
        view.addSubview(codeInstructionsLabel)
        view.addSubview(codeLabel)
        view.addSubview(copyButton)
        view.addSubview(membersLabel)
        view.addSubview(tableView)
        view.addSubview(leaveButton)
        
        tableView.dataSource = self
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            codeInstructionsLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 20),
            codeInstructionsLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            codeLabel.topAnchor.constraint(equalTo: codeInstructionsLabel.bottomAnchor, constant: 10),
            codeLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            copyButton.topAnchor.constraint(equalTo: codeLabel.bottomAnchor, constant: 10),
            copyButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            membersLabel.topAnchor.constraint(equalTo: copyButton.bottomAnchor, constant: 30),
            membersLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            
            tableView.topAnchor.constraint(equalTo: membersLabel.bottomAnchor, constant: 10),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: leaveButton.topAnchor, constant: -20),
            
            leaveButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            leaveButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            leaveButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            leaveButton.heightAnchor.constraint(equalToConstant: 50)
        ])
        
        copyButton.addTarget(self, action: #selector(copyCode), for: .touchUpInside)
        leaveButton.addTarget(self, action: #selector(confirmLeaveHouse), for: .touchUpInside)
    }
    
    private func fetchMembers() {
        guard let memberIds = house?.members else { return }
        
        let group = DispatchGroup()
        var loadedMembers: [User] = []
        
        for id in memberIds {
            group.enter()
            Firestore.firestore().collection("users").document(id).getDocument { (document, error) in
                if let document = document, document.exists {
                    if let user = try? document.data(as: User.self) {
                        loadedMembers.append(user)
                    }
                }
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            self.members = loadedMembers
            self.tableView.reloadData()
        }
    }
    
    // ... (copyCode, confirmLeaveHouse, leaveHouse methods remain same) ... 
    // Need to re-paste them because I'm replacing the whole body roughly? 
    // No, I'll use target replacement.
    
    // Actually, I'll rewrite the whole class content below properties to ensure clean insertion

    
    private func configureData() {
        if let house = house {
            codeLabel.text = house.joinCode
        } else {
            codeLabel.text = "ERROR"
            copyButton.isEnabled = false
        }
    }
    
    @objc private func copyCode() {
        guard let code = house?.joinCode else { return }
        UIPasteboard.general.string = code
        
        // Simple feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        let originalTitle = copyButton.title(for: .normal)
        copyButton.setTitle("Copied!", for: .normal)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.copyButton.setTitle(originalTitle, for: .normal)
        }
    }
    
    @objc private func confirmLeaveHouse() {
        let alert = UIAlertController(title: "Leave House?", message: "Are you sure? You will be removed from the group and will need the code to rejoin.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Leave", style: .destructive, handler: { _ in
            self.leaveHouse()
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    private func leaveHouse() {
        guard let uid = Auth.auth().currentUser?.uid, let houseId = house?.id else { return }
        
        // 1. Remove from House members
        Firestore.firestore().collection("houses").document(houseId).updateData([
            "members": FieldValue.arrayRemove([uid])
        ]) { error in
            if let error = error {
                print("Error leaving house: \(error)")
                return
            }
            
            // 2. Remove houseId from User
            Firestore.firestore().collection("users").document(uid).updateData([
                "houseId": FieldValue.delete()
            ]) { error in
                if error == nil {
                    // 3. Navigate to Onboarding
                    // Need to dismiss all the way to root or reset root
                    // Resetting root is safest to clear stack
                    if let sceneDelegate = self.view.window?.windowScene?.delegate as? SceneDelegate,
                       let window = sceneDelegate.window {
                        let onboardingVC = OnboardingViewController()
                        let nav = UINavigationController(rootViewController: onboardingVC)
                        window.rootViewController = nav // Replace root
                        window.makeKeyAndVisible()
                    }
                }
            }
        }
    }
}

extension HouseSettingsViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return members.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell = tableView.dequeueReusableCell(withIdentifier: "cell")
        if cell == nil {
            cell = UITableViewCell(style: .subtitle, reuseIdentifier: "cell")
        }
        
        let user = members[indexPath.row]
        cell?.textLabel?.text = user.name
        cell?.detailTextLabel?.text = user.email
        
        return cell!
    }
}
