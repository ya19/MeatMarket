//
//  CreateRecipeController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 03/04/2020.
//  Copyright © 2020 YardenSwisa. All rights reserved.
//

import UIKit
import PhotosUI
import Firebase

// MARK: - Popup Data Delegate
extension CreateRecipeController: MovePopupsDataToCreateRecipe {
    func getIngredients(ingredients: [String]) {
        userRecipeIngredients = ingredients
        ingredientsCheckIV.image = checkImage
    }

    func getInstructions(instructions: [String]) {
        userRecipeInstructions = instructions
        instructionsCheckIV.image = checkImage
    }
}

// MARK: - UIPickerView
extension CreateRecipeController: UIPickerViewDelegate, UIPickerViewDataSource {
    func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        allMeatCuts?.count ?? 0
    }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        userRecipeMeatCut = allMeatCuts?[row].name ?? ""
        idPickerMeatCut = allMeatCuts?[row].id ?? ""
    }

    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        allMeatCuts?[row].name
    }
}

// MARK: - PHPickerViewControllerDelegate (Photo Library)
extension CreateRecipeController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let result = results.first else { return }
        result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            guard let self, let image = object as? UIImage else { return }
            DispatchQueue.main.async {
                self.recipeImageIV.image = image
                self.userRecipeImage = image
                self.recipeImageCheckIV.image = self.checkImage
            }
        }
    }
}

// MARK: - UIImagePickerControllerDelegate (Camera)
extension CreateRecipeController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        guard let image = info[.originalImage] as? UIImage else {
            picker.dismiss(animated: true)
            return
        }
        recipeImageIV.image = image
        userRecipeImage = image
        recipeImageCheckIV.image = checkImage
        picker.dismiss(animated: true)
    }
}

// MARK: - Class
class CreateRecipeController: UIViewController {

    // MARK: - Outlets
    @IBOutlet weak var meatCutPicker: UIPickerView!
    @IBOutlet weak var recipeNameTF: UITextField!
    @IBOutlet weak var levelSegment: UISegmentedControl!
    @IBOutlet weak var ingredientsBtn: UIButton!
    @IBOutlet weak var instructionsBtn: UIButton!
    @IBOutlet weak var recipeImageIV: UIImageView!
    @IBOutlet weak var recipeImageCheckIV: UIImageView!
    @IBOutlet weak var ingredientsCheckIV: UIImageView!
    @IBOutlet weak var instructionsCheckIV: UIImageView!
    @IBOutlet weak var createRecipeBtn: UIButton!
    @IBOutlet weak var recipeTimePicker: UIDatePicker!

    // MARK: - Properties
    var allMeatCuts: [MeatCut]?
    var userRecipeMeatCut = ""
    var userRecipeLevel: Levels = .EASY
    var userRecipeIngredients: [String] = []
    var userRecipeInstructions: [String] = []
    var userRecipeImage: UIImage?
    let checkImage = #imageLiteral(resourceName: "icons8-checked-1")
    var idPickerMeatCut = ""

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        meatCutPicker.delegate = self
        meatCutPicker.dataSource = self
        recipeTimePicker.datePickerMode = .countDownTimer
        recipeTimePicker.minuteInterval = 5
        observeKeybordForPushUpTheView()
        hideKeyboardWhenTappedAround()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        createRecipeBtn.layer.cornerRadius = 8
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        removeKeyboardObservers()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ingredientsCreateID" {
            let vc = segue.destination as! PopUpIngredientsController
            vc.delegate = self
            vc.userIngredients = userRecipeIngredients
        } else if segue.identifier == "instructionsCreateID" {
            let vc = segue.destination as! PopUpInstructionsController
            vc.delegateUserInstruction = self
            vc.userInstructions = userRecipeInstructions
        }
    }

    // MARK: - Actions
    @IBAction func recipeLevelSelected(_ sender: UISegmentedControl) {
        userRecipeLevel = Levels(rawValue: sender.selectedSegmentIndex) ?? .EASY
    }

    @IBAction func recipeImageTapped(_ sender: UIButton) {
        let alert = UIAlertController(title: "Photo Source", message: nil, preferredStyle: .actionSheet)
        alert.popoverPresentationController?.sourceView = sender

        alert.addAction(UIAlertAction(title: "Camera", style: .default) { [weak self] _ in
            guard let self else { return }
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                HelperFuncs.showToast(message: "Camera not available on this device", view: self.view)
                return
            }
            let picker = UIImagePickerController()
            picker.delegate = self
            picker.sourceType = .camera
            self.present(picker, animated: true)
        })

        alert.addAction(UIAlertAction(title: "Photo Library", style: .default) { [weak self] _ in
            var config = PHPickerConfiguration()
            config.selectionLimit = 1
            config.filter = .images
            let picker = PHPickerViewController(configuration: config)
            picker.delegate = self
            self?.present(picker, animated: true)
        })

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    @IBAction func createRecipeTapped(_ sender: UIButton) {
        guard let currentUser = CurrentUser.shared.user else { return }
        guard let recipeName = recipeNameTF.text, !recipeName.isEmpty else {
            HelperFuncs.showToast(message: "Please enter a recipe name", view: view)
            return
        }
        let minutes = Int(recipeTimePicker.countDownDuration / 60)
        guard minutes > 1 else {
            HelperFuncs.showToast(message: "Please choose a cooking time", view: view)
            return
        }
        guard recipeImageCheckIV.image != nil else {
            HelperFuncs.showToast(message: "Please choose a recipe image", view: view)
            return
        }
        guard !userRecipeIngredients.isEmpty else {
            HelperFuncs.showToast(message: "Please add at least one ingredient", view: view)
            return
        }
        guard !userRecipeInstructions.isEmpty else {
            HelperFuncs.showToast(message: "Please add at least one instruction", view: view)
            return
        }
        if userRecipeMeatCut.isEmpty {
            userRecipeMeatCut = allMeatCuts?[0].name ?? ""
            idPickerMeatCut = allMeatCuts?[0].id ?? ""
        }

        let databaseRef = Database.database().reference()
        guard let autoKey = databaseRef.child("AllRecipes").childByAutoId().key else { return }

        let userRecipe = Recipe(
            id: autoKey,
            name: recipeName,
            imageName: recipeName.replacingOccurrences(of: " ", with: "_").lowercased(),
            image: nil,
            ingredients: userRecipeIngredients,
            instructions: userRecipeInstructions,
            level: userRecipeLevel,
            time: "\(minutes)",
            rating: 1.0,
            creator: currentUser.id,
            meatcutID: idPickerMeatCut,
            meatcutName: userRecipeMeatCut)

        let postRecipe: [String: Any] = [
            "id": userRecipe.id,
            "image": userRecipe.imageName,
            "ingredients": userRecipe.ingredients,
            "instructions": userRecipe.instructions,
            "level": userRecipe.level.rawValue,
            "name": userRecipe.name,
            "time": userRecipe.time,
            "creator": currentUser.id ?? "",
            "meatcutID": userRecipe.meatcutID,
            "meatcutName": userRecipeMeatCut
        ]

        guard let imageData = userRecipeImage?.jpegData(compressionQuality: 0.5) else { return }
        let storageRef = Storage.storage().reference().child("images/recipesImages/\(autoKey).jpeg")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        storageRef.putData(imageData, metadata: metadata) { [weak self] _, error in
            guard let self else { return }
            if let error {
                HelperFuncs.showToast(message: error.localizedDescription, view: self.view)
                return
            }
            databaseRef.child("AllRecipes").child(autoKey).setValue(postRecipe)
            databaseRef.child("Recipes").child(self.idPickerMeatCut).updateChildValues([autoKey: "x"])
            databaseRef.child("MyRecipes").child(currentUser.id ?? "").updateChildValues([autoKey: "x"])
            CurrentUser.shared.user?.myRecipes.append(userRecipe)
            HelperFuncs.showToast(message: "Recipe created!", view: self.view)
            self.resetAllFields()
        }
    }

    // MARK: - Helpers
    private func resetAllFields() {
        meatCutPicker.selectRow(0, inComponent: 0, animated: true)
        recipeNameTF.text = ""
        levelSegment.selectedSegmentIndex = 0
        recipeTimePicker.countDownDuration = 60
        recipeImageCheckIV.image = nil
        ingredientsCheckIV.image = nil
        instructionsCheckIV.image = nil
        recipeImageIV.image = nil
        userRecipeMeatCut = allMeatCuts?[0].name ?? ""
        idPickerMeatCut = allMeatCuts?[0].id ?? ""
        userRecipeLevel = .EASY
        userRecipeIngredients = []
        userRecipeInstructions = []
        userRecipeImage = nil
    }
}
