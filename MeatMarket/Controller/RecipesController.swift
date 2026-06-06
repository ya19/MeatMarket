//
//  RecipesViewController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 12/10/2019.
//  Copyright © 2019 YardenSwisa. All rights reserved.
//

import UIKit
import Firebase

class RecipesController: UIViewController, UICollectionViewDelegate, UICollectionViewDataSource, RatingProtocol {

    // MARK: - Outlets
    @IBOutlet weak var recipeCollectionView: UICollectionView!

    // MARK: - Properties
    var allRecipes: [Recipe]?
    var meatCutName = ""

    private var searchController = UISearchController(searchResultsController: nil)
    private var filteredRecipes: [Recipe] = []

    private var isSearching: Bool {
        searchController.isActive && !(searchController.searchBar.text?.isEmpty ?? true)
    }

    private var displayedRecipes: [Recipe] {
        isSearching ? filteredRecipes : (allRecipes ?? [])
    }

    // MARK: - Sort
    private enum SortMode: String {
        case name = "Name"
        case ratingDesc = "Top Rated"
        case timeAsc = "Quickest"
    }
    private var sortMode: SortMode = .name {
        didSet { applySort(); recipeCollectionView.reloadData() }
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        recipeCollectionView.delegate = self
        recipeCollectionView.dataSource = self

        meatCutName = allRecipes?.first?.meatcutName ?? ""
        title = meatCutName.isEmpty ? "Recipes" : "Recipes – \(meatCutName.capitalized)"

        applySort()
        setupSearchController()
        setupSortButton()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cellVisuality()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let instructionsVC = segue.destination as? InstructionsController,
              let sender = sender as? [String: Any],
              let recipe = sender["recipe"] as? Recipe,
              let currentUserRate = sender["currentUserRate"] as? Double else { return }
        instructionsVC.ratingDelegate = self
        instructionsVC.recipe = recipe
        instructionsVC.currentUserRate = currentUserRate
    }

    // MARK: - Search
    private func setupSearchController() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search recipes…"
        navigationItem.searchController = searchController
        definesPresentationContext = true
    }

    // MARK: - Sort
    private func setupSortButton() {
        let sortAction = { [weak self] (mode: SortMode) -> UIAction in
            UIAction(title: mode.rawValue) { _ in self?.sortMode = mode }
        }
        let menu = UIMenu(title: "Sort by", children: [
            sortAction(.name),
            sortAction(.ratingDesc),
            sortAction(.timeAsc)
        ])
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "arrow.up.arrow.down"),
            menu: menu)
    }

    private func applySort() {
        switch sortMode {
        case .name:
            allRecipes?.sort { $0.name.lowercased() < $1.name.lowercased() }
        case .ratingDesc:
            allRecipes?.sort { $0.rating > $1.rating }
        case .timeAsc:
            allRecipes?.sort { (Int($0.time) ?? 0) < (Int($1.time) ?? 0) }
        }
    }

    // MARK: - RatingProtocol
    func ratingAverage(recipe: Recipe) {
        for i in 0..<MyData.shared.allMeatCuts.count {
            for x in 0..<(MyData.shared.allMeatCuts[i].recipes?.count ?? 0) {
                if recipe.id == MyData.shared.allMeatCuts[i].recipes![x].id {
                    MyData.shared.allMeatCuts[i].recipes![x].rating = recipe.rating
                }
            }
        }
        if let x = allRecipes?.firstIndex(where: { $0.id == recipe.id }) {
            allRecipes?[x].rating = recipe.rating
        }
        recipeCollectionView.reloadData()
    }

    func updateRates(recipeId: String) -> Double {
        for meatcut in MyData.shared.allMeatCuts {
            if let recipe = meatcut.recipes?.first(where: { $0.id == recipeId }) {
                return recipe.rating
            }
        }
        return 0.0
    }

    // MARK: - CollectionView
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        displayedRecipes.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "recipeCellID", for: indexPath) as! RecipeViewCell
        var recipe = displayedRecipes[indexPath.row]
        recipe.rating = updateRates(recipeId: recipe.id)
        cell.populate(recipe: recipe)
        cell.vc = self
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let recipe = displayedRecipes[indexPath.row]
        var dic: [String: Any] = ["recipe": recipe]
        Database.database().reference()
            .child("UsersRate")
            .child(recipe.id)
            .child(CurrentUser.shared.user?.id ?? "")
            .observeSingleEvent(of: .value) { [weak self] data in
                dic["currentUserRate"] = (data.value as? Double) ?? 1.0
                self?.performSegue(withIdentifier: "recipesToInstructions", sender: dic)
            } withCancel: { [weak self] _ in
                dic["currentUserRate"] = 1.0
                self?.performSegue(withIdentifier: "recipesToInstructions", sender: dic)
            }
    }

    // MARK: - Layout
    func cellVisuality() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.itemSize = CGSize(
            width: recipeCollectionView.bounds.width * 0.9,
            height: recipeCollectionView.bounds.height * 0.40)
        layout.minimumLineSpacing = 25
        recipeCollectionView.setCollectionViewLayout(layout, animated: false)
        recipeCollectionView.reloadData()
    }
}

// MARK: - UISearchResultsUpdating
extension RecipesController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        let query = searchController.searchBar.text?.lowercased() ?? ""
        filteredRecipes = (allRecipes ?? []).filter {
            $0.name.lowercased().contains(query) ||
            ($0.meatcutName?.lowercased().contains(query) ?? false) ||
            $0.ingredients.contains { $0.lowercased().contains(query) }
        }
        recipeCollectionView.reloadData()
    }
}
