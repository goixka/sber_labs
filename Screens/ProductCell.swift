import UIKit

final class ProductCell: UICollectionViewCell {
    static let reuseIdentifier = "ProductCell"

    private let titleLabel = UILabel()
    private let priceLabel = UILabel()
    private let thumbnailView = UIImageView()
    private var imageTask: Task<Void, Never>?

    override init(frame: CGRect) {
        super.init(frame: frame)

        contentView.layer.cornerRadius = 12
        contentView.layer.masksToBounds = true
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.numberOfLines = 2
        priceLabel.font = .preferredFont(forTextStyle: .subheadline)
        priceLabel.textColor = .secondaryLabel
        thumbnailView.contentMode = .scaleAspectFit
        thumbnailView.tintColor = .secondaryLabel

        let labels = UIStackView(arrangedSubviews: [titleLabel, priceLabel])
        labels.axis = .vertical
        labels.spacing = 4

        let content = UIStackView(arrangedSubviews: [thumbnailView, labels])
        content.alignment = .center
        content.spacing = 10
        content.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(content)

        let thumbnailWidth = thumbnailView.widthAnchor.constraint(equalToConstant: 64)
        thumbnailWidth.priority = UILayoutPriority(999)

        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            content.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            content.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            content.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 8),
            thumbnailWidth,
            thumbnailView.heightAnchor.constraint(equalToConstant: 64)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("Используй init(frame:)")
    }

    deinit {
        imageTask?.cancel()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        imageTask = nil
        thumbnailView.image = nil
    }

    func configure(with product: Product, color: UIColor, showsThumbnail: Bool, api: ProductAPI) {
        imageTask?.cancel()
        titleLabel.text = product.title
        priceLabel.text = String(format: "$%.2f", product.price)
        contentView.backgroundColor = color.withAlphaComponent(0.18)
        thumbnailView.isHidden = !showsThumbnail
        thumbnailView.image = showsThumbnail ? UIImage(systemName: "photo") : nil

        guard showsThumbnail,
              let thumbnail = product.thumbnail,
              let url = URL(string: thumbnail) else { return }
        imageTask = Task { [weak self] in
            guard let data = try? await api.fetchData(from: url),
                  !Task.isCancelled,
                  let image = UIImage(data: data) else { return }
            self?.thumbnailView.image = image
        }
    }
}
