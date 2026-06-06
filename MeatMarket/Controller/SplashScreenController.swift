//
//  SplashScreenController.swift
//  MeatMarket
//
//  Created by YardenSwisa on 09/10/2019.
//  Copyright © 2019 YardenSwisa. All rights reserved.
//

import UIKit
import FirebaseDatabase
import FirebaseStorage
import Firebase
import SDWebImage

class SplashScreenController: UIViewController {

    // MARK: - Outlets
    @IBOutlet weak var splashScreenImageGIF: UIImageView!

    // MARK: - Properties
    private var serverMeatCutsCount = 0
    private var allMeatCuts: [MeatCut] = []
    private var allRecipesURL: [String: URL] = [:]
    private var allRecipesSize = 0
    private var serverRecipesCount = 0
    private var currentAllMeatCuts: [String: MeatCut] = [:]
    private var myRecipes: [String: [Recipe]] = [:]
    private var credits: [String: String] = [:]
    private var readCredits = false
    private var once = true
    private var startTimerOnce = true

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadSplashGIF()
        readRealTimeDatabase()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let dictionary = sender as? [String: Any] else { return }
        let meatCuts = dictionary["meatCuts"] as! [MeatCut]
        let creditsDict = dictionary["credits"] as? [String: String]

        if let navigationVC = segue.destination as? NavigationController {
            MyData.shared.allMeatCuts = meatCuts
            navigationVC.credits = creditsDict
        } else if let loginVC = segue.destination as? LoginController {
            MyData.shared.allMeatCuts = meatCuts
            loginVC.allRecipesURL = dictionary["allRecipesURL"] as? [String: URL]
            loginVC.credits = creditsDict
        }
    }

    // MARK: - Splash GIF
    private func loadSplashGIF() {
        Storage.storage().reference().child("images/gif/cowSplashScreen.gif").downloadURL { [weak self] url, _ in
            guard let url else { return }
            DispatchQueue.main.async {
                self?.splashScreenImageGIF.sd_setImage(with: url)
            }
        }
    }

    // MARK: - Load Data
    private func readRealTimeDatabase() {
        readCredits = false
        credits = [:]

        let storageRecipesRef = Storage.storage().reference().child("images/recipesImages/")
        let db = Database.database().reference()

        db.child("Credits").child("RecipesCredits").observeSingleEvent(of: .value) { [weak self] data in
            guard let self, let dict = data.value as? [String: String] else { return }
            self.credits = dict
            self.readCredits = true
        }

        db.child("MeatCuts").observeSingleEvent(of: .value) { [weak self] meatCutsData in
            guard let self, let meatCuts = meatCutsData.value as? [String: Any] else { return }
            self.allMeatCuts = []
            self.serverMeatCutsCount = meatCuts.count

            for meatCutID in meatCuts.keys {
                self.myRecipes[meatCutID] = []

                db.child("Recipes").child(meatCutID).observeSingleEvent(of: .value) { [weak self] recipesData in
                    guard let self, let recipeKeys = recipesData.value as? [String: Any] else { return }
                    self.serverRecipesCount += recipeKeys.count

                    for recipeId in recipeKeys.keys {
                        db.child("UsersRate").child(recipeId).observeSingleEvent(of: .value) { ratingsData in
                            let ratingsAvg = HelperFuncs.calculateRecipeRating(ratingsData: ratingsData)

                            db.child("AllRecipes").child(recipeId).observeSingleEvent(of: .value) { [weak self] snapshot in
                                guard let self, let data = snapshot.value as? [String: Any] else { return }
                                let recipe = Recipe(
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
                                    meatcutName: data["meatcutName"] as? String ?? "")
                                self.myRecipes[meatCutID]?.append(recipe)
                                self.allRecipesSize += 1

                                storageRecipesRef.child("\(recipe.id).jpeg").downloadURL { [weak self] url, _ in
                                    self?.allRecipesURL[recipe.id] = url
                                }
                            }
                        }
                    }

                    if let cut = meatCuts[meatCutID] as? [String: Any] {
                        let meatCut = MeatCut(
                            id: cut["id"] as? String ?? meatCutID,
                            name: cut["name"] as? String ?? "",
                            image: nil,
                            recipes: nil)
                        self.currentAllMeatCuts[meatCutID] = meatCut
                    }

                    if self.startTimerOnce {
                        self.startTimerOnce = false
                        Timer.scheduledTimer(
                            timeInterval: 0.1,
                            target: self,
                            selector: #selector(self.checkRecipesCount(_:)),
                            userInfo: nil,
                            repeats: true)
                    }
                }
            }
        }
    }

    // MARK: - Polling

    @objc private func checkRecipesCount(_ timer: Timer) {
        guard allRecipesSize == serverRecipesCount else { return }
        timer.invalidate()
        let meatCutsStorageRef = Storage.storage().reference().child("images/png/")
        for (meatCutId, meatCut) in currentAllMeatCuts {
            meatCutsStorageRef.child("\(meatCut.name).png").downloadURL { [weak self] url, error in
                guard let self, let url, error == nil else { return }
                let fullCut = MeatCut(
                    id: meatCut.id,
                    name: meatCut.name,
                    image: url,
                    recipes: self.myRecipes[meatCutId] ?? [])
                self.allMeatCuts.append(fullCut)
            }
        }
        Timer.scheduledTimer(
            timeInterval: 0.3,
            target: self,
            selector: #selector(self.loadDataEvery(_:)),
            userInfo: nil,
            repeats: true)
    }

    @objc private func loadDataEvery(_ timer: Timer) {
        guard serverMeatCutsCount == allMeatCuts.count,
              allRecipesSize == allRecipesURL.count,
              readCredits else { return }
        timer.invalidate()

        let meatCuts: [MeatCut] = allMeatCuts.map { cut in
            let recipes = (cut.recipes ?? []).map { recipe -> Recipe in
                var r = recipe
                r.image = allRecipesURL[recipe.id]
                return r
            }
            return MeatCut(id: cut.id, name: cut.name, image: cut.image, recipes: recipes)
        }
        checkUserStateLogin(meatCuts: meatCuts)
    }

    // MARK: - Auth State

    private func checkUserStateLogin(meatCuts: [MeatCut]) {
        liveRating()
        once = false
        let dic: [String: Any] = [
            "meatCuts": meatCuts,
            "allRecipesURL": allRecipesURL,
            "credits": credits
        ]
        if Auth.auth().currentUser != nil {
            CurrentUser.shared.configure(
                userId: Auth.auth().currentUser!.uid,
                segueId: "splashScreenToNavigation",
                meatCuts: meatCuts,
                allRecipesURL: allRecipesURL,
                vc: self,
                credits: credits)
        } else {
            performSegue(withIdentifier: "splashScreenToLogin", sender: dic)
        }
    }

    private func liveRating() {
        let dataRef = Database.database().reference()
        for i in 0..<MyData.shared.allMeatCuts.count {
            for x in 0..<(MyData.shared.allMeatCuts[i].recipes?.count ?? 0) {
                let recipe = MyData.shared.allMeatCuts[i].recipes![x]
                dataRef.child("UsersRate").child(recipe.id).observe(.value) { ratingsData in
                    MyData.shared.allMeatCuts[i].recipes![x].rating =
                        HelperFuncs.calculateRecipeRating(ratingsData: ratingsData)
                }
            }
        }
    }
}
