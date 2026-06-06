//
//  ProfileController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 09/10/2019.
//  Copyright © 2019 YardenSwisa. All rights reserved.
//

import UIKit
import PhotosUI
import SDWebImage
import Firebase
import FirebaseDatabase
import FirebaseStorage

// MARK: - Remove Favorite Protocol
extension ProfileController: RemoveFavoriteProtocol {
    func removeFavorite(recipeId: String) {
        guard let index = CurrentUser.shared.user?.favoriteRecipes.firstIndex(where: { $0.id == recipeId }) else { return }
        profileCollectionView.deleteItems(at: [IndexPath(row: index, section: 0)])
        CurrentUser.shared.user?.removeFromFavorite(recipeId: recipeId)
        profileCollectionView.reloadData()
    }
}

// MARK: - Remove My Recipe Protocol
extension ProfileController: RemoveMyRecipeProtocol {
    func removeMyRecipe(recipeId: String) {
        if let index = CurrentUser.shared.user?.myRecipes.firstIndex(where: { $0.id == recipeId }) {
            profileCollectionView.deleteItems(at: [IndexPath(row: index, section: 0)])
        }
        CurrentUser.shared.user?.removeFromMyRecipes(recipeId: recipeId, vc: self)
        CurrentUser.shared.user?.removeFromFavorite(recipeId: recipeId)
        profileCollectionView.reloadData()
    }
}

// MARK: - PHPickerViewControllerDelegate
extension ProfileController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let result = results.first else { return }
        result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            guard let self, let image = object as? UIImage else { return }
            DispatchQueue.main.async {
                self.profileImageView.image = image.circleMasked
                self.uploadProfileImage(image)
            }
        }
    }
}

// MARK: - UIImagePickerControllerDelegate (camera only)
extension ProfileController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        guard let image = info[.originalImage] as? UIImage else {
            picker.dismiss(animated: true)
            return
        }
        profileImageView.image = image.circleMasked
        uploadProfileImage(image)
        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

// MARK: - Class
class ProfileController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {

    // MARK: - Outlets
    @IBOutlet weak var profileCollectionView: UICollectionView!
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var userNameLabel: UILabel!
    @IBOutlet weak var segmentCV: UISegmentedControl!

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        profileCollectionView.delegate = self
        profileCollectionView.dataSource = self

        if let user = CurrentUser.shared.user {
            userNameLabel.text = "\(user.firstName ?? "") \(user.lastName ?? "")".trimmingCharacters(in: .whitespaces)
        }
        checkAndLoadProfileImage()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let instructionsVC = segue.destination as? InstructionsController,
           let recipe = sender as? Recipe {
            instructionsVC.recipe = recipe
        }
    }

    // MARK: - Actions
    @IBAction func segmentTapped(_ sender: UISegmentedControl) {
        profileCollectionView.reloadData()
    }

    @IBAction func addImageTapped(_ sender: UIButton) {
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

    // MARK: - CollectionView
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        switch segmentCV.selectedSegmentIndex {
        case 0: return CurrentUser.shared.user?.favoriteRecipes.count ?? 0
        case 1: return CurrentUser.shared.user?.myRecipes.count ?? 0
        default: return 0
        }
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = profileCollectionView.dequeueReusableCell(withReuseIdentifier: "favoriteCell", for: indexPath) as! FavoriteViewCell
        let recipe: Recipe?
        switch segmentCV.selectedSegmentIndex {
        case 0: recipe = CurrentUser.shared.user?.favoriteRecipes[indexPath.row]
        case 1: recipe = CurrentUser.shared.user?.myRecipes[indexPath.row]
        default: recipe = nil
        }
        if let recipe = recipe {
            cell.populate(recipe: recipe, vc: self, segmentIndex: segmentCV.selectedSegmentIndex)
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let recipe: Recipe?
        switch segmentCV.selectedSegmentIndex {
        case 0: recipe = CurrentUser.shared.user?.favoriteRecipes[indexPath.row]
        case 1: recipe = CurrentUser.shared.user?.myRecipes[indexPath.row]
        default: recipe = nil
        }
        if let recipe = recipe {
            performSegue(withIdentifier: "profileToInstructions", sender: recipe)
        }
    }

    // MARK: - Profile Image
    private func checkAndLoadProfileImage() {
        guard let url = CurrentUser.shared.user?.image else { return }
        HelperFuncs.getData(from: url) { [weak self] data, _, error in
            guard let data, error == nil, let image = UIImage(data: data) else { return }
            DispatchQueue.main.async {
                self?.profileImageView.image = image.circleMasked
            }
        }
    }

    private func uploadProfileImage(_ image: UIImage) {
        guard let uid = CurrentUser.shared.user?.id,
              let imageData = image.jpegData(compressionQuality: 0.5) else { return }
        let storageRef = Storage.storage().reference().child("images/profileImage/\(uid)")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        storageRef.putData(imageData, metadata: metadata) { [weak self] _, error in
            if let error {
                HelperFuncs.showToast(message: error.localizedDescription, view: self?.view ?? UIView())
            }
        }
    }
}
