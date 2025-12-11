import UIKit
import FirebaseAuth
import FirebaseFirestore

class CalendarViewController: UIViewController {

    private let calendarView: UICalendarView = {
        let view = UICalendarView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .systemBackground
        return view
    }()
    
    private var meals: [Date: Meal] = [:] // Date -> Meal
    private var currentHouseId: String?
    private var listener: ListenerRegistration?
    
    // Track loaded months to optimizations (optional, but good practice)
    // For MVP, we just reload all decorations when data changes.

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        fetchUserHouse()
        
        title = "Meal Schedule"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "House", style: .plain, target: self, action: #selector(handleHouseSettings))
        
        let profileButton = UIBarButtonItem(title: "Profile", style: .plain, target: self, action: #selector(goToProfile))
        let todayButton = UIBarButtonItem(title: "Today", style: .plain, target: self, action: #selector(handleToday))
        navigationItem.rightBarButtonItems = [profileButton, todayButton]
    }
    
    deinit {
        listener?.remove()
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        view.addSubview(calendarView)
        
        // Configure Calendar
        calendarView.delegate = self
        let selection = UICalendarSelectionSingleDate(delegate: self)
        calendarView.selectionBehavior = selection
        
        NSLayoutConstraint.activate([
            calendarView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            calendarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            calendarView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        
        // Re-activating bottom anchor to fill screen
         calendarView.bottomAnchor.constraint(equalTo: view.bottomAnchor).isActive = true
    }
    
    private var currentHouse: House? // Store full house object

    private func fetchUserHouse() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { [weak self] doc, error in
            guard let self = self, let doc = doc, doc.exists else { return }
            
             // Safe check - manual lookup to avoid decoding errors
            let data = doc.data()
            if let houseId = data?["houseId"] as? String, !houseId.isEmpty {
                self.currentHouseId = houseId
                self.fetchHouseDetails(houseId: houseId) // Fetch full details
                self.listenForMeals(houseId: houseId)
            }
        }
    }
    
    private func fetchHouseDetails(houseId: String) {
        Firestore.firestore().collection("houses").document(houseId).getDocument { [weak self] doc, error in
            if let doc = doc, doc.exists {
                self?.currentHouse = try? doc.data(as: House.self)
            }
        }
    }
    
    private func listenForMeals(houseId: String) {
        // Fetch all meals for the house to show decorations
        // In a real app we might limit by date range, but for MVP fetching all is fine.
        listener = Firestore.firestore().collection("meals")
            .whereField("houseId", isEqualTo: houseId)
            .addSnapshotListener { [weak self] querySnapshot, error in
                guard let self = self else { return }
                if let error = error {
                    print("Error fetching meals: \(error)")
                    return
                }
                
                let oldDates = Set(self.meals.keys)
                self.meals.removeAll()
                
                querySnapshot?.documents.forEach { doc in
                    do {
                        let meal = try doc.data(as: Meal.self)
                        let date = Calendar.current.startOfDay(for: meal.date)
                        self.meals[date] = meal
                    } catch {
                        print("Error decoding meal: \(error)")
                    }
                }
                
                let newDates = Set(self.meals.keys)
                let allAffectedDates = oldDates.union(newDates)
                
                let components = allAffectedDates.map { Calendar.current.dateComponents([.year, .month, .day], from: $0) }
                self.calendarView.reloadDecorations(forDateComponents: components, animated: true)
            }
    }
    
    @objc private func handleHouseSettings() {
        guard let house = currentHouse else {
            let alert = UIAlertController(title: "Loading...", message: "Please wait while house details load.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .cancel))
            present(alert, animated: true)
            return
        }
        
        let settingsVC = HouseSettingsViewController()
        settingsVC.house = house
        navigationController?.pushViewController(settingsVC, animated: true)
    }
    
    @objc private func goToProfile() {
        let profileVC = ProfileViewController()
        navigationController?.pushViewController(profileVC, animated: true)
    }
    
    @objc private func handleToday() {
        let today = Date()
        let components = Calendar.current.dateComponents([.year, .month, .day], from: today)
        calendarView.setVisibleDateComponents(components, animated: true)
        
        // Optional: Also select the date?
        // let selection = calendarView.selectionBehavior as? UICalendarSelectionSingleDate
        // selection?.setSelected(components, animated: true)
    }
}

// MARK: - UICalendarViewDelegate
extension CalendarViewController: UICalendarViewDelegate {
    func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
        guard let date = Calendar.current.date(from: dateComponents),
              let _ = meals[date] else {
            return nil
        }
        
        // If there is a meal, show a dot
        return .default(color: .systemGreen, size: .small)
    }
}

// MARK: - UICalendarSelectionSingleDateDelegate
extension CalendarViewController: UICalendarSelectionSingleDateDelegate {
    func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
        guard let dateComponents = dateComponents,
              let date = Calendar.current.date(from: dateComponents) else { return }
              
        guard let houseId = currentHouseId else {
            let alert = UIAlertController(title: "Not Ready", message: "House data is still loading or missing. Please try again or re-login.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        
        let detailVC = MealDetailViewController()
        detailVC.date = date
        detailVC.houseId = houseId
        navigationController?.pushViewController(detailVC, animated: true)
    }
}
