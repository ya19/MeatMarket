//
//  PopUpIngredientsViewController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 11/04/2020.
//  Copyright © 2020 YardenSwisa. All rights reserved.
//

import UIKit

// MARK: - Protocol
protocol MovePopupsDataToCreateRecipe: AnyObject {
    func getIngredients(ingredients: [String])
    func getInstructions(instructions: [String])
}

// MARK: - Class
class PopUpIngredientsController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    // MARK: - Outlets
    @IBOutlet weak var ingredientsTV: UITableView!
    @IBOutlet weak var ingredientsTF: UITextField!

    // MARK: - Properties
    var userIngredients: [String] = []
    weak var delegate: MovePopupsDataToCreateRecipe?

    private let accentColor = UIColor.appAccent

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        ingredientsTV.delegate = self
        ingredientsTV.dataSource = self
        ingredientsTV.setNoDataMassege(EnterMassege: "Add ingredients…")
        ingredientsTF.becomeFirstResponder()
        textFieldSetup()
        hideKeyboardWhenTappedAround()
    }

    // MARK: - Actions
    @IBAction func addIngredientTapped(_ sender: UIButton) {
        guard let text = ingredientsTF.text, !text.isEmpty else {
            HelperFuncs.showToast(message: "Please enter an ingredient", view: view)
            return
        }
        userIngredients.append(text)
        delegate?.getIngredients(ingredients: userIngredients)
        ingredientsTF.text = ""
        ingredientsTF.becomeFirstResponder()
        ingredientsTV.reloadData()
    }

    // MARK: - TableView
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        userIngredients.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "createIngredientsCellID") as! CreateRecipeIngredientsTableViewCell
        cell.backgroundColor = .clear
        cell.labelCell.attributedText = makeIngredientText(userIngredients[indexPath.row])
        ingredientsTV.removeNoDataMassege()
        ingredientsTV.setNoDataMassege(EnterMassege: "Swipe left to remove")
        return cell
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        userIngredients.remove(at: indexPath.row)
        delegate?.getIngredients(ingredients: userIngredients)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }

    // MARK: - Helpers
    private func makeIngredientText(_ text: String) -> NSAttributedString {
        let result = NSMutableAttributedString(
            string: "• ",
            attributes: [.foregroundColor: accentColor, .font: UIFont.systemFont(ofSize: 15, weight: .semibold)])
        result.append(NSAttributedString(
            string: text,
            attributes: [.foregroundColor: UIColor.appLabel]))
        return result
    }

    private func textFieldSetup() {
        ingredientsTF.borderStyle = .roundedRect
        ingredientsTF.attributedPlaceholder = NSAttributedString(
            string: "Enter ingredient…",
            attributes: [.foregroundColor: UIColor.placeholderText])
    }
}
