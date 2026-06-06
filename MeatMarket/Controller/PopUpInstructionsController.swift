//
//  PopUpInstructionsController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 21/04/2020.
//  Copyright © 2020 YardenSwisa. All rights reserved.
//

import UIKit

class PopUpInstructionsController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    // MARK: - Outlets
    @IBOutlet weak var instructionTF: UITextField!
    @IBOutlet weak var instructionsTV: UITableView!

    // MARK: - Properties
    var userInstructions: [String] = []
    weak var delegateUserInstruction: MovePopupsDataToCreateRecipe?

    private let accentColor = UIColor.appAccent

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        instructionsTV.delegate = self
        instructionsTV.dataSource = self
        instructionsTV.setNoDataMassege(EnterMassege: "Add instructions…")
        instructionTF.becomeFirstResponder()
        textFieldSetup()
        hideKeyboardWhenTappedAround()
    }

    // MARK: - Actions
    @IBAction func addInstructionTapped(_ sender: UIButton) {
        guard let text = instructionTF.text, !text.isEmpty else {
            HelperFuncs.showToast(message: "Please enter an instruction", view: view)
            return
        }
        userInstructions.append(text)
        delegateUserInstruction?.getInstructions(instructions: userInstructions)
        instructionTF.text = ""
        instructionTF.becomeFirstResponder()
        instructionsTV.reloadData()
    }

    // MARK: - TableView
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        userInstructions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "createInstructionsCellID") as! CreateRecipeInstrcuctionTableViewCell
        cell.backgroundColor = .clear
        cell.instructionCellLabel?.attributedText = makeInstructionText(step: indexPath.row + 1, text: userInstructions[indexPath.row])
        instructionsTV.removeNoDataMassege()
        instructionsTV.setNoDataMassege(EnterMassege: "Swipe left to remove")
        return cell
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        userInstructions.remove(at: indexPath.row)
        delegateUserInstruction?.getInstructions(instructions: userInstructions)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }

    // MARK: - Helpers
    private func makeInstructionText(step: Int, text: String) -> NSAttributedString {
        let result = NSMutableAttributedString(
            string: "\(step). ",
            attributes: [.foregroundColor: accentColor, .font: UIFont.systemFont(ofSize: 15, weight: .bold)])
        result.append(NSAttributedString(
            string: text,
            attributes: [.foregroundColor: UIColor.appLabel]))
        return result
    }

    private func textFieldSetup() {
        instructionTF.borderStyle = .roundedRect
        instructionTF.attributedPlaceholder = NSAttributedString(
            string: "Enter instruction…",
            attributes: [.foregroundColor: UIColor.placeholderText])
    }
}
