//
//  User.swift
//  MeatMarket
//  Copyright © 2019 YardenSwisa. All rights reserved.


import UIKit
import Firebase

class User: CustomStringConvertible{
    
    //MARK: Properties
    var id:String?
    var firstName:String?
    var lastName:String?
    var email:String?
    var image:URL?
    var timeStamp: TimeInterval?
    var favoriteRecipes:[Recipe]
    var myRecipes:[Recipe]
    var description: String{
        return "id: \(id!) , firstName: \(firstName!) ,lastName: \(lastName!), Email: \(email!), timeStemp: \(String(describing: timeStamp))"
    }
    
    //MARK: Constructor
    init(){
        print("User init")
        self.id = nil
        self.firstName = nil
        self.lastName = nil
        self.email = nil
        self.timeStamp = nil
        self.image = nil
        self.favoriteRecipes = []
        self.myRecipes = []
    }
    
    //MARK: Clear func
    func clear(){
        self.id = nil
        self.firstName = nil
        self.lastName = nil
        self.email = nil
        self.image = nil
        self.timeStamp = nil
        self.favoriteRecipes = []
        self.myRecipes = []
    }
    
    //MARK: Load Current User Details
    func loadCurrentUserDetails(id:String, firstName:String, lastName:String, email:String, timeStemp:TimeInterval?) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.timeStamp = timeStemp
        self.favoriteRecipes = []
        self.myRecipes = []
    }
    
    //MARK: Add/Remove Favorite
    func addToFavorite(recipe:Recipe){
        var alreadyHasIt = false
        for myRecipe in favoriteRecipes{
            if myRecipe.id == recipe.id{
                alreadyHasIt = true
            }
        }
        if !alreadyHasIt{
            self.favoriteRecipes.append(recipe)
        }
    }
    func removeFromFavorite(recipeId:String){
        var remember = -1
        for i in 0 ..< self.favoriteRecipes.count{
            if self.favoriteRecipes[i].id == recipeId{
                remember = i
            }
        }
        if remember != -1{
            self.favoriteRecipes.remove(at: remember)
        }
    }
    
    //MARK: Add/Remove myRecipes
    func addToMyRecipes(recipe: Recipe, view: UIView) {
        let nameExists = myRecipes.contains { $0.name.lowercased() == recipe.name.lowercased() }
        if nameExists {
            HelperFuncs.showToast(message: "Recipe name already exists. Choose another name.", view: view)
        } else {
            myRecipes.append(recipe)
        }
    }

    func removeFromMyRecipes(recipeId: String, vc: UIViewController) {
        guard let index = myRecipes.firstIndex(where: { $0.id == recipeId }) else { return }
        myRecipes.remove(at: index)
    }
    
    //MARK: Set Recipe/ImageUrl
    func setRecipes(favorite:[Recipe], allMyRecipes:[Recipe]){
        self.favoriteRecipes = favorite
        self.myRecipes = allMyRecipes
        
    }
    func setImageUrl(url:URL?){
        self.image = url
    }
    
    
    
}


