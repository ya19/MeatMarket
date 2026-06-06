//
//  InstructionsController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 12/10/2019.
//  Copyright © 2019 YardenSwisa. All rights reserved.
//

import UIKit
import SDWebImage
import Cosmos
import Firebase

class InstructionsController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    // MARK: - Outlets
    @IBOutlet weak var recipeImage: UIImageView!
    @IBOutlet weak var ingredientsTableView: UITableView!
    @IBOutlet weak var instructionsTableView: UITableView!
    @IBOutlet weak var ratingBar: CosmosView!

    // MARK: - Properties
    var recipe: Recipe?
    var meatCut: MeatCut?
    let dataBaseRef = Database.database().reference()
    var ratingDelegate: RatingProtocol?
    var currentUserRate: Double?

    private let accentColor = UIColor.appAccent

    // MARK: - Timer UI (programmatic)
    private var cookingTimer: Timer?
    private var remainingSeconds = 0
    private var totalSeconds = 0

    private lazy var timerContainerView: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.appSecondaryBackground
        v.layer.cornerRadius = 12
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private lazy var timerLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .semibold)
        l.textColor = UIColor.appLabel
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private lazy var timerProgress: UIProgressView = {
        let p = UIProgressView(progressViewStyle: .default)
        p.progressTintColor = accentColor
        p.trackTintColor = UIColor.systemGray5
        p.layer.cornerRadius = 2
        p.clipsToBounds = true
        p.translatesAutoresizingMaskIntoConstraints = false
        return p
    }()

    private lazy var timerButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("Start Timer", for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        b.backgroundColor = accentColor
        b.layer.cornerRadius = 10
        b.translatesAutoresizingMaskIntoConstraints = false
        b.addTarget(self, action: #selector(timerButtonTapped), for: .touchUpInside)
        return b
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        instructionsTableView.delegate = self
        instructionsTableView.dataSource = self
        ingredientsTableView.delegate = self
        ingredientsTableView.dataSource = self

        setBarRatingWithRecipeRate()
        ratingBarTapped()
        setupTimerUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = recipe?.name
        ingredientsTableView.layer.cornerRadius = 8
        instructionsTableView.layer.cornerRadius = 8
        setImageRecipe()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        cookingTimer?.invalidate()
    }

    // MARK: - Timer Setup

    private func setupTimerUI() {
        guard let minutes = Int(recipe?.time ?? "0"), minutes > 0 else { return }
        totalSeconds = minutes * 60
        remainingSeconds = totalSeconds
        updateTimerLabel()

        view.addSubview(timerContainerView)
        timerContainerView.addSubview(timerLabel)
        timerContainerView.addSubview(timerProgress)
        timerContainerView.addSubview(timerButton)

        NSLayoutConstraint.activate([
            timerContainerView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            timerContainerView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            timerContainerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
            timerContainerView.heightAnchor.constraint(equalToConstant: 90),

            timerLabel.topAnchor.constraint(equalTo: timerContainerView.topAnchor, constant: 10),
            timerLabel.centerXAnchor.constraint(equalTo: timerContainerView.centerXAnchor),

            timerProgress.topAnchor.constraint(equalTo: timerLabel.bottomAnchor, constant: 6),
            timerProgress.leadingAnchor.constraint(equalTo: timerContainerView.leadingAnchor, constant: 16),
            timerProgress.trailingAnchor.constraint(equalTo: timerContainerView.trailingAnchor, constant: -80),
            timerProgress.heightAnchor.constraint(equalToConstant: 4),

            timerButton.centerYAnchor.constraint(equalTo: timerProgress.centerYAnchor),
            timerButton.trailingAnchor.constraint(equalTo: timerContainerView.trailingAnchor, constant: -12),
            timerButton.widthAnchor.constraint(equalToConstant: 60),
            timerButton.heightAnchor.constraint(equalToConstant: 28),
        ])
    }

    @objc private func timerButtonTapped() {
        if cookingTimer != nil {
            cookingTimer?.invalidate()
            cookingTimer = nil
            remainingSeconds = totalSeconds
            updateTimerLabel()
            timerProgress.setProgress(0, animated: false)
            timerButton.setTitle("Start", for: .normal)
        } else {
            timerButton.setTitle("Reset", for: .normal)
            cookingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                self?.tickTimer()
            }
        }
    }

    private func tickTimer() {
        guard remainingSeconds > 0 else {
            cookingTimer?.invalidate()
            cookingTimer = nil
            timerButton.setTitle("Done!", for: .normal)
            HelperFuncs.showToast(message: "Cooking time is up!", view: view)
            return
        }
        remainingSeconds -= 1
        updateTimerLabel()
        let elapsed = totalSeconds - remainingSeconds
        timerProgress.setProgress(Float(elapsed) / Float(totalSeconds), animated: true)
    }

    private func updateTimerLabel() {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        timerLabel.text = String(format: "%02d:%02d", m, s)
    }

    // MARK: - TableView

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        tableView == ingredientsTableView ? (recipe?.ingredients.count ?? 0) : (recipe?.instructions.count ?? 0)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == ingredientsTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "ingredientsCellID") as! IngredientsTableViewCell
            let text = recipe?.ingredients[indexPath.row] ?? ""
            cell.ingredientLable.attributedText = makeIngredientText(text)
            return cell
        } else {
            let cell = tableView.dequeueReusableCell(withIdentifier: "InstructionsCellID") as! InstructionsTableViewCell
            let text = recipe?.instructions[indexPath.row] ?? ""
            cell.instructionLable.attributedText = makeInstructionText(step: indexPath.row + 1, text: text)
            return cell
        }
    }

    // MARK: - Attributed Text

    private func makeIngredientText(_ text: String) -> NSAttributedString {
        let result = NSMutableAttributedString(
            string: "• ",
            attributes: [.foregroundColor: accentColor, .font: UIFont.systemFont(ofSize: 15, weight: .semibold)])
        result.append(NSAttributedString(
            string: text,
            attributes: [.foregroundColor: UIColor.appLabel, .font: UIFont.systemFont(ofSize: 15)]))
        return result
    }

    private func makeInstructionText(step: Int, text: String) -> NSAttributedString {
        let result = NSMutableAttributedString(
            string: "\(step). ",
            attributes: [.foregroundColor: accentColor, .font: UIFont.systemFont(ofSize: 15, weight: .bold)])
        result.append(NSAttributedString(
            string: text,
            attributes: [.foregroundColor: UIColor.appLabel, .font: UIFont.systemFont(ofSize: 15)]))
        return result
    }

    // MARK: - Image & Rating

    private func setImageRecipe() {
        recipeImage.layer.cornerRadius = 8
        recipeImage.clipsToBounds = true
        recipeImage.sd_setImage(with: recipe?.image)
    }

    private func setBarRatingWithRecipeRate() {
        guard let recipe = recipe, let currentUserRate = currentUserRate else { return }
        ratingBar.text = String(format: "(%.1f Avg)", recipe.rating)
        ratingBar.rating = currentUserRate
    }

    private func ratingBarTapped() {
        ratingBar.didTouchCosmos = { [weak self] userRate in
            guard let self else { return }
            self.writeUsersRateToDatabase(userRating: userRate)
            HelperFuncs.showToast(message: String(format: "You rated %.1f ★", userRate), view: self.view)
        }
    }

    // MARK: - Write Rating

    private func writeUsersRateToDatabase(userRating: Double) {
        guard let currentUserID = CurrentUser.shared.user?.id,
              let recipe = recipe else { return }
        var currentRecipe = recipe
        let userRate = Double(String(format: "%.1f", userRating))

        dataBaseRef.child("UsersRate").child(recipe.id).child(currentUserID).setValue(userRate)
        dataBaseRef.child("UsersRate").child(recipe.id).observeSingleEvent(of: .value) { [weak self] ratingsData in
            guard let self else { return }
            let ratingsAvg = HelperFuncs.calculateRecipeRating(ratingsData: ratingsData)
            self.ratingBar.text = String(format: "(%.1f Avg)", ratingsAvg)

            for i in 0..<MyData.shared.allMeatCuts.count {
                for x in 0..<(MyData.shared.allMeatCuts[i].recipes?.count ?? 0) {
                    if recipe.id == MyData.shared.allMeatCuts[i].recipes![x].id {
                        MyData.shared.allMeatCuts[i].recipes![x].rating = ratingsAvg
                        currentRecipe.rating = ratingsAvg
                        self.ratingDelegate?.ratingAverage(recipe: currentRecipe)
                    }
                }
            }
        }
    }
}
