import UIKit
import SwiftUI

private enum CatalogState {
    case loading
    case loaded(orange: [Product], green: [Product])
    case failed(String)
}

final class CatalogViewController: UIViewController, UICollectionViewDataSource {
    private enum Section: Int, CaseIterable {
        case orange, green
    }

    private let storage: LocalStorage
    private let onLogout: () -> Void
    private let api = ProductAPI()
    private var loadTask: Task<Void, Never>?

    private var state: CatalogState = .loading {
        didSet { renderState() }
    }
    private var visibleOrangeProducts: [Product] = []
    private var visibleGreenProducts: [Product] = []

    private let profileButton = UIButton(configuration: .tinted())
    private let searchField = UITextField()
    private let sortButton = UIButton(configuration: .tinted())
    private lazy var catalogControls = UIStackView(arrangedSubviews: [searchField, sortButton])
    private let messageLabel = UILabel()
    private let retryButton = UIButton(configuration: .filled())

    private let collectionView = UICollectionView(
        frame: .zero,
        collectionViewLayout: CatalogViewController.makeLayout()
    )

    init(storage: LocalStorage, onLogout: @escaping () -> Void) {
        self.storage = storage
        self.onLogout = onLogout
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("Используй init(storage:onLogout:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
        loadProducts()
    }

    private func setupView() {
        view.backgroundColor = .systemBackground
        if #available(iOS 17.0, *) {
            view.keyboardLayoutGuide.usesBottomSafeArea = false
        }

        profileButton.configuration?.image = UIImage(systemName: "person.crop.circle")
        profileButton.accessibilityLabel = "Профиль"
        profileButton.addTarget(self, action: #selector(showProfile), for: .touchUpInside)

        searchField.placeholder = "Поиск по названию"
        searchField.borderStyle = .roundedRect
        searchField.clearButtonMode = .whileEditing
        searchField.returnKeyType = .done
        searchField.accessibilityLabel = "Поиск по названию"
        searchField.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
        searchField.addTarget(self, action: #selector(endSearch), for: .editingDidEndOnExit)

        sortButton.accessibilityLabel = "Изменить направление сортировки"
        sortButton.addTarget(self, action: #selector(toggleSort), for: .touchUpInside)
        catalogControls.spacing = 8

        collectionView.backgroundColor = .clear
        collectionView.keyboardDismissMode = .onDrag
        collectionView.dataSource = self
        collectionView.allowsSelection = false
        collectionView.register(ProductCell.self, forCellWithReuseIdentifier: ProductCell.reuseIdentifier)

        messageLabel.font = .preferredFont(forTextStyle: .body)
        messageLabel.numberOfLines = 0
        messageLabel.textAlignment = .center
        retryButton.configuration?.title = "Повторить"
        retryButton.addTarget(self, action: #selector(loadProducts), for: .touchUpInside)

        let statusStack = UIStackView(arrangedSubviews: [messageLabel, retryButton])
        statusStack.axis = .vertical
        statusStack.alignment = .center
        statusStack.spacing = 12

        for subview in [profileButton, catalogControls, collectionView, statusStack] as [UIView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            profileButton.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            profileButton.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 8),
            profileButton.widthAnchor.constraint(equalToConstant: 44),
            profileButton.heightAnchor.constraint(equalToConstant: 44),

            catalogControls.leadingAnchor.constraint(equalTo: profileButton.trailingAnchor, constant: 8),
            catalogControls.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),
            catalogControls.topAnchor.constraint(equalTo: profileButton.topAnchor),
            catalogControls.bottomAnchor.constraint(equalTo: profileButton.bottomAnchor),
            sortButton.widthAnchor.constraint(equalTo: profileButton.widthAnchor),

            collectionView.topAnchor.constraint(equalTo: profileButton.bottomAnchor, constant: 8),
            collectionView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            statusStack.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 24),
            statusStack.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -24),
            statusStack.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor),
            messageLabel.widthAnchor.constraint(lessThanOrEqualTo: statusStack.widthAnchor)
        ])
    }

    @objc private func loadProducts() {
        loadTask?.cancel()
        state = .loading

        loadTask = Task { [weak self, api = api] in
            let nextState: CatalogState
            do {
                let products = try await api.loadProducts()
                nextState = .loaded(orange: products.orange, green: products.green)
            } catch {
                nextState = .failed(error.localizedDescription)
            }
            guard !Task.isCancelled else { return }
            self?.state = nextState
        }
    }

    private func renderState() {
        let showsProducts: Bool
        retryButton.isHidden = true
        switch state {
        case .loading:
            showsProducts = false
            messageLabel.text = "Загрузка…"
        case .loaded(let orange, let green):
            showsProducts = true
            updateSortButton()
            visibleOrangeProducts = filteredProducts(orange)
            visibleGreenProducts = sortedProducts(green)
            collectionView.reloadData()
        case .failed(let message):
            showsProducts = false
            messageLabel.text = message
            retryButton.isHidden = false
        }

        catalogControls.isHidden = !showsProducts
        collectionView.isHidden = !showsProducts
        messageLabel.isHidden = showsProducts
    }

    @objc private func searchChanged() {
        guard case let .loaded(orange, _) = state else { return }
        visibleOrangeProducts = filteredProducts(orange)
        collectionView.reloadSections(IndexSet(integer: Section.orange.rawValue))
    }

    @objc private func endSearch() {
        searchField.resignFirstResponder()
    }

    @objc private func toggleSort() {
        guard case let .loaded(_, green) = state else { return }
        storage.isAscending.toggle()
        updateSortButton()
        visibleGreenProducts = sortedProducts(green)
        collectionView.reloadSections(IndexSet(integer: Section.green.rawValue))
    }

    private func updateSortButton() {
        let isAscending = storage.isAscending
        sortButton.configuration?.image = UIImage(systemName: isAscending ? "arrow.up" : "arrow.down")
        sortButton.accessibilityValue = isAscending ? "По возрастанию" : "По убыванию"
    }

    private func filteredProducts(_ products: [Product]) -> [Product] {
        let query = (searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return products.filter {
            query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
        }
    }

    private func sortedProducts(_ products: [Product]) -> [Product] {
        let isAscending = storage.isAscending
        return products.sorted { first, second in
            let order = first.title.localizedStandardCompare(second.title)
            return isAscending ? order == .orderedAscending : order == .orderedDescending
        }
    }

    @objc private func showProfile() {
        view.endEditing(true)
        let profile = ProfileView(storage: storage) { [weak self] in
            guard let self else { return }
            self.loadTask?.cancel()
            self.dismiss(animated: false, completion: self.onLogout)
        }
        let controller = UIHostingController(rootView: profile)
        controller.modalPresentationStyle = .pageSheet
        controller.sheetPresentationController?.prefersGrabberVisible = true
        present(controller, animated: true)
    }

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        Section.allCases.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        section == Section.orange.rawValue ? visibleOrangeProducts.count : visibleGreenProducts.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: ProductCell.reuseIdentifier,
            for: indexPath
        ) as! ProductCell

        if indexPath.section == Section.orange.rawValue {
            cell.configure(
                with: visibleOrangeProducts[indexPath.item],
                color: .systemOrange,
                showsThumbnail: false,
                api: api
            )
        } else {
            cell.configure(
                with: visibleGreenProducts[indexPath.item],
                color: .systemGreen,
                showsThumbnail: true,
                api: api
            )
        }
        return cell
    }

    private static func makeLayout() -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { index, _ in
            let isOrange = index == Section.orange.rawValue
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .fractionalHeight(1)
            ))
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: isOrange ? .absolute(160) : .fractionalWidth(1),
                    heightDimension: .absolute(isOrange ? 110 : 88)
                ),
                subitems: [item]
            )
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 10
            section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16)
            if isOrange {
                section.orthogonalScrollingBehavior = .continuous
            }
            return section
        }
    }
}
