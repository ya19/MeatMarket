//
//  MainScreenController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 09/10/2019.
//  Copyright © 2019 YardenSwisa. All rights reserved.
//

import UIKit
import SDWebImage
import Firebase

class MainScreenController: UIViewController {

    // MARK: - Properties
    var allMeatCuts: [MeatCut]?

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        if MyData.shared.initRecipeObserverOnce {
            MyData.shared.initRecipeObserverOnce = false
            allRecipesObserve()
        }
        setupTrendingButton()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        allMeatCuts = MyData.shared.allMeatCuts.sorted { $0.name.lowercased() < $1.name.lowercased() }
    }

    // MARK: - Trending Button
    private func setupTrendingButton() {
        let button = UIBarButtonItem(
            image: UIImage(systemName: "flame.fill"),
            style: .plain,
            target: self,
            action: #selector(trendingTapped))
        button.tintColor = .appAccent
        // Inject into the parent PageRootController's nav item since we live inside a UIPageViewController
        DispatchQueue.main.async { [weak self] in
            self?.parent?.navigationItem.rightBarButtonItem = button
        }
    }

    @objc private func trendingTapped() {
        let trendingVC = TrendingRecipesController()
        navigationController?.pushViewController(trendingVC, animated: true)
    }

    // MARK: - Segues
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let recipesVC = segue.destination as? RecipesController,
           let recipes = sender as? [Recipe] {
            recipesVC.allRecipes = recipes
        }
    }

    // MARK: - Meat Cut Actions
    @IBAction func brisketTapped(_ sender: UIButton)     { showRecipes(for: 0) }
    @IBAction func chuckTapped(_ sender: UIButton)       { showRecipes(for: 1) }
    @IBAction func filletTapped(_ sender: UIButton)      { showRecipes(for: 2) }
    @IBAction func flankTapped(_ sender: UIButton)       { showRecipes(for: 3) }
    @IBAction func plateTapped(_ sender: UIButton)       { showRecipes(for: 4) }
    @IBAction func porterhouseTapped(_ sender: UIButton) { showRecipes(for: 5) }
    @IBAction func ribTapped(_ sender: UIButton)         { showRecipes(for: 6) }
    @IBAction func roundTapped(_ sender: UIButton)       { showRecipes(for: 7) }
    @IBAction func shankTapped(_ sender: UIButton)       { showRecipes(for: 8) }
    @IBAction func sirloinTapped(_ sender: UIButton)     { showRecipes(for: 9) }

    private func showRecipes(for index: Int) {
        guard let cuts = allMeatCuts, index < cuts.count else { return }
        performSegue(withIdentifier: "meatCutsToRecipes", sender: cuts[index].recipes ?? [])
    }

    // MARK: - Live Recipe Observer
    private func allRecipesObserve() {
        let allRecipesRef = Database.database().reference().child("AllRecipes")
        let usersRateRef = Database.database().reference().child("UsersRate")
        let storageRef = Storage.storage().reference().child("/images/recipesImages/")

        allRecipesRef.observe(.value) { [weak self] snapshot in
            guard let self, let allRecipes = snapshot.value as? [String: Any] else { return }
            for recipeId in allRecipes.keys {
                usersRateRef.child(recipeId).observeSingleEvent(of: .value) { ratingsData in
                    let ratingsAvg = HelperFuncs.calculateRecipeRating(ratingsData: ratingsData)
                    allRecipesRef.child(recipeId).observeSingleEvent(of: .value) { dataSnapshot in
                        guard let data = dataSnapshot.value as? [String: Any] else { return }
                        var recipe = Recipe(
                            id: data["id"] as? String ?? recipeId,
                            name: data["name"] as? String ?? "",
                            imageName: data["image"] as? String ?? "",
                            image: nil,
                            ingredients: data["ingredients"] as? [String] ?? [],
                            instructions: data["instructions"] as? [String] ?? [],
                            level: Levels(rawValue: data["level"] as? Int ?? 0) ?? .EASY,
                            time: data["time"] as? String ?? "0",
                            rating: ratingsAvg,
                            creator: data["creator"] as? String,
                            meatcutID: data["meatcutID"] as? String ?? "",
                            meatcutName: data["meatcutName"] as? String)

                        storageRef.child("\(recipe.id).jpeg").downloadURL { url, error in
                            guard let url, error == nil else { return }
                            recipe.image = url
                            if !self.recipeExistsInAllMeatCuts(recipe) {
                                for i in 0..<MyData.shared.allMeatCuts.count {
                                    if MyData.shared.allMeatCuts[i].id == recipe.meatcutID {
                                        MyData.shared.allMeatCuts[i].recipes?.append(recipe)
                                        self.allMeatCuts = MyData.shared.allMeatCuts
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func recipeExistsInAllMeatCuts(_ recipe: Recipe) -> Bool {
        (allMeatCuts ?? []).flatMap { $0.recipes ?? [] }.contains { $0.id == recipe.id }
    }
}
