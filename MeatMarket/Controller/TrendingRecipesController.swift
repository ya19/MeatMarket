//
//  TrendingRecipesController.swift
//  MeatMarket
//

import UIKit
import SDWebImage

class TrendingRecipesController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    // MARK: - Properties
    private var topRecipes: [Recipe] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Top Rated"
        view.backgroundColor = .systemBackground

        topRecipes = MyData.shared.allMeatCuts
            .flatMap { $0.recipes ?? [] }
            .sorted { $0.rating > $1.rating }
            .prefix(20)
            .map { $0 }

        setupTableView()
    }

    // MARK: - Setup
    private func setupTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(TrendingRecipeCell.self, forCellReuseIdentifier: TrendingRecipeCell.reuseID)
        tableView.rowHeight = 88
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    // MARK: - TableView
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        topRecipes.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TrendingRecipeCell.reuseID, for: indexPath) as! TrendingRecipeCell
        cell.configure(recipe: topRecipes[indexPath.row], rank: indexPath.row + 1)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let recipe = topRecipes[indexPath.row]
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let instructionsVC = storyboard.instantiateViewController(withIdentifier: "instructionsStoryboardID") as? InstructionsController else { return }
        instructionsVC.recipe = recipe
        instructionsVC.currentUserRate = 1.0
        navigationController?.pushViewController(instructionsVC, animated: true)
    }
}

// MARK: - TrendingRecipeCell
final class TrendingRecipeCell: UITableViewCell {
    static let reuseID = "TrendingRecipeCell"

    private let rankLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        l.textColor = .appAccent
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let recipeImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 8
        iv.backgroundColor = .secondarySystemBackground
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let nameLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        l.textColor = .appLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let metaLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 13)
        l.textColor = .appSecondaryLabel
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let ratingLabel: UILabel = {
        let l = UILabel()
        l.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        l.textColor = .appAccent
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        [rankLabel, recipeImageView, nameLabel, metaLabel, ratingLabel].forEach { contentView.addSubview($0) }
        NSLayoutConstraint.activate([
            rankLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            rankLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            rankLabel.widthAnchor.constraint(equalToConstant: 30),

            recipeImageView.leadingAnchor.constraint(equalTo: rankLabel.trailingAnchor, constant: 10),
            recipeImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            recipeImageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            recipeImageView.widthAnchor.constraint(equalToConstant: 68),

            nameLabel.leadingAnchor.constraint(equalTo: recipeImageView.trailingAnchor, constant: 12),
            nameLabel.topAnchor.constraint(equalTo: recipeImageView.topAnchor, constant: 4),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),

            metaLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            metaLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),

            ratingLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            ratingLabel.topAnchor.constraint(equalTo: metaLabel.bottomAnchor, constant: 4),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(recipe: Recipe, rank: Int) {
        rankLabel.text = "#\(rank)"
        nameLabel.text = recipe.name
        let time = Int(recipe.time) ?? 0
        metaLabel.text = "\(recipe.meatcutName?.capitalized ?? "") · \(HelperFuncs.formatMinutes(time)) · \(recipe.level)"
        ratingLabel.text = String(format: "★ %.1f", recipe.rating)
        recipeImageView.sd_setImage(with: recipe.image, placeholderImage: UIImage(systemName: "fork.knife"))
    }
}
