import UIKit

final class AuthViewController: UIViewController {
    private let storage: LocalStorage
    private let onSuccess: () -> Void

    private let titleLabel = UILabel()
    private let loginField = UITextField()
    private let passwordField = UITextField()
    private let actionButton = UIButton(configuration: .filled())
    private let errorLabel = UILabel()

    private var savedCredentials: Credentials?
    private var credentialsLoaded = false

    init(storage: LocalStorage, onSuccess: @escaping () -> Void) {
        self.storage = storage
        self.onSuccess = onSuccess
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("Используй init(storage:onSuccess:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
        loadCredentials()
    }

    private func setupView() {
        view.backgroundColor = .systemBackground
        if #available(iOS 17.0, *) {
            view.keyboardLayoutGuide.usesBottomSafeArea = false
        }
        titleLabel.font = .preferredFont(forTextStyle: .largeTitle)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        loginField.placeholder = "Логин"
        loginField.borderStyle = .roundedRect
        loginField.textContentType = .username
        loginField.autocapitalizationType = .none
        loginField.autocorrectionType = .no
        loginField.returnKeyType = .next
        loginField.addTarget(self, action: #selector(focusPassword), for: .editingDidEndOnExit)

        passwordField.placeholder = "Пароль"
        passwordField.borderStyle = .roundedRect
        passwordField.isSecureTextEntry = true
        passwordField.returnKeyType = .go
        passwordField.addTarget(self, action: #selector(submit), for: .editingDidEndOnExit)

        actionButton.addTarget(self, action: #selector(submit), for: .touchUpInside)
        errorLabel.font = .preferredFont(forTextStyle: .footnote)
        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        errorLabel.isHidden = true

        let form = UIStackView(arrangedSubviews: [
            titleLabel, loginField, passwordField, actionButton, errorLabel
        ])
        form.axis = .vertical
        form.spacing = 12
        form.setCustomSpacing(24, after: titleLabel)
        form.translatesAutoresizingMaskIntoConstraints = false

        let scrollView = UIScrollView()
        scrollView.keyboardDismissMode = .interactive
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(form)

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            form.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 44),
            form.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            form.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 24),
            form.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -24),
            form.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -48),
            loginField.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            passwordField.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            actionButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
    }

    private func loadCredentials() {
        do {
            savedCredentials = try storage.loadCredentials()
            let isRegistration = savedCredentials == nil
            titleLabel.text = isRegistration ? "Регистрация" : "Вход"
            actionButton.configuration?.title = isRegistration ? "Зарегистрироваться" : "Войти"
            passwordField.textContentType = isRegistration ? .newPassword : .password
            loginField.isEnabled = true
            passwordField.isEnabled = true
            errorLabel.isHidden = true
            credentialsLoaded = true
        } catch {
            titleLabel.text = "Учётная запись"
            actionButton.configuration?.title = "Повторить"
            loginField.isEnabled = false
            passwordField.isEnabled = false
            showError(error.localizedDescription)
        }
    }

    @objc private func focusPassword() {
        passwordField.becomeFirstResponder()
    }

    @objc private func submit() {
        guard credentialsLoaded else {
            loadCredentials()
            return
        }

        let login = (loginField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = passwordField.text ?? ""
        guard !login.isEmpty, !password.isEmpty else {
            showError("Введи логин и пароль.")
            return
        }

        let credentials = Credentials(login: login, password: password)
        if let savedCredentials {
            guard credentials == savedCredentials else {
                showError("Неверный логин или пароль.")
                return
            }
        } else {
            do {
                try storage.saveCredentials(credentials)
            } catch {
                showError(error.localizedDescription)
                return
            }
        }

        view.endEditing(true)
        onSuccess()
    }

    private func showError(_ message: String) {
        errorLabel.text = message
        errorLabel.isHidden = false
    }
}
